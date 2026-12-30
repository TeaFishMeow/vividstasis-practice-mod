function vsp_start_ime_guard()
{
    if (variable_global_exists("vsp_ime_guard_started") && global.vsp_ime_guard_started)
    {
        return;
    }
    global.vsp_ime_guard_started = true;
    var script_path = working_directory + "/PracticeMod/ime_guard.ps1";
    execute_shell_simple(
        "powershell.exe",
        "-NoLogo -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File \"" + script_path + "\"",
        "open",
        0
    );
}
