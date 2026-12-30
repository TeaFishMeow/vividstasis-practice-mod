// Drive the actual settings object. Keep alternate keyboard layouts confined
// to the QA save namespace. Run keys-reload immediately after a keys case.
function vsp_test_keycase() {
    return variable_global_exists("vsptest_case") && string_pos("keys",global.vsptest_case)==1;
}
function vsp_test_physical_press(_key) {
    if (!vsp_test_keycase()) return keyboard_check_pressed(_key);
    return vsp_test_press(_key);
}
function vsp_test_physical_hold(_key) {
    if (!vsp_test_keycase()) return keyboard_check(_key);
    return vsp_test_modifier(_key);
}
function vsp_test_physical_release(_key) {
    if (!vsp_test_keycase() || global.vsptest_case=="keys-native") return keyboard_check_released(_key);
    return global.vsptest_released==_key;
}
function vsp_test_layout(_keys,_a,_b,_c,_d) {
    return _keys[0]==_a && _keys[1]==_b && _keys[2]==_c && _keys[3]==_d;
}
function vsp_test_lane_inputs() {
    var _custom=[37,32,39,186];
    var _old=[83,68,74,75];
    var _ok=true;
    for (var _i=0;_i<4;_i++) {
        global.vsptest_keycode=_custom[_i];
        global.vsptest_mod=_custom[_i];
        for (var _j=0;_j<4;_j++) {
            if (input_lane_check_pressed(_j)!=(_j==_i) || input_lane_check(_j)!=(_j==_i)) _ok=false;
        }
        for (var _j=0;_j<3;_j++) {
            if (input_bumper_check_pressed(_j)!=(_i==_j || _i==_j+1)) _ok=false;
        }
        global.vsptest_keycode=_old[_i];
        global.vsptest_mod=-1;
        global.vsptest_released=_custom[_i];
        if (input_lane_check_pressed(_i) || input_lane_check(_i) || !input_lane_check_released(_i)) _ok=false;
    }
    vsp_test_reset_inputs();
    vsp_test_assert(_ok,"four remapped lanes, holds, releases and all three bumpers in room "+room_get_name(room));
}
function vsp_test_keys_options(_t) {
    if (global.vsptest_case=="keys-native") {
        vsp_test_keys_native(_t);
        return;
    }
    if (_t==1) {
        var _n=array_length(global.system_options);
        vsp_keys_install();
        vsp_perf_install();
        var _list=global.options_categories[2].options;
        vsp_test_assert(array_length(global.system_options)==_n && global.system_options[_list[0]].name=="Lane Keys"
            && global.system_options[_list[array_length(_list)-1]].name=="Keyboard Configuration","one shortcut above stock advanced keyboard settings");
        if (global.vsptest_case=="keys-reload") {
            vsp_test_assert(vsp_test_layout(vsp_keys_current(),37,32,39,186),"saved bindings survived cold restart");
            vsp_test_lane_inputs();
            show_debug_message("VSP QA END");
            game_end();
            return;
        }
        global.vsptest_snapshot=vsp_test_saves();
        global.vsptest_profile=vsp_test_hash("profile")+"/"+vsp_test_hash("highscore_table");
        global.vsptest_watch=true;
        global.vsptest_keycode=69;
    }
    if (_t==3) global.vsptest_keycode=69;
    if (_t==5) {
        vsp_test_assert(global.op_quick_restart && global.quick_restart_key==82,"settings loaded active quick restart");
        vsp_test_assert(tab==2 && cursor_pos==0 && sel_option.name=="Lane Keys" && vsp_keys_summary()=="S D J K","Gameplay starts on current layout");
    }
    if (_t==44) screen_save("lane-list.png");
    if (_t==45 || _t==48) global.vsptest_keycode=vk_enter;
    if (_t==47) {
        vsp_test_assert(vsp_panel!=undefined && vsp_panel.focus==4 && vsp_panel.capture==-1,"Enter opens editor on Set all");
        screen_save("lane-keys.png");
    }
    if (_t==49) {
        vsp_test_assert(vsp_panel.capture==0,"Enter starts recording without binding itself");
        global.vsptest_keycode=82;
    }
    if (_t==50) {
        vsp_test_assert(vsp_panel.capture==0 && string_pos("Quick Restart",vsp_panel.message)>0,"active quick retry is reserved");
        global.vsptest_keycode=vk_enter;
    }
    if (_t==51) {
        vsp_test_assert(vsp_panel.capture==0 && string_pos("Menu",vsp_panel.message)>0,"confirm key is reserved");
        global.vsptest_keycode=65;
        global.vsptest_chord=66;
    }
    if (_t==52) {
        vsp_test_assert(vsp_panel.capture==0 && string_pos("one key",vsp_panel.message)>0,"ignore simultaneous presses");
        global.vsptest_keycode=65;
        global.vsptest_mod=vk_control;
    }
    if (_t==53) {
        vsp_test_assert(vsp_panel.capture==0,"ignore OS shortcut");
        global.vsptest_keycode=87;
    }
    if (_t==54) global.vsptest_mod=87;
    if (_t==55) {
        vsp_test_assert(tab==2 && vsp_panel.capture==1 && vsp_panel.draft[0]==87,"W stays in editor and held key never repeats");
        global.vsptest_keycode=87;
    }
    if (_t==56) {
        vsp_test_assert(vsp_panel.capture==1 && string_pos("already",vsp_panel.message)>0,"reject duplicate in sequence");
        screen_save("lane-duplicate.png");
        global.vsptest_keycode=vk_escape;
    }
    if (_t==57) {
        vsp_test_assert(vsp_panel.capture==-1 && vsp_test_layout(vsp_panel.draft,83,68,74,75),"Esc reverts unfinished recording");
        global.vsptest_mouse=[50,126,mb_left];
    }
    if (_t==58) global.vsptest_keycode=69;
    if (_t==59) {
        vsp_test_assert(vsp_panel.capture==1 && tab==2,"E never leaks to next tab");
        global.vsptest_focused=false;
    }
    if (_t==60) {
        vsp_test_assert(vsp_panel.capture==-1 && vsp_panel.draft[0]==83,"focus loss rolls back incomplete recording");
        global.vsptest_mouse=[52,60,mb_left];
    }
    if (_t==61) global.vsptest_keycode=68;
    if (_t==62) {
        vsp_test_assert(vsp_test_layout(vsp_panel.draft,68,83,74,75) && global.l2in==83,"single edit swaps two keys without saving");
        global.vsptest_mouse=[175,129,mb_left];
    }
    if (_t==63) {
        vsp_test_assert(vsp_panel==undefined && global.vsptest_writes==0 && vsp_test_saves()==global.vsptest_snapshot,"Cancel leaves all three files untouched");
        global.vsptest_mouse=[157,88,mb_left];
    }
    if (_t==64) {
        vsp_test_assert(vsp_panel!=undefined,"mouse opens first row");
        global.vsptest_keycode=vk_up;
    }
    if (_t==65) global.vsptest_keycode=vk_right;
    if (_t==66) {
        vsp_test_assert(vsp_panel.focus==1 && cursor_pos==0,"keyboard moves between controls");
        global.vsptest_keycode=vk_enter;
    }
    if (_t==67) global.vsptest_keycode=70;
    if (_t==68) global.vsptest_keycode=vk_enter;
    if (_t==69) {
        vsp_test_assert(vsp_panel==undefined && vsp_test_layout(vsp_keys_current(),83,70,74,75) && global.vsptest_writes==1,"Apply commits only one changed binding");
        global.vsptest_keycode=vk_enter;
    }
    if (_t==70) global.vsptest_mouse=[110,125,mb_left];
    if (_t==71) {
        vsp_test_assert(vsp_test_layout(vsp_panel.draft,83,68,74,75) && global.l3in==70,"SDJK reset is a draft");
        global.vsptest_mouse=[255,125,mb_left];
    }
    if (_t==72) {
        vsp_test_assert(global.l3in==68 && global.vsptest_writes==2,"Apply reset restores default");
        global.vsptest_keycode=vk_enter;
    }
    if (_t==73) global.vsptest_mouse=[250,125,mb_left];
    if (_t==74) {
        vsp_test_assert(vsp_panel==undefined && global.vsptest_writes==2,"unchanged Apply skips disk writes");
        global.vsptest_keycode=vk_enter;
    }
    if (_t==75) global.vsptest_keycode=vk_enter;
    if (_t==76) global.vsptest_keycode=vk_left;
    if (_t==77) global.vsptest_keycode=vk_space;
    if (_t==78) {
        screen_save("lane-recording.png");
        global.vsptest_keycode=vk_right;
    }
    if (_t==79) global.vsptest_keycode=186;
    if (_t==80) {
        vsp_test_assert(vsp_test_layout(vsp_panel.draft,37,32,39,186) && vsp_panel.focus==7 && vsp_panel.capture<0,"record arrows, Space and punctuation");
        global.vsptest_mod=vk_space;
        global.vsptest_keycode=vk_left;
    }
    if (_t==81) {
        screen_save("lane-test.png");
        vsp_test_assert(vsp_panel.focus==7,"auditioning arrows leaves focus on Apply");
        global.vsptest_keycode=vk_left;
        global.vsptest_mod=vk_shift;
    }
    if (_t==82) {
        vsp_test_assert(vsp_panel.focus==6,"Shift arrows still move between controls");
        global.vsptest_keycode=vk_right;
        global.vsptest_mod=vk_shift;
    }
    if (_t==83) {
        global.vsptest_keycode=vk_enter;
    }
    if (_t==84) {
        vsp_test_assert(vsp_panel==undefined && vsp_test_layout(vsp_keys_current(),37,32,39,186) && global.vsptest_writes==6,"custom keys live immediately");
        vsp_test_lane_inputs();
        vsp_test_assert(global.vsptest_profile==vsp_test_hash("profile")+"/"+vsp_test_hash("highscore_table"),"no score or profile changes");
        ini_open("system");
        var _other=ini_read_real("bindings","restart",0)==82 && ini_read_real("bindings","mconf",0)==13
            && ini_read_real("bindings","mcanc",0)==27 && ini_read_real("bindings","lslide",0)==160 && ini_read_real("bindings","rslide",0)==161;
        ini_close();
        vsp_test_assert(_other,"other bindings preserved");
        global.vsptest_watch=false;
        global.vsptest_writes=0;
    }
    if (_t==86) {
        screen_save("lane-saved.png");
        if (global.vsptest_case=="keys" || string_pos("font",global.vsptest_case)>0) {
            show_debug_message("VSP QA END");
            game_end();
            return;
        }
        global.vsptest_counter=0;
        room_goto(scene_songselect_old);
    }
}

// Exercise GameMaker's own key state instead of substituting simulated
// pressed/held results. These calls are local to the QA game window.
function vsp_test_keys_native(_t) {
    if (_t==1) {
        vsptest_native_stage=0;
        show_debug_message("VSP QA INPUT "+string(window_handle()));
    }
    if (keyboard_check_pressed(vk_anykey)) show_debug_message("VSP QA engine pressed "+string(keyboard_lastkey));
    if (vsptest_native_stage==0 && tab==2) {
        vsp_test_assert(sel_option.name=="Lane Keys","engine E key navigates to Gameplay");
        vsptest_native_stage++;
    }
    if (vsptest_native_stage==1 && vsp_panel!=undefined && vsp_panel.capture==0) {
        vsp_test_assert(true,"engine Enter starts editor and recording");
        vsptest_native_stage++;
    }
    if (vsptest_native_stage==2 && vsp_panel.capture<0) {
        vsp_test_assert(vsp_panel.capture<0 && vsp_test_layout(vsp_panel.draft,68,70,74,75),"engine D F J K recorded");
        screen_save("lane-dfjk.png");
        vsptest_native_stage++;
    }
    if (vsptest_native_stage==3 && vsp_panel==undefined) {
        vsp_test_assert(vsp_panel==undefined && vsp_test_layout(vsp_keys_current(),68,70,74,75),"engine Enter applies DFJK");
        vsptest_native_stage++;
    }
    if (vsptest_native_stage==4 && keyboard_check_pressed(70)) {
        vsp_test_assert(input_lane_check(1) && !input_lane_check(0) && input_bumper_check(0) && input_bumper_check(1),"engine F key controls lane 2 and both adjacent bumpers");
        vsptest_native_stage++;
    }
    if (vsptest_native_stage==5 && keyboard_check_released(70)) {
        vsp_test_assert(!input_lane_check(1),"engine F released");
        show_debug_message("VSP QA END");
        game_end();
    }
    if (_t>720) vsp_test_assert(false,"engine input timeout at stage "+string(vsptest_native_stage));
}
function vsp_test_keys_transport(_t) {
    if (_t==1) {
        vsp_test_assert(!vsp_key_free(32) && !vsp_key_free(37) && !vsp_key_free(39),"all transport keys reserved for lanes");
        global.vsptest_keycode=vk_space;
    }
    if (_t==2) {
        vsp_test_assert(!global.paused && prepaused,"Space belongs to lane");
        global.vsptest_keycode=vk_right;
    }
    if (_t==3) global.vsptest_keycode=vk_left;
    if (_t==4) {
        vsp_test_assert(!global.paused && prepaused,"arrows do not seek");
        global.vsptest_mouse=[32,51,mb_left];
    }
    if (_t==6) {
        vsp_test_assert(global.paused,"click pauses with Space assigned");
        global.vsptest_mouse=[85,63,mb_left];
    }
    if (_t==8) {
        vsp_test_assert(global.paused && cpos==5,"click forward while paused");
        screen_save("lane-transport.png");
        global.vsptest_mouse=[20,63,mb_left];
    }
    if (_t==10) {
        vsp_test_assert(global.paused && cpos==0,"click back while paused");
        global.vsptest_mouse=[45,51,mb_left];
    }
    if (_t==18) {
        vsp_test_assert(!global.paused && cpos>0 && global.currentscore==0 && global.vsptest_writes==0,"click resumes unscored play");
        vsp_seek(vsp_length-0.08);
    }
    if (_t>180) vsp_test_assert(false,"lane test exit timeout");
}
