function vsp_test_audio() {
    return global.op_use_gamemaker_audio ? audio_sound_get_track_position(playback) : precise_audio_get_time();
}

// Independent reference check against the original lane data, including holds
// spanning the playhead. Do not use the mod's search tables for expected values.
function vsp_test_preview_at(_x) {
    var _dest=clamp((_x-6)*vsp_length/308,0,vsp_length-0.001);
    if (!global.paused || vsp_drag==undefined || vsp_drag.loop || abs(cpos-_dest)>0.00001
        || abs(currentms-_dest*1000)>0.01 || timediff!=0 || delta_s!=0) return false;
    var _ms=currentms-global.op_timing_offset*song_speed;
    for (var _i=0; _i<7; _i++) {
        var _lane=lanes[_i];
        var _next=_lane.nextNote;
        if (_next>0 && _lane.notes[_next-1].ms>=_ms) return false;
        if (_next<_lane.noteCount && _lane.notes[_next].ms<_ms) return false;
        if (_i>=4) continue;
        var _live=obj_pressed_holds.lanes[_i];
        var _k=0;
        for (var _j=0; _j<_next; _j++) {
            var _n=_lane.notes[_j];
            if (_n.type!=3 || _n.holdEnd<=_ms) continue;
            if (_k>=array_length(_live) || _live[_k].j!=_j) return false;
            var _tick=1;
            while (_tick<=_n.parts && _n.ms+_tick*_n.msPerBeat<=_ms) _tick++;
            if (_live[_k].piece!=_tick) return false;
            _k++;
        }
        if (_k!=array_length(_live)) return false;
    }
    return true;
}

function vsp_test_hold_point() {
    for (var _i=0; _i<4; _i++) {
        var _lane=lanes[_i];
        for (var _j=0; _j<_lane.noteCount; _j++) {
            var _n=_lane.notes[_j];
            if (_n.type==3 && _n.holdEnd-_n.ms>550) {
                return 6+308*((_n.ms+301+global.op_timing_offset*song_speed)/1000)/vsp_length;
            }
        }
    }
    return -1;
}

function vsp_test_controls(_t) {
    var _s=global.vsp_session;
    if (_t==1) {
        vsptest_start=cpos;
        global.vsptest_keycode=32;
    }
    if (_t==5) {
        vsp_test_assert(global.paused && prepaused && cpos==vsptest_start && !instance_exists(o_2024pause),"Space freezes negative count-in without menu");
        global.vsptest_keycode=32;
    }
    if (_t==9) {
        vsp_test_assert(!global.paused && prepaused && cpos>vsptest_start,"Space resumes count-in");
    }
    if (_t==10) {
        global.vsptest_keycode=37;
    }
    if (_t==11) {
        vsp_test_assert(!prepaused && cpos==0,"Left clamps to song start");
        global.vsptest_keycode=39;
    }
    if (_t==12) vsp_test_assert(cpos==5 && !global.paused,"Right seeks five seconds during play");
    if (_t==20) {
        vsptest_start=cpos;
        global.vsptest_keycode=37;
    }
    if (_t==21) {
        vsp_test_assert(cpos==vsptest_start-5 && !global.paused,"Left seeks five seconds during play");
        global.vsptest_keycode=32;
    }
    if (_t==24) {
        vsptest_frozen=vsp_test_audio();
        vsptest_start=cpos;
    }
    if (_t==34) {
        vsp_test_assert(global.paused && cpos==vsptest_start && abs(vsp_test_audio()-vsptest_frozen)<0.03,"Space freezes audio, chart and judgements");
        global.vsptest_keycode=39;
    }
    if (_t==35) {
        vsp_test_assert(global.paused && cpos==vsptest_start+5,"paused Right remains paused");
        global.vsptest_keycode=37;
    }
    if (_t==36) {
        vsp_test_assert(global.paused && cpos==vsptest_start,"paused Left remains paused");
        global.vsptest_keycode=221;
        global.vsptest_mod=vk_shift;
    }
    if (_t==39) {
        vsp_test_assert(song_speed==1.25 && global.paused && cpos==vsptest_start,"paused speed change");
        screen_save("practice-space.png");
        global.vsptest_keycode=32;
    }
    if (_t==53) {
        vsp_test_assert(!global.paused && cpos>vsptest_start+0.1 && abs(cpos-vsp_test_audio())<0.15,"Space resumes audio and chart at selected rate");
        vsptest_hold_x=vsp_test_hold_point();
        vsp_test_assert(vsptest_hold_x>6,"hold target exists");
        vsptest_frozen=vsp_test_audio();
        if (global.op_use_gamemaker_audio) vsptest_voice=playback;
        global.vsptest_mouse=[155.25,176,mb_left];
    }
    if (_t>=54 && _t<=68) global.vsptest_mouse=[155.25,176,-1];
    if (_t==54) {
        vsp_test_assert(vsp_test_preview_at(155.25),"press previews immediately at fractional pointer");
        vsptest_stats=global.std_dev;
    }
    if (_t==60) {
        vsp_test_assert(vsp_test_preview_at(155.25) && abs(vsp_test_audio()-vsptest_frozen)<0.09,"still pointer freezes chart and mixer");
        screen_save("practice-preview.png");
        global.vsptest_keycode=vk_space;
    }
    if (_t==62) {
        vsp_test_assert(global.paused && vsp_test_preview_at(155.25),"Space cannot start audio mid-drag");
        global.vsptest_mod=vk_shift;
        global.vsptest_mouse=[237.5,110,-1];
    }
    if (_t==63) {
        vsp_test_assert(vsp_test_preview_at(237.5) && _s.mark_a<0,"plain drag keeps preview after Shift or leaving bar");
        global.vsptest_mouse=[vsptest_hold_x,175,-1];
    }
    if (_t==64 || _t==65) global.vsptest_mouse=[vsptest_hold_x,175,-1];
    if (_t==65) {
        vsp_test_assert(vsp_test_preview_at(vsptest_hold_x),"backwards preview includes straddling hold");
        screen_save("practice-preview-hold.png");
        global.vsptest_mouse=[-20,140,-1];
    }
    if (_t==66) {
        vsp_test_assert(vsp_test_preview_at(6),"preview clamps at left edge");
        global.vsptest_mouse=[350,181,-1];
    }
    if (_t==67) vsp_test_assert(vsp_test_preview_at(314) && !done,"held right edge does not leave song");
    if (_t>=69 && _t<=130) {
        if (_t>69 && !vsp_test_preview_at(vsptest_last_x)) vsp_test_assert(false,"scrub cursor frame "+string(_t));
        vsptest_last_x=6+((_t*103.25) mod 308);
        global.vsptest_mouse=[vsptest_last_x,174,-1];
    }
    if (_t==131) {
        vsp_test_assert(vsp_test_preview_at(vsptest_last_x) && global.std_dev==vsptest_stats && obj_judgement_display.alph==0,"62 scrub frames, all seven lanes, holds and no judgement resets");
        vsp_test_assert(abs(vsp_test_audio()-vsptest_frozen)<0.1 && _s.mark_a<0 && !vsp_native_loop,"no live audio seeks or accidental loop");
        if (global.op_use_gamemaker_audio) vsp_test_assert(playback==vsptest_voice && audio_is_paused(playback),"same paused GM voice throughout scrub");
        global.vsptest_mouse=[128.75,112,0];
    }
    if (_t==132) {
        vsptest_start=vsp_bar_time(128.75);
        vsp_test_assert(!global.paused && cpos==vsptest_start && vsp_drag==undefined,"mouse up uses final pointer outside bar and starts immediately");
    }
    if (_t==147) {
        show_debug_message("VSP QA release chart="+string(cpos)+" audio="+string(vsp_test_audio()));
        vsp_test_assert(cpos>vsptest_start+0.12 && abs(vsp_test_audio()-cpos)<0.15,"audio follows release at 1.25x");
        global.vsptest_keycode=vk_space;
    }
    if (_t==149) {
        vsp_test_assert(global.paused,"Space pauses after scrub");
        global.vsptest_mouse=[108,175,mb_left];
    }
    if (_t==150) global.vsptest_mouse=[100,175,-1];
    if (_t==151) global.vsptest_mouse=[100,175,0];
    if (_t==152) {
        vsp_test_assert(!global.paused && cpos==vsp_bar_time(100),"drag from Space pause starts on release");
        global.vsptest_mod=vk_shift;
        global.vsptest_mouse=[80,175,mb_left];
    }
    if (_t==153 || _t==154) global.vsptest_mouse=[130,175,-1];
    if (_t==154) {
        vsp_test_assert(!global.paused && vsp_drag.loop && _s.mark_b<0,"Shift latched at press, no loop until release");
        screen_save("practice-range.png");
    }
    if (_t==155) global.vsptest_mouse=[130,175,0];
    if (_t==156) {
        vsp_test_assert(_s.mark_a==vsp_bar_time(80) && _s.mark_b==vsp_bar_time(130) && cpos==_s.mark_a,"forward Shift-drag loop");
        global.vsptest_keycode=vk_right;
    }
    if (_t==157) {
        vsp_test_assert(_s.mark_b>=0 && cpos==_s.mark_a+5,"arrow seek inside retains loop");
        global.vsptest_mouse=[240,175,mb_left];
    }
    if (_t==158) {
        vsp_test_assert(_s.mark_b>=0 && vsp_test_preview_at(240),"preview outside leaves loop intact");
        global.vsptest_mouse=[82,175,0];
    }
    if (_t==159) {
        vsp_test_assert(_s.mark_b>=0 && !global.paused && cpos==vsp_bar_time(82),"release inside keeps previous loop");
        global.vsptest_keycode=vk_left;
    }
    if (_t==160) {
        vsp_test_assert(_s.mark_b<0 && !vsp_native_loop,"arrow outside clears loop");
        global.vsptest_mouse=[197,175,mb_left];
        global.vsptest_mod=vk_shift;
    }
    if (_t==161) global.vsptest_mouse=[122,175,-1];
    if (_t==162) global.vsptest_mouse=[122,175,0];
    if (_t==163) {
        vsp_test_assert(_s.mark_a==vsp_bar_time(122) && _s.mark_b==vsp_bar_time(197),"reverse selection sorts endpoints");
        global.vsptest_mouse=[154,175,mb_left];
    }
    if (_t==164) global.vsptest_mouse=[66,175,-1];
    if (_t==165) global.vsptest_mouse=[66,175,0];
    if (_t==166) {
        vsp_test_assert(_s.mark_b<0 && !global.paused && cpos==vsp_bar_time(66),"release outside clears loop");
        global.vsptest_keycode=vk_space;
    }
    if (_t==167) global.vsptest_input=6;
    if (_t==170) {
        vsp_test_assert(global.paused && instance_number(o_2024pause)==1,"Esc from Space pause opens one menu");
        vsptest_start=cpos;
        global.vsptest_keycode=vk_right;
        global.vsptest_input=12;
    }
    if (_t==171) {
        vsp_test_assert(cpos==vsptest_start && o_2024pause.cursor_pos==1,"native menu owns arrow keys");
        global.vsptest_keycode=vk_left;
        global.vsptest_input=11;
    }
    if (_t==173) global.vsptest_mouse=[156,174,mb_left];
    if (_t==174) global.vsptest_mouse=[165,174,-1];
    if (_t==175) {
        vsp_test_assert(!o_2024pause.visible && !o_2024pause.active && vsp_test_preview_at(165),"menu stays out of the way of note preview");
        global.vsptest_mouse=[165,174,0];
    }
    if (_t==176) vsp_test_assert(!instance_exists(o_2024pause) && !global.paused && cpos==vsp_bar_time(165),"drag resumes from native pause");
    if (_t==190) {
        vsp_test_assert(cpos>vsp_bar_time(165)+0.12 && abs(vsp_test_audio()-cpos)<0.15,"native pause drag resumes audio");
        global.vsptest_mouse=[151,175,mb_left];
    }
    if (_t==191) global.vsptest_mouse=[190,175,-1];
    if (_t==192) {
        global.op_pause_unfocus=true;
        global.vsptest_focused=false;
    }
    if (_t==193) {
        global.op_pause_unfocus=false;
        vsp_test_assert(global.paused && vsp_drag==undefined && instance_number(o_2024pause)==1 && cpos==vsp_bar_time(190),"focus loss pauses at last preview");
        global.vsptest_input=4;
    }
    if (_t==222) {
        vsp_test_assert(!global.paused && cpos>vsp_bar_time(190) && abs(vsp_test_audio()-cpos)<0.15,"resume after interrupted preview");
        global.vsptest_mouse=[104,176,mb_left];
        global.vsptest_mod=vk_shift;
    }
    if (_t==223) {
        global.vsptest_mouse=[130,176,-1];
        global.vsptest_keycode=67;
        global.vsptest_mod=vk_control;
    }
    if (_t==224) {
        vsp_test_assert(vsp_drag==undefined && _s.mark_b<0 && !global.paused,"Ctrl+C cancels selection");
        vsptest_old_binding=global.l2in;
        global.l2in=vk_space;
        global.vsptest_keycode=vk_space;
    }
    if (_t==225) {
        global.l2in=vsptest_old_binding;
        vsp_test_assert(!global.paused,"custom lane binding has priority");
        vsp_test_assert(global.vsptest_writes==0 && global.currentscore==0 && global.gamescore==0 && global.maxcombo==0,"no writes or score during transport");
        vsp_seek(vsp_length-2);
        global.vsptest_keycode=vk_right;
    }
    if (_t==226) vsp_test_assert(cpos<=vsp_length && cpos>=vsp_length-0.002,"Right clamps at song end");
    if (_t>320) vsp_test_assert(false,"transport test exit timeout");
}

function vsp_test_newfeatures(_t) {
    var _s=global.vsp_session;
    if (_t==1) {
        vsp_test_assert(vsp_active(),"new feature practice session");
        if (string_pos("adaptive",global.vsptest_case)>0) {
            vsp_test_assert(_s.adaptive_mode==2,"training adaptive mode selected");
        }
        if (global.vsptest_case=="speed-range") {
            vsp_test_assert(_s.min_rate==10 && _s.max_rate==500,"extreme speed range selected");
        }
        if (string_pos("fixed-scroll",global.vsptest_case)>0) {
            vsp_test_assert(_s.fixed_scroll==1,"fixed scroll selected");
            vsp_test_scroll_base=mod_scrollspeed;
        }
    }
    if (_t==2) {
        if (string_pos("adaptive",global.vsptest_case)>0) {
            _s.adaptive_charge=99;
            _s.adaptive_last_change=-1000000000;
            vsp_judge(0,false,false,false);
            vsp_test_assert(_s.rate==105 && _s.adaptive_charge==50,"critical fills adaptive charge and accelerates");
            _s.adaptive_charge=1;
            _s.adaptive_last_change=-1000000000;
            vsp_judge(4,false,false,false);
            vsp_test_assert(_s.rate==100 && _s.adaptive_charge==50,"miss drains adaptive charge and slows down");
        }
        if (global.vsptest_case=="speed-range") {
            vsp_apply_rate(1);
            vsp_test_assert(_s.rate==10,"wide minimum rate");
            vsp_apply_rate(600);
            vsp_test_assert(_s.rate==500,"wide maximum rate");
        }
        if (string_pos("fixed-scroll",global.vsptest_case)>0) {
            vsp_apply_rate(200);
            vsp_test_assert(abs(mod_scrollspeed*song_speed-vsp_test_scroll_base)<0.01,"fixed scroll holds visual speed at 2x");
            vsp_apply_rate(50);
            vsp_test_assert(abs(mod_scrollspeed*song_speed-vsp_test_scroll_base)<0.01,"fixed scroll holds visual speed at 0.5x");
        }
        var _before=cpos;
        global.paused=true;
        global.vsptest_mod=vk_shift;
        global.vsptest_chord=vk_right;
        vsp_controls(false);
        global.vsptest_chord=-1;
        global.vsptest_mod=-1;
        vsp_test_assert(cpos>_before && global.paused,"Shift plus held arrow slow-seeks while paused");
        vsp_test_assert(lanes[0].nextNote>=0 && lanes[1].nextNote>=0 && lanes[2].nextNote>=0 && lanes[3].nextNote>=0,"slow seek reindexes lanes");
        vsp_test_assert(global.vsptest_writes==0 && global.currentscore==0 && global.gamescore==0,"new features stay unscored");
        show_debug_message("VSP QA END");
        game_end();
    }
    if (_t>80) vsp_test_assert(false,"new feature timeout");
}
