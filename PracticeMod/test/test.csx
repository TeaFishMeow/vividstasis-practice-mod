var qaName="VSPTrainingQA";
Console.WriteLine("VSP groups "+string.Join(" | ",Data.AudioGroups.Select(o=>o.Name.Content)));
Data.GeneralInfo.Name=Data.Strings.MakeString(qaName);
Data.GeneralInfo.FileName=Data.Strings.MakeString(qaName);
Data.GeneralInfo.DisplayName=Data.Strings.MakeString(qaName);
foreach (var e in Data.Extensions)
foreach (var f in e.Files) {
    Console.WriteLine("VSP EXT "+e.Name.Content+" "+f.Filename.Content+" "+f.InitScript?.Content);
    if (e.Name.Content.ToLower().Contains("steam") || f.Filename.Content.ToLower().Contains("neko")) {
        f.InitScript=Data.Strings.MakeString("");
        f.CleanupScript=Data.Strings.MakeString("");
    }
}
foreach(var r in Data.Rooms.Where(r=>new[]{"scene_init","scene_pre_init","scene_gameplay","scene_songselect_old"}.Contains(r.Name.Content)))
    Console.WriteLine("VSP ROOM "+r.Name.Content+" "+string.Join(", ",r.GameObjects.Select(o=>o.ObjectDefinition.Name.Content)));
Console.WriteLine("VSP PERSIST "+string.Join(", ",Data.GameObjects.Where(o=>o.Persistent).Select(o=>o.Name.Content)));
var qaCompile=new CodeImportGroup(Data){MainThreadAction = MainThreadAction};
string original(string n) => new Underanalyzer.Decompiler.DecompileContext(qaCompile.GlobalContext,Entry("Object_"+n),qaCompile.DecompileSettings).DecompileToString().Replace("\r","");
var init=original("initiategame_Create_0");
init=init.Substring(0,init.IndexOf("if (!directory_exists"))+@"
global.go_to_prologue=false;
global.offline=true;
global.new_info_filename=false;
syncing=false;
fail_sync=false;
global.op_richpresence=false;
event_user(0);
";
qaCompile.QueueReplace("gml_Object_initiategame_Create_0",init);
qaCompile.QueueReplace("gml_Object_initiategame_Step_0","exit;");
qaCompile.QueueReplace("gml_Object_obj_presence_Create_0","instance_destroy();");
qaCompile.QueueReplace("gml_GlobalScript_vsp_test",string.Join("\n",new[]{"boot","driver","controls","performance","keys"}.Select(n=>File.ReadAllText(Path.Combine(root,"test",n+".gml")))));
qaCompile.Import();
Before("Object_obj_pre_init_Create_0","vsp_test_before_boot",true);
Route("Object_obj_pre_init_Create_0","gml_Script_vsp_start_ime_guard","vsp_test_ime",1);
After("Object_obj_pre_init_Create_0","vsp_test_after_boot");
After("Object_obj_resource_loader_Create_0","vsp_test_loader");
Before("Object_o_options2025_Step_0","vsp_test_options");
After("Object_o_options2025_Draw_0","vsp_test_options_draw");
Route("Object_o_options2025_Step_0","gml_Script_input_check_pressed","vsp_test_key",8);
After("Object_cc_Draw_64","vsp_test_gui_stamp");
Route("Object_initiategame_Other_10","room_goto_next","vsp_test_enter",1);
Before("Object_o_songselect_main_Step_0","vsp_test_select");
Before("Object_cc_Step_1","vsp_test_play");
Route("Object_o_songselect_newconfirm_Step_0","gml_Script_input_check_pressed","vsp_test_key",6);
Route("Object_o_2024pause_Step_0","gml_Script_input_check_pressed","vsp_test_key",3);
if (Data.Code.ByName("gml_GlobalScript_vsp_practice")!=null) {
    Route("GlobalScript_vsp_practice","gml_Script_input_check_pressed","vsp_test_key",2);
    if(!File.ReadAllText(Path.GetFullPath(".tools/qa/raw-input.flag")).Equals("raw")) foreach (var rule in new[]{("device_mouse_x_to_gui","vsp_test_mouse_x"),("device_mouse_y_to_gui","vsp_test_mouse_y"),("window_has_focus","vsp_test_focus"),
                  ("mouse_check_button","vsp_test_held"),("mouse_check_button_pressed","vsp_test_click"),
                  ("keyboard_check_pressed","vsp_test_press"),("keyboard_check","vsp_test_modifier")}) {
        foreach (var script in new[]{"GlobalScript_vsp_practice","GlobalScript_vsp_lane_keys"})
        foreach (var ins in Entry(script).Instructions)
            if(ins.Kind==Op.Call && ins.ValueFunction.Name.Content==rule.Item1) ins.ValueFunction=Fn(rule.Item2);
    }
}
if(!File.ReadAllText(Path.GetFullPath(".tools/qa/raw-input.flag")).Equals("raw")) {
    // Preserve the game's real lane, menu and bumper routing. Only substitute
    // physical keyboard state for deterministic tests of the new editor.
    Route("GlobalScript_input_handler","keyboard_check_pressed","vsp_test_physical_press",1);
    Route("GlobalScript_input_handler","keyboard_check","vsp_test_physical_hold",1);
    Route("GlobalScript_input_handler","keyboard_check_released","vsp_test_physical_release",1);
}
foreach(var entry in Data.Code.Where(c=>c.ParentEntry==null && c.Name.Content!="gml_GlobalScript_vsp_test")) {
    foreach (var ins in entry.Instructions.Where(i=>i.Kind==Op.Call)) {
        if(ins.ValueFunction.Name.Content=="ini_write_real") ins.ValueFunction=Fn("vsp_test_write_real");
        else if(ins.ValueFunction.Name.Content=="ini_write_string") ins.ValueFunction=Fn("vsp_test_write_string");
        else if(ins.ValueFunction.Name.Content=="steam_set_achievement") ins.ValueFunction=Fn("vsp_test_achievement");
    }
}
Console.WriteLine("VSP BUILD OK QA");
