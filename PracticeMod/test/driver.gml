function vsp_test_assert(_pass,_name) {
    if (!_pass) {
        show_debug_message("VSP QA FAIL "+_name);
        game_end();
    } else show_debug_message("VSP QA PASS "+_name);
}
function vsp_test_hash(_path) {
    if (!file_exists(_path)) return "absent";
    var _buf=buffer_load(_path);
    var _result=buffer_sha1(_buf,0,buffer_get_size(_buf));
    buffer_delete(_buf);
    return _result;
}
function vsp_test_saves() {
    return vsp_test_hash("profile")+"/"+vsp_test_hash("system")+"/"+vsp_test_hash("highscore_table");
}
function vsp_test_audit(_s,_k) {
    if (variable_global_exists("vsptest_watch") && global.vsptest_watch) {
        global.vsptest_writes++;
        show_debug_message("VSP QA WRITE "+_s+" / "+_k);
    }
}
function vsp_test_write_real(_s,_k,_v) {
    vsp_test_audit(_s,_k);
    ini_write_real(_s,_k,_v);
}
function vsp_test_write_string(_s,_k,_v) {
    vsp_test_audit(_s,_k);
    ini_write_string(_s,_k,_v);
}
function vsp_test_achievement(_k) {
    vsp_test_audit("steam",_k);
    return false;
}
function vsp_test_key(_k) {
    return global.vsptest_input==_k || (string_pos("keys",global.vsptest_case)==1 && input_keyboard_check(0,_k));
}
function vsp_test_press(_k) {
    if (global.vsptest_case=="keys-native") return keyboard_check_pressed(_k);
    if (_k==vk_anykey) return global.vsptest_keycode>=0;
    return global.vsptest_keycode==_k || global.vsptest_chord==_k;
}
function vsp_test_modifier(_k) {
    if (global.vsptest_case=="keys-native") return keyboard_check(_k);
    return global.vsptest_mod==_k || global.vsptest_chord==_k;
}
function vsp_test_focus() {return global.vsptest_focused;}
function vsp_test_mouse_x(_dev) {return global.vsptest_mouse[0]*display_get_gui_width()/320;}
function vsp_test_mouse_y(_dev) {return global.vsptest_mouse[1]*display_get_gui_height()/180;}
function vsp_test_held(_k) {return global.vsptest_mouse[2]==_k || global.vsptest_mouse[2]==-1;}
function vsp_test_click(_k) {return global.vsptest_mouse[2]==_k;}
function vsp_test_reset_inputs() {
    global.vsptest_focused=true;
    global.vsptest_input=-1;
    global.vsptest_keycode=-1;
    global.vsptest_chord=-1;
    global.vsptest_released=-1;
    global.vsptest_mod=-1;
    global.vsptest_mouse=[0,0,0];
}
function vsp_test_enter() {
    vsp_test_pages("init");
    var _num=array_length(vsp_prefetch_pages("Default"));
    vsp_test_assert(global.vsptest_mode==0 ? _num==78 : _num<78,"preload filter, "+string(_num)+" Default pages");
    vsp_test_assert(array_length(vsp_prefetch_pages("tg_scene_e12"))==2,"non-default texture group retained");
    global.force_song_select=-1;
    global.in_soundscan=false;
    global.in_betweenspace=false;
    global.bossindex=0;
    global.op_richpresence=false;
    global.is_horizon_course=false;
    global.is_ver3=true;
    global.still_in_prologue=false;
    if (global.vsptest_case=="settings-normal" || string_pos("keys",global.vsptest_case)==1) {
        room_goto(scene_options);
        return;
    }
    show_debug_message("VSP QA init to songselect");
    room_goto(scene_songselect_old);
}
function vsp_test_select() {
    if (string_pos("tvcheck",global.vsptest_case)>0) {
        vsp_test_tv();
        return;
    }
    vsp_test_reset_inputs();
    global.vsptest_counter++;
    var _t=global.vsptest_counter;
    var _dense=string_pos("dense",global.vsptest_case)>0;
    var _bench=string_pos("bench",global.vsptest_case)>0;
    if (_t==2 && _dense) {
        var _index=0;
        var _best=-1;
        for (var _j=0;_j<array_length(songs);_j++) {
            var _song=songs[_j][0];
            if (global.unlocked_songs[_song][2]) {
                var _notes=LoadSongDataNoteCount(global.song_list[_song].chart_id,"FINALE");
                if (_notes>_best) {
                    _best=_notes;
                    _index=_j;
                }
            }
        }
        change_song(_index-cursor_pos);
        show_debug_message("VSP QA densest available FINALE notes="+string(_best));
        global.op_timing_offset=-85;
        global.op_visual_offset=22;
        global.op_mod_judgement=1;
        global.op_text_judgements=1;
        global.op_autoplay=true;
        global.op_pacemaker=true;
        global.op_judgement_counter=true;
        global.op_fpscap=0;
        if (_bench) {
            global.op_fpscap=7;
            if (string_pos("120",global.vsptest_case)>0) global.op_fpscap=4;
            if (string_pos("500",global.vsptest_case)>0) global.op_fpscap=8;
            if (string_pos("1000",global.vsptest_case)>0) global.op_fpscap=9;
        }
    }
    if (_t==3) {
        var _otherpanel=instance_create_depth(0,0,999,o_songselect_newconfirm,
            {song:selected_song,select_difficulties:false,bypass_unlocks:true,selected_difficulty:0});
        vsp_test_assert(!_otherpanel.vsp_available && array_length(_otherpanel.options)==6,"no toggle on shared special menu");
        instance_destroy(_otherpanel);
    }
    if (_t==5) {
        vsp_test_pages("select");
        global.vsptest_snapshot=vsp_test_saves();
        global.vsptest_watch=true;
        global.vsptest_song=selected_song.song_id;
        show_debug_message("VSP QA Songselect "+string(array_length(songs))+" / "+string(selected_song.song_id));
        on_song_select();
    }
    if (_dense && (_t==9 || _t==10)) global.vsptest_input=12;
    if (_dense && _t==19) global.vsptest_input=12;
    if (_t==10) {
        vsp_test_assert(array_length(confirm_menu.options)==11,"11 options");
        vsp_test_assert(confirm_menu.options[7].name=="Practice Mode" && confirm_menu.option_values[7]==0,"Practice after Gauge defaults off");
        vsp_test_assert(confirm_menu.options[8].name=="Adaptive Speed" && confirm_menu.option_values[8]==0,"adaptive defaults off");
        vsp_test_assert(confirm_menu.options[9].name=="Speed Range" && confirm_menu.option_values[9]==0,"standard range defaults");
        vsp_test_assert(confirm_menu.options[10].name=="Fixed Scroll Speed" && confirm_menu.option_values[10]==0,"fixed scroll defaults off");
    }
    if ((_t>=12 && _t<=14) || _t==18 || (_t>=20 && _t<=22)) global.vsptest_input=14;
    if (_t==16 || _t==24) global.vsptest_input=12;
    if (_t==83) {
        vsp_test_assert(confirm_menu.options_cursor==7 && confirm_menu.option_values[7]==1,"practice on");
        vsp_test_assert(global.op_note_speed!=global.vsptest_saved_speed,"temporary speed");
        if (_dense) vsp_test_assert(global.op_mirror!=global.vsptest_saved_mirror && confirm_menu.selected_difficulty==2,"mirror and FINALE selected");
        if (string_pos("adaptive",global.vsptest_case)>0) confirm_menu.option_values[8]=2;
        if (global.vsptest_case=="speed-range") confirm_menu.option_values[9]=2;
        if (string_pos("fixed-scroll",global.vsptest_case)>0) confirm_menu.option_values[10]=1;
        screen_save("practice-panel.png");
    }
    if (_bench && _t==85) global.vsptest_input=12;
    if (_bench && _t==88) {
        vsp_test_assert(confirm_menu.option_values[7]==0,"benchmark begins in ordinary mode");
        global.vsptest_stage=3;
    }
    if (_t==90) global.vsptest_input=global.vsptest_case=="cancel" ? 5 : 4;
    if (_t==145 && global.vsptest_case=="cancel") {
        vsp_test_assert(!instance_exists(o_songselect_newconfirm) && is_selecting,"cancel back to songselect");
        vsp_test_assert(global.op_note_speed==global.vsptest_saved_speed && global.vsptest_writes==0,"cancel discards practice options");
        vsp_test_assert(vsp_test_saves()==global.vsptest_snapshot,"cancel files byte-identical");
        on_song_select();
    }
    if (_t==150 && global.vsptest_case=="cancel") {
        vsp_test_assert(confirm_menu.option_values[7]==0,"fresh menu is off");
        show_debug_message("VSP QA END");
        game_end();
    }
    if (_t==94 && global.vsptest_case!="cancel" && !_bench) {
        vsp_test_pages("return");
        var _fx=global.vsptest_saved_fx;
        vsp_test_assert(_fx[0]==global.op_bgparticles && _fx[1]==global.op_particles && _fx[2]==global.op_gameplay_glow,"visual preferences restored");
        vsp_test_assert(!vsp_active() && global.op_note_speed==global.vsptest_saved_speed,"restored settings");
        vsp_test_assert(selected_song.song_id==global.vsptest_song,"same selected song");
        vsp_test_assert(global.vsptest_writes==0,"no INI writes or Steam awards");
        vsp_test_assert(vsp_test_saves()==global.vsptest_snapshot,"three test files byte-identical");
        vsp_test_assert(global.op_mirror==global.vsptest_saved_mirror,"mirror restored");
        if (string_pos("normal",global.vsptest_case)>0) {
            global.vsptest_stage=2;
            global.vsptest_play=0;
            on_song_select();
        } else {
            show_debug_message("VSP QA END");
            game_end();
        }
    }
    if (global.vsptest_stage==2 && _t==110) {
        vsp_test_assert(confirm_menu.option_values[7]==0,"normal second entry is off");
        global.vsptest_input=4;
    }
}
function vsp_test_play() {
    global.vsptest_play++;
    vsp_test_reset_inputs();
    var _t=global.vsptest_play;
    var _s=global.vsp_session;
    if (_t==1 && string_pos("keys",global.vsptest_case)==1) vsp_test_lane_inputs();
    if (_t==3) {
        vsp_test_pages("play");
        show_debug_message("VSP QA draw surface="+string(surface_get_width(application_surface))+"x"+string(surface_get_height(application_surface))+" gui="+string(display_get_gui_width())+"x"+string(display_get_gui_height())+" window="+string(window_get_width())+"x"+string(window_get_height())+" glow="+string(surface_exists(obj_optimized_glow_141.surf_1))+"/"+string(surface_exists(obj_optimized_glow_256.surf_1)));
        var _mode=global.vsptest_mode;
        var _pref=global.vsptest_saved_fx;
        vsp_test_assert(global.vsp_play_fx==_mode,"active preset "+string(_mode));
        vsp_test_assert(_pref[0]==global.op_bgparticles && _pref[1]==global.op_particles && _pref[2]==global.op_gameplay_glow,"no user option mutation in play");
        vsp_test_assert(vsp_density()==((_mode==2 || _pref[0]==0) ? 0 : ((_mode==1) ? 2 : 1)),"correct particle density");
        vsp_test_assert(surface_exists(obj_optimized_glow_141.surf_1)==(_mode==0) && surface_exists(obj_optimized_glow_256.surf_1)==(_mode==0),"glow surfaces match preset");
        vsp_test_assert(window_get_width()==960 && window_get_height()==540 && display_get_gui_width()==320 && display_get_gui_height()==180,"unchanged window and GUI");
        if (_mode==2) {
            vsp_test_assert(!layer_get_visible("FX_film") && !layer_get_visible("FX_chroma") && !layer_get_visible("FX_contrast"),"post-processing layers off");
        }
    }
    if (global.vsptest_stage==3) {
        vsp_test_bench(_t);
        return;
    }
    if (global.vsptest_stage==2) {
        if (_t==1) {
            vsp_test_assert(!vsp_active() && !global.skip_results && !global.actually_skip_results,"normal results enabled");
            vsp_test_assert(global.vsptest_writes>0,"ordinary options still commit");
            handle_judgement_normal(126,0,false,false,false,true,true,true,0);
        }
        if (_t==4) {
            vsp_test_assert(global.currentscore>0 && global.gamescore==3 && global.currentcombo==1,"normal scoring after practice");
            show_debug_message("VSP QA END");
            game_end();
        }
        return;
    }
    if (_t==1) {
        show_debug_message("VSP QA gameplay length="+string(vsp_length)+" chartEnd="+string(lastnotems)+" gm="+string(global.op_use_gamemaker_audio)+" track="+audio_get_name(global.loadaudio)+" original="+string(audio_sound_length(global.loadaudio)));
        if (!global.op_use_gamemaker_audio) show_debug_message("VSP QA mixer length startup="+string(precise_audio_get_length()));
        vsp_test_assert(vsp_length>60 && abs(vsp_length-audio_sound_length(global.loadaudio))<0.01,"actual song length");
        vsp_test_assert(vsp_active() && !global.decrypt_mode.gauge && !instance_exists(o_score_updater),"unranked gameplay");
    }
    if (string_pos("controls",global.vsptest_case)>0) {
        vsp_test_controls(_t);
        return;
    }
    if (string_pos("keys",global.vsptest_case)==1) {
        vsp_test_keys_transport(_t);
        return;
    }
    if (string_pos("dense",global.vsptest_case)>0 || string_pos("raw",global.vsptest_case)>0) {
        vsp_test_countin(_t);
        return;
    }
    if (string_pos("pause",global.vsptest_case)>0) {
        vsp_test_pause(_t);
        return;
    }
    if (string_pos("adaptive",global.vsptest_case)>0 || global.vsptest_case=="speed-range"
        || string_pos("fixed-scroll",global.vsptest_case)>0 || global.vsptest_case=="shift-seek") {
        vsp_test_newfeatures(_t);
        return;
    }
    if (string_pos("stress",global.vsptest_case)>0) {
        vsp_test_stress(_t);
        return;
    }
    if (_t==8) global.vsptest_mouse=[70,164,mb_left];
    if (_t==9) {
        vsp_test_assert(_s.rate==95 && abs(song_speed-0.95)<0.001,"speed button");
        global.vsptest_keycode=219;
        global.vsptest_mod=vk_shift;
    }
    if (_t==10) {
        vsp_test_assert(_s.rate==70,"keyboard speed");
        global.vsptest_mouse=[160,176,mb_left];
    }
    if (_t==11) global.vsptest_mouse=[160,176,0];
    if (_t==12) {
        vsp_test_assert(abs(cpos-vsp_length/2)<0.15,"click seek");
        var _ok=true;
        for(var _i=0;_i<7;_i++) {
            var _l=lanes[_i];
            if (_l.nextNote>0 && _l.notes[_l.nextNote-1].ms>currentms+200) _ok=false;
            if (_l.nextNote<_l.noteCount && _l.notes[_l.nextNote].ms<currentms-300) _ok=false;
        }
        vsp_test_assert(_ok,"all seven lane cursors");
        global.vsptest_mark=cpos;
        handle_judgement_normal(126,0,false,false,false,false,false,false,0);
        handle_judgement_wide(137,1,true,false,false,false,false,false,4);
        vsp_test_assert(global.count_acrit==0 && global.count_early_crit==0 && global.currentcombo==0,"normal and wide hits unscored");
    }
    if (_t==35) screen_save("practice-play.png");
    if (_t==52) {
        if (!global.op_use_gamemaker_audio) show_debug_message("VSP QA mixer length in play="+string(precise_audio_get_length()));
        var _audio=global.op_use_gamemaker_audio ? audio_sound_get_track_position(playback) : precise_audio_get_time();
        show_debug_message("VSP QA clock chart="+string(cpos)+" audio="+string(_audio)+" delta="+string(cpos-global.vsptest_mark));
        vsp_test_assert(abs(_audio-cpos)<0.15,"audio follows seek");
        global.vsptest_mouse=[100,176,mb_left];
        global.vsptest_mod=vk_shift;
    }
    if (_t==53) global.vsptest_mouse=[62,176,-1];
    if (_t==54) global.vsptest_mouse=[62,176,0];
    if (_t==55) vsp_test_assert(_s.mark_b>_s.mark_a && abs(cpos-_s.mark_a)<0.15,"reverse Shift-drag loop");
    if (_t==70) screen_save("practice-loop.png");
    if (_t==75) global.vsptest_mouse=[290,165,mb_left];
    if (_t==76) {
        vsp_test_assert(_s.mark_a<0 && _s.mark_b<0,"clear");
        global.vsptest_mouse=[52,176,mb_left];
        global.vsptest_mod=vk_shift;
    }
    if (_t==77) global.vsptest_mouse=[52,176,0];
    if (_t==78) {
        global.vsptest_mouse=[53,176,mb_left];
        global.vsptest_mod=vk_shift;
    }
    if (_t==79) global.vsptest_mouse=[53,176,0];
    if (_t==80) {
        vsp_test_assert(_s.mark_b>_s.mark_a,"shift-click A/B");
        global.vsptest_mouse=[95,165,mb_left];
        vsptest_loop_start=get_timer();
        vsptest_loop_count=_s.loops;
    }
    if (_t==81) vsp_test_assert(_s.rate==100,"speed reset before repeat test");
    if (string_pos("clock",global.vsptest_case)>0 && _t>=80 && _t<=170) {
        show_debug_message("VSP QA trace "+string(_t)+" "+string_format((get_timer()-vsptest_loop_start)/1000000,0,4)+" "+string_format(cpos-_s.mark_a,0,4)+" "+string_format(vsp_test_audio()-_s.mark_a,0,4)+" "+string(_s.loops));
    }
    if (_t==150 || _t==170) {
        var _elapsed=(get_timer()-vsptest_loop_start)/1000000;
        var _span=_s.mark_b-_s.mark_a;
        var _total=(_s.loops-vsptest_loop_count)*_span+cpos-_s.mark_a;
        show_debug_message("VSP QA loop clock span="+string(_span)+" elapsed="+string(_elapsed)+" chart="+string(_total)+" wraps="+string(_s.loops-vsptest_loop_count)+" audio="+string(vsp_test_audio())+" pos="+string(cpos));
        if (_t==150) return;
        vsp_test_assert(_s.loops-vsptest_loop_count>=2 && abs(_elapsed-_total)<0.18,"repeated loops and chart pace "+string(_s.loops));
        vsp_test_assert(global.gamescore==0 && global.currentscore==0 && global.minusscore==0 && global.maxcombo==0,"no scores");
        unlock_achievement("game_holdfailed");
        save_highscores();
        unlock_profile_title("0volume");
        vsp_clear_loop();
        vsp_seek(vsp_length-0.1);
    }
    if (_t>300) { vsp_test_assert(false,"timeout exiting"); }
}
function vsp_test_countin(_t) {
    if (_t==1) {
        vsp_test_assert(prepaused && cpos<0,"negative count-in");
        global.vsptest_mark=get_timer();
    }
    if (_t==30) vsp_test_assert(!can_end && prepaused,"count-in advances");
    if (_t==240) {
        var _actual=global.op_use_gamemaker_audio ? audio_sound_get_track_position(playback) : precise_audio_get_time();
        show_debug_message("VSP QA intro t="+string((get_timer()-global.vsptest_mark)/1000000)+" audio="+string(_actual)+" chart="+string(cpos)+" notes="+string(global.notecount));
        vsp_test_assert(!prepaused && can_end && _actual>0.25 && abs(cpos-_actual)<0.16,"count-in starts audio");
        vsp_seek(vsp_length*0.55);
    }
    if (_t==254) {
        vsp_set_loop(vsp_length*0.59,vsp_length*0.59+0.9);
        vsp_apply_rate(175);
    }
    if (_t==273) screen_save("practice-dense.png");
    if (_t==315) {
        vsp_test_assert(global.vsp_session.loops>=1 && global.currentscore==0 && global.maxcombo==0,"loop and no score");
        vsp_manual_seek(vsp_length-0.10);
        vsp_test_assert(global.vsp_session.mark_b<0,"seek out of loop clears section");
    }
    if (_t>400) vsp_test_assert(false,"count-in test timeout");
}
function vsp_test_pause(_t) {
    var _s=global.vsp_session;
    if (_t==3) global.vsptest_input=6;
    if (_t==7) {
        vsp_test_assert(global.paused && instance_exists(o_2024pause),"pause during countdown");
        global.vsptest_mouse=[90,176,mb_left];
    }
    if (_t==8) global.vsptest_mouse=[90,176,0];
    if (_t==10) global.vsptest_mark=cpos;
    if (_t==11) global.vsptest_mouse=[128,163,mb_left];
    if (_t==30) {
        vsp_test_assert(global.paused && abs(cpos-global.vsptest_mark)<0.001 && cpos>30,"seek while paused");
        vsp_test_assert(_s.rate==105,"rate while paused");
        screen_save("practice-pause.png");
        global.vsptest_input=4;
    }
    if (_t==65) {
        vsp_test_assert(!global.paused && cpos>global.vsptest_mark,"resume");
        global.vsptest_mouse=[240,165,mb_left];
    }
    if (_t==82) global.vsptest_mouse=[240,165,mb_left];
    if (_t==84) {
        vsp_test_assert(_s.mark_b>_s.mark_a,"A and B buttons");
        global.vsptest_input=7;
    }
    if (_t==85) vsp_test_assert(abs(cpos-_s.mark_a)<0.05,"quick retry to A");
    if (_t==87) global.vsptest_input=6;
    if (_t==90) global.vsptest_input=12;
    if (_t==91) global.vsptest_input=4;
    if (_t==98) {
        vsp_test_assert(!global.paused && song_speed==1.05 && _s.mark_b>_s.mark_a && cpos>30,"retry keeps loop and speed");
        global.vsptest_input=6;
    }
    if (_t==103) global.vsptest_input=11;
    if (_t==105) global.vsptest_input=4;
    if (_t>250) vsp_test_assert(false,"pause quit timeout");
}
function vsp_test_stress(_t) {
    var _s=global.vsp_session;
    if (_t==2) {
        vsp_apply_rate(1);
        vsp_seek(20);
        vsp_test_assert(_s.rate==25 && song_speed==0.25,"minimum rate");
        global.vsptest_mark=get_timer();
    }
    if (_t==64 || _t==128) {
        var _elapsed=(get_timer()-global.vsptest_mark)/1000000;
        var _actual=global.op_use_gamemaker_audio ? audio_sound_get_track_position(playback) : precise_audio_get_time();
        var _expected=20+_elapsed*song_speed;
        show_debug_message("VSP QA speed="+string(song_speed)+" elapsed="+string(_elapsed)+" audio="+string(_actual)+" chart="+string(cpos));
        vsp_test_assert(abs(_actual-_expected)<0.25 && abs(_actual-cpos)<0.15,"rate applied to audio and chart");
        if (_t==64) {
            vsp_apply_rate(250);
            vsp_seek(20);
            vsp_test_assert(_s.rate==200 && song_speed==2,"maximum rate");
            global.vsptest_mark=get_timer();
        }
    }
    if (_t==130) {
        vsp_apply_rate(100);
        var _found=false;
        for(var _i=0;_i<4;_i++) {
            var _list=vsp_holds[_i];
            for(var _j=0;_j<array_length(_list);_j++) {
                var _n=lanes[_i].notes[_list[_j]];
                if (_n.holdEnd-_n.ms>550) {
                    global.op_autoplay=true;
                    vsp_seek((_n.ms+300+global.op_timing_offset)/1000);
                    global.op_autoplay=false;
                    var _live=obj_pressed_holds.lanes[_i];
                    vsp_test_assert(array_length(_live)>0 && _live[0].j==_list[_j] && _live[0].held,"rebuild in-flight hold");
                    _found=true;
                    break;
                }
            }
            if (_found) break;
        }
        vsp_test_assert(_found,"hold test available");
    }
    if (_t==132) vsp_test_assert(global.vsptest_writes==0,"no released-hold achievement");
    if (_t>=135 && _t<195) {
        var _frac=((_t*37) mod 97)/100;
        vsp_seek(_frac*vsp_length);
        var _exact=currentms-global.op_timing_offset*song_speed;
        var _ok=true;
        for (var _l=0; _l<7; _l++) {
            var _lane=lanes[_l];
            if (_lane.nextNote>0 && _lane.notes[_lane.nextNote-1].ms>=_exact) _ok=false;
            if (_lane.nextNote<_lane.noteCount && _lane.notes[_lane.nextNote].ms<_exact) _ok=false;
        }
        if (!_ok) vsp_test_assert(false,"lower bound");
        if (_t==194) vsp_test_assert(_ok,"60 seeks x 7 lanes");
    }
    if (_t==200) {
        vsp_set_loop(vsp_length-0.35,vsp_length);
        vsp_apply_rate(200);
        if (global.op_use_gamemaker_audio) global.vsptest_voice=playback;
    }
    if (_t==300) {
        vsp_test_assert(_s.loops>=6,"loop through audio end "+string(_s.loops));
        if (global.op_use_gamemaker_audio) vsp_test_assert(vsp_native_loop && playback==global.vsptest_voice,"native loop kept original voice");
        global.vsptest_mouse=[80,176,mb_right];
    }
    if (_t==301) {
        vsp_test_assert(_s.mark_a<0 && _s.mark_b<0,"right click clear");
        vsp_seek(vsp_length-0.08);
    }
    if (_t>380) vsp_test_assert(false,"end loop exit timed out");
}

