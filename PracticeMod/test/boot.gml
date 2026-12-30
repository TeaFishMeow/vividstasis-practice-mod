function vsp_test_before_boot() {
show_debug_message("VSP QA namespace " + game_save_id);
if (string_lower(filename_name(string_delete(game_save_id,string_length(game_save_id),1)))!="vsptrainingqa") {
    show_debug_message("VSP QA ABORT save namespace");
    game_end();
    return true;
}
exception_unhandled_handler(function(_e) {
    show_debug_message("VSP QA FAIL " + string(_e));
    game_end();
    return true;
});
var _casefile=file_text_open_read("testcase.txt");
global.vsptest_case=file_text_read_string(_casefile);
file_text_close(_casefile);
var _qa_case=global.vsptest_case;
global.vsptest_mode=0;
if (string_pos("perf-balanced",_qa_case)>0) global.vsptest_mode=1;
if (string_pos("perf-max",_qa_case)>0) global.vsptest_mode=2;
global.vsptest_watch=false;
ini_open("profile");
ini_write_real("profile","is_v5_save",1);
ini_write_real("profile","initialized",0);
ini_write_real("profile","story_progress",0);
ini_write_real("profile","last_freeplay_pack",0);
ini_write_real("profile","last_freeplay_difficulty",0);
ini_write_real("profile","last_freeplay_difficulty2",0);
ini_write_real("profile","last_freeplay_max_level",26);
ini_close();
ini_open("highscore_table");
ini_write_real("44","OPENING",246810);
ini_close();
ini_open("system");
ini_write_real("config","music_volume",0);
ini_write_real("config","use_gamemaker_audio",0);
ini_write_real("config","fullscreen",0);
ini_write_real("config","windowsize",2);
ini_write_real("config","vsync",0);
ini_write_real("config","bgparticles",string_pos("none",_qa_case)>0 ? 0 : 1);
ini_write_real("config","gameplay_glow",1);
ini_write_real("config","particles",0);
ini_write_real("config","optimization_mode",global.vsptest_mode);
ini_write_real("config","quick_restart",1);
if (_qa_case!="keys-reload") {
    var _defaults=[83,68,74,75];
    for (var _i=0;_i<4;_i++) ini_write_real("bindings","lane"+string(_i+1),_defaults[_i]);
}
ini_write_real("bindings","mconf",13);
ini_write_real("bindings","mcanc",27);
ini_write_real("bindings","restart",82);
ini_write_real("bindings","lslide",160);
ini_write_real("bindings","rslide",161);
ini_write_real("config","vsptest_cookie",get_timer());
ini_close();
ini_open("system");
var _written=ini_read_real("config","vsptest_cookie",-1);
ini_close();
if (_written < 0) {
    show_debug_message("VSP QA FAIL QA folder is not writable");
    game_end();
    return true;
}
audio_master_gain(0);
return false;
}
function vsp_test_ime() {
    window_set_caption("VSPTrainingQA");
}
function vsp_test_after_boot() {
vsp_test_assert(global.op_optimization_mode==global.vsptest_mode,"game read persisted mode "+string(global.vsptest_mode));
var _ids=global.options_categories[0].options;
var _id=_ids[array_length(_ids)-1];
vsp_test_assert(global.options_categories[0].title=="Video / Performance" && global.system_options[_id].name=="Optimization Mode" && global.system_options[_id].max_value==2,"three choices in video settings");
global.vsptest_saved_fx=[global.op_bgparticles,global.op_particles,global.op_gameplay_glow];
global.op_music_volume=0;
global.op_se_volume=0;
global.op_pause_unfocus=false;
global.op_richpresence=false;
global.op_fullscreen=false;
global.op_windowscale=2;
global.op_fpscap=1;
global.op_vsync=0;
global.op_autoplay=false;
global.op_quick_restart=true;
global.vsptest_stage=0;
global.vsptest_counter=0;
global.vsptest_mark=0;
global.vsptest_play=0;
global.vsptest_writes=0;
global.vsptest_watch=false;
global.vsptest_input=-1;
global.vsptest_keycode=-1;
global.vsptest_chord=-1;
global.vsptest_released=-1;
global.vsptest_mod=-1;
global.vsptest_mouse=[0,0,0];
global.vsptest_saved_speed=global.op_note_speed;
global.vsptest_saved_mirror=global.op_mirror;
global.vsptest_song=-1;
if (string_pos("gm",global.vsptest_case)>0) global.op_use_gamemaker_audio=true;
if (string_pos("font",global.vsptest_case)>0) {
    global.op_legacy_font=(string_pos("font1",global.vsptest_case)>0) ? 1 : 2;
    set_default_fonts();
}
show_debug_message("VSP QA case "+global.vsptest_case+" gm="+string(global.op_use_gamemaker_audio));
global.vsptest_begin_time=get_timer();
vsp_test_pages("boot");
show_debug_message("VSP QA booted");
}

function vsp_test_pages(_tag) {
    var _pages=texturegroup_get_textures("Default");
    var _ready=[];
    for(var _p=0;_p<array_length(_pages);_p++) {
        if(texture_is_ready(_pages[_p])) array_push(_ready,_p+1);
    }
    show_debug_message("VSP QA pages "+_tag+" time="+string((get_timer()-global.vsptest_begin_time) div 1000)+" count="+string(array_length(_ready))+" first="+string(_pages[0])+" last="+string(_pages[array_length(_pages)-1])+" ready="+string(_ready));
}
function vsp_test_loader() {
    show_debug_message("VSP QA loader tasks="+string(taskLength)+" textureGroups="+string(textureGroups));
}
