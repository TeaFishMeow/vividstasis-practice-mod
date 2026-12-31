// Session-only state. No option ID or save key is registered for practice.
global.vsp_session = undefined;
global.vsp_return = undefined;

function vsp_active() {
    return global.vsp_session != undefined;
}

function vsp_menu_create() {
    vsp_available = room == scene_songselect_old && object_index == o_songselect_newconfirm
        && !global.multiplayerLobby && variable_instance_exists(id, "songselect")
        && instance_exists(songselect) && songselect.object_index == o_songselect_main
        && !bypass_unlocks && select_difficulties && !betweenspace_mode;
    if (!vsp_available) return;
    array_push(options, {name: "Practice Mode", type: 0, choices: ["OFF", "ON / NO SCORE"]});
    array_push(options, {name: "Adaptive Speed", type: 0,
        choices: ["OFF", "GENTLE", "TRAINING", "AGGRESSIVE"]});
    array_push(options, {name: "Speed Range", type: 0,
        choices: ["STANDARD", "WIDE", "EXTREME"]});
    array_push(options, {name: "Fixed Scroll Speed", type: 0,
        choices: ["OFF", "ON"]});
}

function vsp_option_index(_name) {
    for (var _i=0; _i<array_length(options); _i++) {
        if (options[_i].name==_name) return _i;
    }
    return -1;
}

function vsp_option_value(_name,_fallback) {
    var _i=vsp_option_index(_name);
    if (_i<0 || _i>=array_length(option_values)) return _fallback;
    return option_values[_i];
}

function vsp_selected() {
    var _i=vsp_option_index("Practice Mode");
    return variable_instance_exists(id,"vsp_available") && vsp_available && loaded_options
        && _i>=0 && option_values[_i] == 1;
}

function vsp_begin_label(_x,_y,_text) {
    draw_text(_x,_y,vsp_selected() ? "START PRACTICE" : _text);
}

// The stock menu writes each key on arrow press and again on confirmation.
// Retain its original read/preview logic, detach keys ONLY from this menu's private options.
function vsp_menu_loaded() {
    if (!variable_instance_exists(id,"vsp_available") || !vsp_available) return;
    vsp_keys = [];
    vsp_before = [];
    for (var _i=0; _i<array_length(options); _i++) {
        var _o=options[_i];
        vsp_before[_i]=option_values[_i];
        vsp_keys[_i]=undefined;
        if (variable_struct_exists(_o,"key")) {
            vsp_keys[_i]=_o.key;
            variable_struct_remove(_o,"key");
        }
    }
    vsp_original_confirm=on_confirm;
    vsp_original_cancel=on_cancel;
    on_confirm=method(id,vsp_confirm);
    on_cancel=method(id,vsp_cancel);
}

function vsp_commit_options(_changed_only) {
    for (var _i=0; _i<array_length(vsp_keys); _i++) {
        var _k=vsp_keys[_i];
        if (_k!=undefined && (!_changed_only || vsp_before[_i]!=option_values[_i])) {
            ini_open(_k[0]);
            ini_write_real(_k[1],_k[2],option_values[_i]);
            ini_close();
        }
    }
    // These controls are deliberately session-only. The stock loader leaves
    // options without a prop/key at zero, which gives every new practice
    // entry a predictable default and never touches an INI file.
    var _adaptive=vsp_option_index("Adaptive Speed");
    var _range=vsp_option_index("Speed Range");
    var _fixed=vsp_option_index("Fixed Scroll Speed");
    if (_adaptive>=0) option_values[_adaptive]=0;
    if (_range>=0) option_values[_range]=0;
    if (_fixed>=0) option_values[_fixed]=0;
}

function vsp_previous_settings() {
    var _prefs={};
    for (var _i=0; _i<array_length(vsp_keys); _i++) {
        var _o=options[_i];
        if (vsp_keys[_i]!=undefined && variable_struct_exists(_o,"prop")) {
            variable_struct_set(_prefs,_o.prop[1],vsp_before[_i]);
        }
    }
    return _prefs;
}

function vsp_restore(_snapshot) {
    var _keys=variable_struct_get_names(_snapshot);
    for (var _i=0; _i<array_length(_keys); _i++) {
        var _k=_keys[_i];
        variable_global_set(_k,variable_struct_get(_snapshot,_k));
    }
}

function vsp_cancel() {
    if (!is_active) return;
    if (vsp_selected()) vsp_restore(vsp_previous_settings());
    else vsp_commit_options(true);
    method_call(vsp_original_cancel,[]);
}

function vsp_confirm() {
    if (!is_active) return;
    if (!vsp_selected()) {
        vsp_commit_options(false);
        method_call(vsp_original_confirm,[]);
        return;
    }
    // The stock Step event already checked availability. Recheck before the alternate entry.
    if (global.multiplayerLobby || !global.unlocked_songs[song.song_id][selected_difficulty]) return;
    is_active=false;
    var _prior=vsp_previous_settings();
    var _keys=["decrypt_mode","boost_mode","paused","started_song","room_after_song","results_room",
        "skip_results","skip_results_transition","actually_skip_results","skip_fc_indicator",
        "soundscan_challenge","soundscan_arcade_vice_level","disable_pause","obscure_info",
        "in_soundscan","in_betweenspace","course_mode","boundary_shatter","song_shatter",
        "song_id_last","songselect_difficulty","songname","songartist","df_load","songdifficulty",
        "songdifficultyconstant","note_designer","rscore_last","controllermode","noteoffset",
        "ch_load","loadjacket","loadaudio","resultsdiff","failed","allmine_titles_valid",
        "allhitallmine_title_met","nohitallmine_title_met","currentcombo","maxcombo","currentscore",
        "minusscore","gamescore","notecount","notevalue","accuracy","x_accuracy","std_dev",
        "count_early_miss","count_early_good","count_early_great","count_early_crit","count_acrit",
        "count_late_crit","count_late_great","count_late_good","count_late_miss","count_crit",
        "count_great","count_good","count_miss","earlynotes","latenotes","experiencing_lane"];
    for (var _i=0; _i<array_length(_keys); _i++) {
        if (variable_global_exists(_keys[_i])) variable_struct_set(_prior,_keys[_i],variable_global_get(_keys[_i]));
    }
    var _s=songselect;
    var _focus={last_freeplay_pack:global.selected_pack,last_freeplay_song:song.song_id,
        last_freeplay_song_diff:_s.songs[_s.cursor_pos][1],last_freeplay_difficulty:_s.primary_difficulty,
        last_freeplay_difficulty2:_s.secondary_difficulty,last_freeplay_min_level:_s.level_range_start,
        last_freeplay_max_level:_s.level_range_end};
    var _adaptive=vsp_option_value("Adaptive Speed",0);
    var _range=vsp_option_value("Speed Range",0);
    var _fixed=vsp_option_value("Fixed Scroll Speed",0);
    var _min=25;
    var _max=200;
    if (_range==1) {
        _min=10;
        _max=300;
    } else if (_range>=2) {
        _min=10;
        _max=500;
    }
    global.vsp_session={prior:_prior,focus:_focus,rate:100,mark_a:-1,mark_b:-1,loops:0,
        adaptive_mode:_adaptive,adaptive_charge:50,adaptive_target:50,
        adaptive_last_change:-1000000000,adaptive_streak:0,
        range_mode:_range,min_rate:_min,max_rate:_max,fixed_scroll:_fixed,
        scroll_base:1};
    global.boost_mode=0;
    global.disable_pause=false;
    global.soundscan_arcade_vice_level=0;
    if (variable_global_exists("soundscan_challenge")) global.soundscan_challenge=0;
    start_song(song.song_id,selected_difficulty,{
        gameplay_room:scene_gameplay,clear_room:scene_songselect_old,fail_room:scene_songselect_old,
        quit_room:scene_songselect_old,results_room:scene_songselect_old,decrypt_style:global.decrypt_styles[0],
        skip_intro:true,skip_results:true,skip_results_transition:true,actually_skip_results:true,skip_fc_indicator:true
    });
}

// Reuse the already-loaded unlock table on a practice return. This avoids running
// progression checks (and their writes) on a session with no results.
function vsp_enter_select() {
    if (!vsp_active()) {
        process_song_unlocks();
        return;
    }
    var _session=global.vsp_session;
    global.paused=false;
    global.started_song=false;
    global.skip_results=false;
    global.actually_skip_results=false;
    global.skip_results_transition=false;
    global.skip_fc_indicator=false;
    global.results_room=scene_results_2023;
    vsp_restore(_session.prior);
    global.vsp_return={};
    var _keys=variable_struct_get_names(_session.focus);
    for (var _i=0; _i<array_length(_keys); _i++) {
        var _k=_keys[_i];
        if (variable_global_exists(_k)) variable_struct_set(global.vsp_return,_k,variable_global_get(_k));
    }
    vsp_restore(_session.focus);
    global.vsp_session=undefined;
}

function vsp_select_ready() {
    if (global.vsp_return!=undefined) {
        vsp_restore(global.vsp_return);
        global.vsp_return=undefined;
    }
}
