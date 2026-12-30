if (Data.GeneralInfo.BytecodeVersion!=17 || Data.Code.Count!=22033 || Data.Sounds.Count!=664)
    throw new Exception("Unexpected game build. Do not mix mods or install over a newer data.win.");
Import("vsp_practice","menu.gml","transport.gml","hud.gml","ime_guard.gml");
Import("vsp_performance","performance.gml");
Import("vsp_lane_keys","lane_keys.gml");
var pages=Data.TextureGroupInfo.Single(g=>g.Name.Content=="default").TexturePages;
if (pages.Count!=78 || pages.Where((p,i)=>Data.EmbeddedTextures.IndexOf(p.Resource)!=i+1).Any())
    throw new Exception("Unexpected Default texture group layout");
After("Object_obj_pre_init_Create_0","vsp_start_ime_guard");
After("Object_obj_pre_init_Create_0","vsp_keys_install");
After("Object_obj_pre_init_Create_0","vsp_perf_install");
After("Object_o_options2025_Create_0","vsp_keys_init");
Before("Object_o_options2025_Step_0","vsp_keys_step",true);
// The stock list uses three overlapping viewports. Draw the editor once on
// the GUI layer without changing the cameras, clipping or selected option.
if (Data.Code.ByName("gml_Object_o_options2025_Draw_64")!=null)
    throw new Exception("Unexpected existing settings GUI event");
var keyGui=Data.GameObjects.RequireByName("o_options2025").EventHandlerFor(EventType.Draw, EventSubtypeDraw.DrawGUI, Data);
keyGui.Append(Run("vsp_keys_draw"));
Route("Object_obj_resource_loader_Create_0","texturegroup_get_textures","vsp_prefetch_pages",1);
After("Object_o_songselect_newconfirm_Create_0","vsp_menu_create");
After("Object_o_songselect_newconfirm_Other_10","vsp_menu_loaded");
MenuLabel("Object_o_songselect_newconfirm_Draw_64");
MenuLabel("Object_o_songselect_newconfirm_Draw_0");
Route("Object_o_songselect_main_Create_0","gml_Script_process_song_unlocks","vsp_enter_select",1);
After("Object_o_songselect_main_Create_0","vsp_select_ready");
After("Object_o_songselect_main_Create_0","vsp_trim_pages");
Before("Object_cc_Create_0","vsp_prepare");
Before("Object_cc_Create_0","vsp_perf_gameplay_begin");
After("Object_cc_Create_0","vsp_ready");
Before("Object_cc_Step_1","vsp_step",true);
SkipVisualUpdates();
Before("Object_cc_Step_2","vsp_active",true);
Before("Object_cc_Draw_0","vsp_game_overlay",true);
Before("Object_cc_Draw_64","vsp_hud",true);
Before("Object_cc_CleanUp_0","vsp_cleanup");
Before("Object_cc_CleanUp_0","vsp_perf_gameplay_end");
Protect("scr_OLDTVFilter_Setup","vsp_oldtv_setup_guard");
Protect("scr_OLDTVFilter_Draw","vsp_oldtv_draw_guard");
foreach(var obj in new[]{"self","nhmenu","stopmotion"})
    Before("Object_obj_"+obj+"_shader_CleanUp_0","vsp_oldtv_cleanup");
ParticleDensity("GlobalScript_handle_judgement",2);
ParticleDensity("Object_o_combodisplay_Other_10",2);
ParticleDensity("Object_o_songgameplay_particlesystem_Step_0",2);
Protect("spawn_square_note_particles","vsp_square_guard");
Protect("spawn_diamond_note_particles","vsp_diamond_guard");
Before("Object_o_songgameplay_particlesystem_Step_0","vsp_minimal_particles",true);
Before("Object_o_songgameplay_particlesystem_Draw_0","vsp_minimal_particles",true);
Before("Object_o_songselect_particlesystem_Step_0","vsp_menu_particles",true);
Before("Object_obj_songselectbgeffect_Step_0","vsp_menu_particles",true);
Before("Object_obj_optimized_glow_141_Draw_0","vsp_glow_guard",true);
Before("Object_obj_optimized_glow_256_Draw_0","vsp_glow_guard",true);
Before("Object_o_combodisplay_Other_11","vsp_active",true);
Before("Object_obj_judgement_display_Other_10","vsp_text_judgement",true);
Before("Object_o_safestate_cd_gimmick_Create_0","vsp_skip_special",true);
Before("Object_o_desparola_cd_gimmick_Create_0","vsp_skip_special",true);
Route("GlobalScript_handle_judgement","gml_Script_handle_judgement","vsp_judge",2);
Protect("save_highscores","vsp_active");
Protect("unlock_profile_title","vsp_active");
Protect("unlock_achievement","vsp_active");
File.WriteAllLines(Path.GetFullPath(".tools/practice-install.log"), log);
Console.WriteLine("VSP BUILD OK RELEASE "+log.Count+" integrations, "+Data.Code.Count+" entries.");
