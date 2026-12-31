[CmdletBinding()]
param(
    [string]$GamePath,
    [ValidateSet('Menu', 'Install', 'Uninstall', 'Verify')]
    [string]$Mode = 'Menu',
    [switch]$NoGui
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

$PackageRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
$ModRoot = Join-Path $PackageRoot 'PracticeMod'
$ManifestPath = Join-Path $ModRoot 'version.json'
$DeltaPath = Join-Path $ModRoot 'practice.delta'
$ImeSource = Join-Path $ModRoot 'ime_guard.ps1'
$ChunkSize = 4MB
$Manifest = Get-Content -Raw -LiteralPath $ManifestPath | ConvertFrom-Json

if (-not ('VividStasisPatchRuntime' -as [type])) {
Add-Type -TypeDefinition @'
using System;
public static class VividStasisPatchRuntime {
    public static void Commit(string temp, string current) {
        System.IO.File.Replace(temp, current, null);
    }
    public static void Xor(byte[] oldBytes, byte[] mask, byte[] output) {
        if (mask.Length != output.Length)
            throw new ArgumentException("Invalid patch block");
        for (int i = 0; i < output.Length; i++)
            output[i] = (byte)((i < oldBytes.Length ? oldBytes[i] : 0) ^ mask[i]);
    }
}
'@
}

function Get-FileSha256([string]$Path) {
    $sha = [System.Security.Cryptography.SHA256]::Create()
    $stream = [System.IO.File]::OpenRead($Path)
    try {
        $chunk = New-Object byte[] $ChunkSize
        while (($count = $stream.Read($chunk, 0, $chunk.Length)) -gt 0) {
            [void]$sha.TransformBlock($chunk, 0, $count, $null, 0)
            if (-not $NoGui) { [System.Windows.Forms.Application]::DoEvents() }
        }
        [void]$sha.TransformFinalBlock($chunk, 0, 0)
        return ([BitConverter]::ToString($sha.Hash)).Replace('-', '').ToLowerInvariant()
    }
    finally { $stream.Dispose(); $sha.Dispose() }
}

function Read-ExactBytes([System.IO.Stream]$Stream, [int]$Count) {
    if ($Count -eq 0) { return ,([byte[]]@()) }
    $buffer = New-Object byte[] $Count
    $offset = 0
    while ($offset -lt $Count) {
        $read = $Stream.Read($buffer, $offset, $Count - $offset)
        if ($read -le 0) { throw 'The source data.win ended unexpectedly.' }
        $offset += $read
    }
    return ,$buffer
}

function Copy-ExactBytes([System.IO.Stream]$SourceStream, [System.IO.Stream]$TargetStream, [long]$Count) {
    $buffer = New-Object byte[] $ChunkSize
    $remaining = $Count
    while ($remaining -gt 0) {
        $want = [int][Math]::Min([long]$buffer.Length, $remaining)
        $read = $SourceStream.Read($buffer, 0, $want)
        if ($read -le 0) { throw 'The source data.win ended unexpectedly.' }
        $TargetStream.Write($buffer, 0, $read)
        $remaining -= $read
        if (-not $NoGui) { [System.Windows.Forms.Application]::DoEvents() }
    }
}

function Expand-Zlib([byte[]]$Compressed) {
    if ($Compressed.Length -lt 6) { throw 'The patch file is too short.' }
    $raw = New-Object byte[] ($Compressed.Length - 6)
    [Array]::Copy($Compressed, 2, $raw, 0, $raw.Length)
    $compressedStream = New-Object System.IO.MemoryStream(,$raw)
    $deflate = New-Object System.IO.Compression.DeflateStream($compressedStream, ([System.IO.Compression.CompressionMode]::Decompress))
    $output = New-Object System.IO.MemoryStream
    try { $deflate.CopyTo($output); return ,($output.ToArray()) }
    finally { $deflate.Dispose(); $compressedStream.Dispose(); $output.Dispose() }
}

function Render-PracticeData([string]$OriginalPath, [string]$OutputPath) {
    $diff = Expand-Zlib ([System.IO.File]::ReadAllBytes($DeltaPath))
    $diffOffset = 0L
    $sourceStream = [System.IO.File]::OpenRead($OriginalPath)
    $targetStream = $null
    try {
        $targetStream = [System.IO.File]::Open($OutputPath, 'CreateNew', 'Write', 'None')
        foreach ($section in $Manifest.sections) {
            $oldSize = [int]$section[0]
            $newSize = [int]$section[1]
            $sameSize = [long]$section[2]
            if ($oldSize -lt 0 -or $oldSize -gt 12000000 -or $newSize -lt 0 -or $sameSize -lt 0 -or $sameSize -gt 3000000000L -or $newSize -gt 12000000) {
                throw 'The patch manifest contains an invalid section.'
            }
            $oldBytes = Read-ExactBytes $sourceStream $oldSize
            if ($diffOffset + $newSize -gt $diff.Length) { throw 'The patch data ended unexpectedly.' }
            $mask = New-Object byte[] $newSize
            if ($newSize -gt 0) { [Array]::Copy($diff, [int]$diffOffset, $mask, 0, $newSize) }
            $rendered = New-Object byte[] $newSize
            [VividStasisPatchRuntime]::Xor($oldBytes, $mask, $rendered)
            if ($newSize -gt 0) { $targetStream.Write($rendered, 0, $newSize) }
            $diffOffset += $newSize
            if ($sameSize -gt 0) { Copy-ExactBytes $sourceStream $targetStream $sameSize }
        }
        if ($sourceStream.ReadByte() -ne -1 -or $diffOffset -ne $diff.Length) { throw 'The patch contains unused data.' }
    }
    finally { $sourceStream.Dispose(); if ($targetStream) { $targetStream.Dispose() } }
}

function Get-SteamLibraryRoots {
    $roots = New-Object 'System.Collections.Generic.List[string]'
    foreach ($regPath in @('HKCU:\Software\Valve\Steam', 'HKLM:\SOFTWARE\WOW6432Node\Valve\Steam', 'HKLM:\SOFTWARE\Valve\Steam')) {
        $values = Get-ItemProperty -LiteralPath $regPath -ErrorAction SilentlyContinue
        if (-not $values) { continue }
        foreach ($property in 'SteamPath', 'InstallPath') {
            $item = $values.PSObject.Properties[$property]
            if ($item -and $item.Value) { $roots.Add($item.Value) }
        }
    }
    foreach ($prefix in @([Environment]::GetEnvironmentVariable('ProgramFiles(x86)'), $env:ProgramFiles, $env:LOCALAPPDATA)) {
        if ($prefix) { $roots.Add((Join-Path $prefix 'Steam')) }
    }
    $roots | Where-Object { [IO.Directory]::Exists($_) } | ForEach-Object { [IO.Path]::GetFullPath($_) } | Select-Object -Unique
}

function Get-GameCandidates {
    $candidates = New-Object 'System.Collections.Generic.List[string]'
    foreach ($steamRoot in Get-SteamLibraryRoots) {
        $libraries = New-Object 'System.Collections.Generic.List[string]'
        $libraries.Add($steamRoot)
        $libraryFile = Join-Path $steamRoot 'steamapps\libraryfolders.vdf'
        if ([IO.File]::Exists($libraryFile)) {
            foreach ($line in (Get-Content -LiteralPath $libraryFile -Encoding UTF8 -ErrorAction SilentlyContinue)) {
                if ($line -match '^\s*"(?:path|[0-9]+)"\s+"([A-Za-z]:[\\/][^"]*)"') {
                    $libraries.Add($Matches[1].Replace('\\','\'))
                }
            }
        }
        foreach ($library in $libraries) {
            if (-not [IO.Directory]::Exists($library)) { continue }
            $game = [IO.Path]::Combine($library, 'steamapps\common\vividstasis')
            if ([IO.File]::Exists((Join-Path $game 'data.win')) -and [IO.File]::Exists((Join-Path $game 'VIVIDSTASIS.exe'))) {
                $candidates.Add([IO.Path]::GetFullPath($game))
            }
        }
    }
    $candidates | Sort-Object -Unique
}

function Resolve-GamePathFromText([string]$Text) {
    if (-not $Text) { throw 'Select the vivid/stasis installation folder first.' }
    $resolved = (Resolve-Path -LiteralPath $Text.Trim().Trim('"')).ProviderPath
    foreach ($name in 'data.win','VIVIDSTASIS.exe') {
        if (-not [IO.File]::Exists((Join-Path $resolved $name))) { throw "The selected folder does not contain $name." }
    }
    return $resolved
}

function Assert-GameClosed([string]$GamePath) {
    $target = [IO.Path]::GetFullPath((Join-Path $GamePath 'VIVIDSTASIS.exe'))
    foreach ($process in (Get-Process -Name 'VIVIDSTASIS','VSPTrainingQA' -ErrorAction SilentlyContinue)) {
        try { $path = $process.Path } catch { $path = $null }
        if ($path -and [String]::Equals([IO.Path]::GetFullPath($path), $target, [StringComparison]::OrdinalIgnoreCase)) {
            throw 'Close vivid/stasis before installing or restoring files.'
        }
    }
}

function Copy-VerifiedOriginal([string]$Source, [string]$Path) {
    $inputFile = [IO.File]::OpenRead($Source)
    $outputFile = $null
    try {
        $outputFile = [IO.File]::Open($Path, 'CreateNew', 'Write', 'None')
        Copy-ExactBytes $inputFile $outputFile $inputFile.Length
        $outputFile.Flush($true)
    } finally {
        if ($outputFile) { $outputFile.Dispose() }
        $inputFile.Dispose()
    }
    if ((Get-FileSha256 $Path) -ne $Manifest.original) { throw 'Original file failed verification.' }
}

function Invoke-Operation([string]$Operation, [string]$SelectedGame, [scriptblock]$Log) {
    $game = Resolve-GamePathFromText $SelectedGame
    $current = Join-Path $game 'data.win'
    $backup = Join-Path $game 'data.win.original.bak'
    $helperRoot = Join-Path $game 'PracticeMod'
    $helper = Join-Path $helperRoot 'ime_guard.ps1'
    $receipt = Join-Path $helperRoot '.vsp-ime-owner'
    $temp = Join-Path $game ('.vividstasis-practice-{0}.tmp' -f [Guid]::NewGuid().ToString('N'))
    $createdHelper = $false
    $createdReceipt = $false
    $committed = $false
    try {
        & $Log "Game folder: $game"
        & $Log "Supported game build: $($Manifest.version)"
        if ($Operation -ne 'Verify') { Assert-GameClosed $game }
        if ($Operation -ne 'Uninstall') {
            & $Log 'Checking the downloaded patch and IME helper...'
            if ((Get-FileSha256 $DeltaPath) -ne $Manifest.delta) { throw 'Patch checksum mismatch. Download the release ZIP again.' }
            if ((Get-FileSha256 $ImeSource) -ne $Manifest.ime_guard) { throw 'IME helper checksum mismatch. Download the release ZIP again.' }
        }
        & $Log 'Checking current data.win...'
        $currentHash = Get-FileSha256 $current
        if ($currentHash -eq $Manifest.original) { $state = 'original' }
        elseif ($currentHash -eq $Manifest.practice) { $state = 'current mod' }
        elseif ($currentHash -eq $Manifest.legacy_practice -or
            @($Manifest.legacy_practice_hashes) -contains $currentHash) { $state = 'previous mod' }
        else { throw 'Unknown data.win. Check the Steam build and other mods. No files were changed.' }
        & $Log "Detected $state."
        $hasBackup = Test-Path -LiteralPath $backup
        if ($hasBackup) {
            & $Log 'Verifying the backup...'
            if ((Get-FileSha256 $backup) -ne $Manifest.original) { throw 'data.win.original.bak failed verification. Keep it separate and verify game files in Steam.' }
        } elseif ($state -ne 'original') {
            throw 'The original backup is missing. Verify game files in Steam before installing again.'
        }
        $helperExists = Test-Path -LiteralPath $helper
        $receiptExists = Test-Path -LiteralPath $receipt
        $owned = $receiptExists -and [IO.File]::Exists($receipt) -and (Get-Item -LiteralPath $receipt).Length -eq 64 -and [IO.File]::ReadAllText($receipt) -ceq $Manifest.ime_guard
        $helperOK = $helperExists -and [IO.File]::Exists($helper) -and (Get-FileSha256 $helper) -eq $Manifest.ime_guard
        if ($Operation -eq 'Verify') {
            if ($state -eq 'current mod' -and -not $helperOK) { throw 'The installed IME helper is missing or changed. Check PracticeMod\ime_guard.ps1 and run Install / Update.' }
            return "Verification passed ($state). No files were changed."
        }
        if ($Operation -eq 'Uninstall') {
            if ($state -ne 'original') {
                & $Log 'Preparing a verified original data.win...'
                Copy-VerifiedOriginal $backup $temp
                Assert-GameClosed $game
                if ((Get-FileSha256 $current) -ne $currentHash) { throw 'The game changed during restore. Try again.' }
                [VividStasisPatchRuntime]::Commit($temp, $current)
            }
            if ($owned -and $helperOK -and (Get-FileSha256 $helper) -eq $Manifest.ime_guard) {
                Remove-Item -LiteralPath $helper
                Remove-Item -LiteralPath $receipt
            } elseif ($helperExists) {
                & $Log 'Kept the pre-existing or modified IME helper.'
            }
            return 'Original game active. The verified backup and your key settings are retained.'
        }
        if ($Operation -ne 'Install') { throw 'Unsupported operation.' }
        if ($helperExists -and -not $helperOK) { throw 'A different PracticeMod\ime_guard.ps1 exists. Move it aside before installing.' }
        if (-not $helperExists -and $receiptExists -and -not $owned) { throw 'Unrecognized IME helper receipt. Check the PracticeMod folder.' }
        if (-not $hasBackup) {
            & $Log 'Creating a verified backup of the original game...'
            Copy-VerifiedOriginal $current $temp
            [IO.File]::Move($temp, $backup)
        }
        if ($state -ne 'current mod') {
            & $Log 'Building the new mod from the verified original...'
            Render-PracticeData $backup $temp
            & $Log 'Verifying generated data.win...'
            if ((Get-FileSha256 $temp) -ne $Manifest.practice) { throw 'The generated file failed verification. The active data.win is unchanged.' }
        }
        if ($state -eq 'current mod' -and $helperOK) { return 'This version is already installed.' }
        & $Log 'Checking for concurrent game updates...'
        if ((Get-FileSha256 $current) -ne $currentHash) { throw 'The game changed during installation. Try again.' }
        Assert-GameClosed $game
        if (-not $helperExists) {
            & $Log 'Installing the IME window helper...'
            [void][IO.Directory]::CreateDirectory($helperRoot)
            [IO.File]::Copy($ImeSource, $helper, $false)
            $createdHelper = $true
            if ((Get-FileSha256 $helper) -ne $Manifest.ime_guard) { throw 'IME helper copy failed verification.' }
            if (-not $owned) {
                $marker = [IO.File]::Open($receipt, 'CreateNew', 'Write', 'None')
                $createdReceipt = $true
                try { $marker.Write([Text.Encoding]::ASCII.GetBytes($Manifest.ime_guard), 0, 64) }
                finally { $marker.Dispose() }
            }
        }
        if ($state -ne 'current mod') { [VividStasisPatchRuntime]::Commit($temp, $current) }
        $committed = $true
        return 'Installation complete. Set your keys in Settings > Gameplay > Lane Keys. Practice Mode is in song setup.'
    } finally {
        if (Test-Path -LiteralPath $temp) { Remove-Item -LiteralPath $temp -Force -ErrorAction SilentlyContinue }
        if (-not $committed) {
            if ($createdReceipt) { Remove-Item -LiteralPath $receipt -ErrorAction SilentlyContinue }
            if ($createdHelper) { Remove-Item -LiteralPath $helper -ErrorAction SilentlyContinue }
        }
    }
}

function Show-Installer {
    [System.Windows.Forms.Application]::EnableVisualStyles()
    $form = New-Object System.Windows.Forms.Form
    $form.Text = 'vivid/stasis Practice Mod 1.1.0'
    $form.StartPosition = 'CenterScreen'
    $form.Font = New-Object System.Drawing.Font('Segoe UI', 9)
    $form.BackColor = [Drawing.Color]::FromArgb(246,245,251)
    $form.AutoScaleMode = 'Dpi'
    $form.AutoScaleDimensions = New-Object Drawing.SizeF(96,96)
    $form.Size = New-Object System.Drawing.Size(760, 540)
    $form.MinimumSize = New-Object System.Drawing.Size(760, 540)

    $banner = New-Object System.Windows.Forms.Panel
    $banner.BackColor = [Drawing.Color]::FromArgb(32,24,51)
    $banner.Dock = 'Top'
    $banner.Height = 80
    $form.Controls.Add($banner)

    $title = New-Object System.Windows.Forms.Label
    $title.Text = 'vivid/stasis    Practice Mode + Lane Keys'
    $title.Font = New-Object System.Drawing.Font('Segoe UI', 16, [System.Drawing.FontStyle]::Bold)
    $title.ForeColor = [Drawing.Color]::White
    $title.Location = New-Object System.Drawing.Point(22, 10)
    $title.AutoSize = $true
    $banner.Controls.Add($title)

    $version = New-Object System.Windows.Forms.Label
    $version.Text = "Supported game build: $($Manifest.version)"
    $version.ForeColor = [Drawing.Color]::FromArgb(100,243,212)
    $version.Location = New-Object System.Drawing.Point(26, 47)
    $version.AutoSize = $true
    $banner.Controls.Add($version)

    $pathLabel = New-Object System.Windows.Forms.Label
    $pathLabel.Text = 'Game folder'
    $pathLabel.Location = New-Object System.Drawing.Point(26, 88)
    $pathLabel.AutoSize = $true
    $form.Controls.Add($pathLabel)

    $pathBox = New-Object System.Windows.Forms.TextBox
    $pathBox.Location = New-Object System.Drawing.Point(26, 110)
    $pathBox.Size = New-Object System.Drawing.Size(575, 25)
    $pathBox.Text = $GamePath
    $form.Controls.Add($pathBox)

    $browse = New-Object System.Windows.Forms.Button
    $browse.Text = 'Browse...'
    $browse.Location = New-Object System.Drawing.Point(612, 108)
    $browse.Size = New-Object System.Drawing.Size(105, 29)
    $form.Controls.Add($browse)

    $detect = New-Object System.Windows.Forms.Button
    $detect.Text = 'Detect Steam'
    $detect.Location = New-Object System.Drawing.Point(26, 145)
    $detect.Size = New-Object System.Drawing.Size(120, 30)
    $form.Controls.Add($detect)

    $candidateBox = New-Object System.Windows.Forms.ComboBox
    $candidateBox.Location = New-Object System.Drawing.Point(158, 147)
    $candidateBox.Size = New-Object System.Drawing.Size(559, 25)
    $candidateBox.DropDownStyle = 'DropDownList'
    $form.Controls.Add($candidateBox)

    $info = New-Object System.Windows.Forms.Label
    $info.Text = 'Close the game first. Install / Update keeps your original backup, scores and settings.'
    $info.Location = New-Object System.Drawing.Point(26, 184)
    $info.AutoSize = $true
    $form.Controls.Add($info)

    $logBox = New-Object System.Windows.Forms.TextBox
    $logBox.Location = New-Object System.Drawing.Point(26, 215)
    $logBox.Size = New-Object System.Drawing.Size(691, 190)
    $logBox.Multiline = $true
    $logBox.ScrollBars = 'Vertical'
    $logBox.ReadOnly = $true
    $logBox.BackColor = [System.Drawing.Color]::White
    $logBox.ForeColor = [Drawing.Color]::FromArgb(49,41,68)
    $logBox.Text = "Install / Update adds Lane Keys to the Gameplay tab and Practice Mode to song setup." + [Environment]::NewLine + "Verify Files checks the package and game files without changing them." + [Environment]::NewLine + "Restore Original keeps the backup and your keyboard layout."
    $form.Controls.Add($logBox)

    $progress = New-Object System.Windows.Forms.ProgressBar
    $progress.Location = New-Object System.Drawing.Point(26, 418)
    $progress.Size = New-Object System.Drawing.Size(691, 20)
    $progress.Style = 'Marquee'
    $progress.MarqueeAnimationSpeed = 30
    $progress.Visible = $false
    $form.Controls.Add($progress)

    $install = New-Object System.Windows.Forms.Button
    $install.Text = 'Install / Update'
    $install.Location = New-Object System.Drawing.Point(26, 452)
    $install.Size = New-Object System.Drawing.Size(170, 35)
    $install.BackColor = [Drawing.Color]::FromArgb(100,243,212)
    $install.ForeColor = [Drawing.Color]::FromArgb(27,18,45)
    $install.FlatStyle = 'Flat'
    $install.FlatAppearance.BorderSize = 0
    $install.Font = New-Object System.Drawing.Font('Segoe UI', 9, [Drawing.FontStyle]::Bold)
    $form.Controls.Add($install)

    $restore = New-Object System.Windows.Forms.Button
    $restore.Text = 'Restore Original'
    $restore.Location = New-Object System.Drawing.Point(207, 452)
    $restore.Size = New-Object System.Drawing.Size(150, 35)
    $form.Controls.Add($restore)

    $verify = New-Object System.Windows.Forms.Button
    $verify.Text = 'Verify Files'
    $verify.Location = New-Object System.Drawing.Point(368, 452)
    $verify.Size = New-Object System.Drawing.Size(120, 35)
    $form.Controls.Add($verify)

    $exit = New-Object System.Windows.Forms.Button
    $exit.Text = 'Exit'
    $exit.Location = New-Object System.Drawing.Point(597, 452)
    $exit.Size = New-Object System.Drawing.Size(120, 35)
    $form.Controls.Add($exit)
    $pathBox.Anchor = $candidateBox.Anchor = 'Top, Left, Right'
    $browse.Anchor = 'Top, Right'
    $logBox.Anchor = 'Top, Bottom, Left, Right'
    $install.Anchor = $restore.Anchor = $verify.Anchor = 'Bottom, Left'
    $progress.Anchor = 'Bottom, Left, Right'
    $exit.Anchor = 'Bottom, Right'
    $form.Add_FormClosing({ param($sender,$eventArgs) if ($progress.Visible) { $eventArgs.Cancel = $true } })

    $writeLog = {
        param([string]$Message)
        $logBox.AppendText($Message + [Environment]::NewLine)
        $logBox.SelectionStart = $logBox.TextLength
        $logBox.ScrollToCaret()
        [System.Windows.Forms.Application]::DoEvents()
    }

    $refreshCandidates = {
        $candidateBox.Items.Clear()
        foreach ($candidate in Get-GameCandidates) { [void]$candidateBox.Items.Add($candidate) }
        if ($candidateBox.Items.Count -gt 0) {
            if (-not $pathBox.Text) { $candidateBox.SelectedIndex = 0 }
        }
    }
    $candidateBox.Add_SelectedIndexChanged({ if ($candidateBox.SelectedItem) { $pathBox.Text = [string]$candidateBox.SelectedItem } })
    $detect.Add_Click({ & $refreshCandidates; if ($candidateBox.Items.Count -gt 0) { $candidateBox.SelectedIndex = 0 } else { [System.Windows.Forms.MessageBox]::Show('Steam did not reveal a vivid/stasis folder. Use Browse instead.', 'Game not found') | Out-Null } })
    $browse.Add_Click({
        $dialog = New-Object System.Windows.Forms.FolderBrowserDialog
        $dialog.Description = 'Select the folder that contains VIVIDSTASIS.exe and data.win.'
        if ($dialog.ShowDialog() -eq [System.Windows.Forms.DialogResult]::OK) { $pathBox.Text = $dialog.SelectedPath }
        $dialog.Dispose()
    })

    $run = {
        param([string]$Operation)
        try {
            $selected = Resolve-GamePathFromText $pathBox.Text
            if ($Operation -ne 'Verify') {
                $actionText = if ($Operation -eq 'Install') { 'Install or update the mod' } else { 'Restore the original game' }
                $prompt = "$actionText in this folder?" + [Environment]::NewLine + $selected + [Environment]::NewLine + 'Close the game and pause any Steam updates first.'
                if ([System.Windows.Forms.MessageBox]::Show($form, $prompt, 'Confirm', 'YesNo', 'Question') -ne 'Yes') { return }
            }
            $exit.Enabled = $false; $pathBox.Enabled = $false; $candidateBox.Enabled = $false
            $install.Enabled = $false; $restore.Enabled = $false; $verify.Enabled = $false; $browse.Enabled = $false; $detect.Enabled = $false; $progress.Visible = $true
            $logBox.Clear()
            $result = Invoke-Operation $Operation $selected $writeLog
            & $writeLog $result
            [System.Windows.Forms.MessageBox]::Show($result, 'vivid/stasis Practice Mod', 'OK', 'Information') | Out-Null
        }
        catch {
            & $writeLog ('ERROR: ' + $_.Exception.Message)
            [System.Windows.Forms.MessageBox]::Show($_.Exception.Message, 'Installation stopped', 'OK', 'Error') | Out-Null
        }
        finally {
            $exit.Enabled = $true; $pathBox.Enabled = $true; $candidateBox.Enabled = $true
            $install.Enabled = $true; $restore.Enabled = $true; $verify.Enabled = $true; $browse.Enabled = $true; $detect.Enabled = $true; $progress.Visible = $false
        }
    }
    $install.Add_Click({ & $run 'Install' })
    $restore.Add_Click({ & $run 'Uninstall' })
    $verify.Add_Click({ & $run 'Verify' })
    $exit.Add_Click({ $form.Close() })
    $form.Add_Shown({ & $refreshCandidates })
    if ($Mode -ne 'Menu') { $form.Add_Shown({ if ($pathBox.Text) { & $run $Mode } }) }
    [void]$form.ShowDialog()
    $form.Dispose()
}

if ($MyInvocation.InvocationName -eq '.' -and $NoGui -and $Mode -eq 'Menu') { return }
if ($NoGui) {
    if ($Mode -eq 'Menu') { throw 'NoGui requires Mode Install, Uninstall, or Verify.' }
    $consoleLog = { param([string]$Message) Write-Host $Message }
    $result = Invoke-Operation $Mode $GamePath $consoleLog
    Write-Host $result
    exit 0
}

Show-Installer
