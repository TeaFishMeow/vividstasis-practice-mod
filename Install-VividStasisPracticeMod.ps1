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
$ChunkSize = 4MB
$Manifest = Get-Content -Raw -LiteralPath $ManifestPath | ConvertFrom-Json

Add-Type -TypeDefinition @'
using System;
public static class VividStasisPatchRuntime {
    public static void Xor(byte[] oldBytes, byte[] mask, byte[] output) {
        if (mask.Length != output.Length)
            throw new ArgumentException("Invalid patch block");
        for (int i = 0; i < output.Length; i++)
            output[i] = (byte)((i < oldBytes.Length ? oldBytes[i] : 0) ^ mask[i]);
    }
}
'@

function Get-FileSha256([string]$Path) {
    $sha = [System.Security.Cryptography.SHA256]::Create()
    $stream = [System.IO.File]::OpenRead($Path)
    try { return ([BitConverter]::ToString($sha.ComputeHash($stream))).Replace('-', '').ToLowerInvariant() }
    finally { $stream.Dispose(); $sha.Dispose() }
}

function Read-ExactBytes([System.IO.Stream]$Stream, [int]$Count) {
    if ($Count -eq 0) { return [byte[]]@() }
    $buffer = New-Object byte[] $Count
    $offset = 0
    while ($offset -lt $Count) {
        $read = $Stream.Read($buffer, $offset, $Count - $offset)
        if ($read -le 0) { throw 'The source data.win ended unexpectedly.' }
        $offset += $read
    }
    return $buffer
}

function Copy-ExactBytes([System.IO.Stream]$SourceStream, [System.IO.Stream]$TargetStream, [long]$Count) {
    $buffer = New-Object byte[] $ChunkSize
    $remaining = $Count
    while ($remaining -gt 0) {
        $want = [int][Math]::Min($buffer.Length, $remaining)
        $read = $SourceStream.Read($buffer, 0, $want)
        if ($read -le 0) { throw 'The source data.win ended unexpectedly.' }
        $TargetStream.Write($buffer, 0, $read)
        $remaining -= $read
    }
}

function Expand-Zlib([byte[]]$Compressed) {
    if ($Compressed.Length -lt 6) { throw 'The patch file is too short.' }
    $raw = New-Object byte[] ($Compressed.Length - 6)
    [Array]::Copy($Compressed, 2, $raw, 0, $raw.Length)
    $compressedStream = New-Object System.IO.MemoryStream(,$raw)
    $deflate = New-Object System.IO.Compression.DeflateStream($compressedStream, ([System.IO.Compression.CompressionMode]::Decompress))
    $output = New-Object System.IO.MemoryStream
    try { $deflate.CopyTo($output); return $output.ToArray() }
    finally { $deflate.Dispose(); $compressedStream.Dispose(); $output.Dispose() }
}

function Render-PracticeData([string]$OriginalPath, [string]$OutputPath) {
    $diff = Expand-Zlib ([System.IO.File]::ReadAllBytes($DeltaPath))
    $diffOffset = 0L
    $sourceStream = [System.IO.File]::OpenRead($OriginalPath)
    $targetStream = [System.IO.File]::Create($OutputPath)
    try {
        foreach ($section in $Manifest.sections) {
            $oldSize = [int]$section[0]
            $newSize = [int]$section[1]
            $sameSize = [long]$section[2]
            if ($oldSize -lt 0 -or $newSize -lt 0 -or $sameSize -lt 0 -or $newSize -gt 12000000) {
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
    finally { $sourceStream.Dispose(); $targetStream.Dispose() }
}

function Get-SteamLibraryRoots {
    $roots = New-Object System.Collections.Generic.List[string]
    $programFiles32 = (Get-Item -LiteralPath 'Env:ProgramFiles(x86)' -ErrorAction SilentlyContinue).Value
    foreach ($candidate in @(
        $(if ($programFiles32) { Join-Path $programFiles32 'Steam' }),
        $(if ($env:ProgramFiles) { Join-Path $env:ProgramFiles 'Steam' }),
        $(if ($env:LOCALAPPDATA) { Join-Path $env:LOCALAPPDATA 'Steam' })
    )) {
        if ($candidate -and (Test-Path -LiteralPath $candidate)) { $roots.Add($candidate) }
    }
    foreach ($regPath in @('HKCU:SoftwareValveSteam', 'HKLM:SOFTWAREWOW6432NodeValveSteam', 'HKLM:SOFTWAREValveSteam')) {
        try {
            $install = (Get-ItemProperty -LiteralPath $regPath -ErrorAction Stop).SteamPath
            if ($install -and (Test-Path -LiteralPath $install)) { $roots.Add($install) }
        } catch { }
    }
    return @($roots | Select-Object -Unique)
}

function Get-GameCandidates {
    $candidates = New-Object System.Collections.Generic.List[string]
    foreach ($steamRoot in Get-SteamLibraryRoots) {
        $libraryFile = Join-Path $steamRoot 'steamappslibraryfolders.vdf'
        $libraryRoots = New-Object System.Collections.Generic.List[string]
        $libraryRoots.Add($steamRoot)
        if (Test-Path -LiteralPath $libraryFile) {
            foreach ($line in Get-Content -LiteralPath $libraryFile) {
                if ($line -match '"path"s+"([^"]+)"') {
                    $libraryRoots.Add(($Matches[1] -replace '\\', '\'))
                }
            }
        }
        foreach ($library in ($libraryRoots | Select-Object -Unique)) {
            $game = Join-Path $library 'steamappscommonividstasis'
            if (Test-Path -LiteralPath (Join-Path $game 'data.win')) { $candidates.Add($game) }
        }
    }
    return @($candidates | Select-Object -Unique)
}

function Resolve-GamePathFromText([string]$Text) {
    if (-not $Text) { throw 'Select the vivid/stasis installation folder first.' }
    $resolved = (Resolve-Path -LiteralPath $Text).Path
    if (-not (Test-Path -LiteralPath (Join-Path $resolved 'data.win'))) { throw 'The selected folder does not contain data.win.' }
    return $resolved
}

function Invoke-Operation([string]$Operation, [string]$SelectedGame, [scriptblock]$Log) {
    $game = Resolve-GamePathFromText $SelectedGame
    $current = Join-Path $game 'data.win'
    $backup = Join-Path $game 'data.win.original.bak'
    $temp = Join-Path $game ('.vividstasis-practice-{0}.tmp' -f ([Guid]::NewGuid().ToString('N')))
    try {
        & $Log "Game folder: $game"
        & $Log "Supported game build: $($Manifest.version)"
        & $Log 'Checking current data.win...'
        $currentHash = Get-FileSha256 $current
        if (-not (Test-Path -LiteralPath $backup)) {
            if ($currentHash -ne $Manifest.original) { throw 'The current data.win is not the supported original build.' }
            & $Log 'Creating a verified original backup...'
            $backupTemp = "$backup.tmp"
            Copy-Item -LiteralPath $current -Destination $backupTemp -Force
            if ((Get-FileSha256 $backupTemp) -ne $Manifest.original) { Remove-Item -LiteralPath $backupTemp -Force; throw 'The original backup failed verification.' }
            Move-Item -LiteralPath $backupTemp -Destination $backup -Force
        }
        if ((Get-FileSha256 $backup) -ne $Manifest.original) { throw 'data.win.original.bak failed verification.' }
        if ($Operation -eq 'Verify') {
            if ($currentHash -ne $Manifest.original -and $currentHash -ne $Manifest.practice -and $currentHash -ne $Manifest.legacy_practice) {
                throw 'The current data.win is not the original or a known practice build.'
            }
            & $Log 'Verification passed.'
            return 'Verification passed.'
        }
        if ($Operation -eq 'Uninstall') {
            if ($currentHash -eq $Manifest.original) { return 'The original game file is already active.' }
            if ($currentHash -ne $Manifest.practice -and $currentHash -ne $Manifest.legacy_practice) {
                throw 'The current data.win is not a known build. No file was changed.'
            }
            & $Log 'Restoring the verified original data.win...'
            Copy-Item -LiteralPath $backup -Destination $temp -Force
            if ((Get-FileSha256 $temp) -ne $Manifest.original) { throw 'The restore file failed verification.' }
            Move-Item -LiteralPath $temp -Destination $current -Force
            return 'Original data.win restored. Start the game again.'
        }
        if ($currentHash -eq $Manifest.practice) { return 'The practice mod is already installed.' }
        if ($currentHash -ne $Manifest.original) { throw 'The current data.win is not the supported original build. No file was changed.' }
        & $Log 'Applying the patch. This can take a few minutes...'
        Render-PracticeData $backup $temp
        & $Log 'Verifying the generated data.win...'
        if ((Get-FileSha256 $temp) -ne $Manifest.practice) { throw 'The generated file failed verification. No file was changed.' }
        Move-Item -LiteralPath $temp -Destination $current -Force
        return 'Installation complete. Start the game and choose Practice Mode in the song settings.'
    }
    finally {
        if (Test-Path -LiteralPath $temp) { Remove-Item -LiteralPath $temp -Force -ErrorAction SilentlyContinue }
    }
}

function Show-Installer {
    $form = New-Object System.Windows.Forms.Form
    $form.Text = 'vivid/stasis Practice Mod'
    $form.StartPosition = 'CenterScreen'
    $form.Size = New-Object System.Drawing.Size(760, 540)
    $form.MinimumSize = New-Object System.Drawing.Size(760, 540)

    $title = New-Object System.Windows.Forms.Label
    $title.Text = 'vivid/stasis Practice Mode and Performance Mod'
    $title.Font = New-Object System.Drawing.Font('Segoe UI', 16, [System.Drawing.FontStyle]::Bold)
    $title.Location = New-Object System.Drawing.Point(24, 18)
    $title.AutoSize = $true
    $form.Controls.Add($title)

    $version = New-Object System.Windows.Forms.Label
    $version.Text = "Supported game build: $($Manifest.version)"
    $version.Location = New-Object System.Drawing.Point(26, 54)
    $version.AutoSize = $true
    $form.Controls.Add($version)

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
    $info.Text = 'The installer creates a verified backup and never touches game saves.'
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
    $form.Controls.Add($logBox)

    $progress = New-Object System.Windows.Forms.ProgressBar
    $progress.Location = New-Object System.Drawing.Point(26, 418)
    $progress.Size = New-Object System.Drawing.Size(691, 20)
    $progress.Style = 'Marquee'
    $progress.MarqueeAnimationSpeed = 30
    $progress.Visible = $false
    $form.Controls.Add($progress)

    $install = New-Object System.Windows.Forms.Button
    $install.Text = 'Install Practice Mod'
    $install.Location = New-Object System.Drawing.Point(26, 452)
    $install.Size = New-Object System.Drawing.Size(170, 35)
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
            $candidateBox.SelectedIndex = 0
            if (-not $pathBox.Text) { $pathBox.Text = [string]$candidateBox.SelectedItem }
        }
    }
    $candidateBox.Add_SelectedIndexChanged({ if ($candidateBox.SelectedItem) { $pathBox.Text = [string]$candidateBox.SelectedItem } })
    $detect.Add_Click({ & $refreshCandidates; if ($candidateBox.Items.Count -eq 0) { [System.Windows.Forms.MessageBox]::Show('Steam did not reveal a vivid/stasis folder. Use Browse instead.', 'Game not found') | Out-Null } })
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
            if (-not (Test-Path -LiteralPath (Join-Path $selected 'VIVIDSTASIS.exe'))) { throw 'The selected folder does not contain VIVIDSTASIS.exe.' }
            if ([System.Windows.Forms.MessageBox]::Show('Close vivid/stasis before continuing. Continue now?', 'Confirm', 'YesNo', 'Warning') -ne 'Yes') { return }
            $install.Enabled = $false; $restore.Enabled = $false; $verify.Enabled = $false; $browse.Enabled = $false; $detect.Enabled = $false; $progress.Visible = $true
            $logBox.Clear()
            $result = Invoke-Operation $Operation $pathBox.Text $writeLog
            & $writeLog $result
            [System.Windows.Forms.MessageBox]::Show($result, 'vivid/stasis Practice Mod', 'OK', 'Information') | Out-Null
        }
        catch {
            & $writeLog ('ERROR: ' + $_.Exception.Message)
            [System.Windows.Forms.MessageBox]::Show($_.Exception.Message, 'Installation stopped', 'OK', 'Error') | Out-Null
        }
        finally {
            $install.Enabled = $true; $restore.Enabled = $true; $verify.Enabled = $true; $browse.Enabled = $true; $detect.Enabled = $true; $progress.Visible = $false
        }
    }
    $install.Add_Click({ & $run 'Install' })
    $restore.Add_Click({ & $run 'Uninstall' })
    $verify.Add_Click({ & $run 'Verify' })
    $exit.Add_Click({ $form.Close() })
    $form.Add_Shown({ & $refreshCandidates })
    if ($Mode -eq 'Install') { $form.Add_Shown({ & $run 'Install' }) }
    if ($Mode -eq 'Uninstall') { $form.Add_Shown({ & $run 'Uninstall' }) }
    if ($Mode -eq 'Verify') { $form.Add_Shown({ & $run 'Verify' }) }
    [void]$form.ShowDialog()
    $form.Dispose()
}

if ($NoGui) {
    if ($Mode -eq 'Menu') { throw 'NoGui requires Mode Install, Uninstall, or Verify.' }
    $consoleLog = { param([string]$Message) Write-Host $Message }
    $result = Invoke-Operation $Mode $GamePath $consoleLog
    Write-Host $result
    exit 0
}

Show-Installer
