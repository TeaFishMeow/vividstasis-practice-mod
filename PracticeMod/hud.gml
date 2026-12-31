// The GUI and the pointer use the same logical 320 x 180 rectangle.
// The bottom 21 pixels are outside the judgement line (y=144).
function vsp_bar_time(_x) {
    return clamp((_x-6)/308,0,1)*vsp_length;
}

function vsp_begin_drag(_x,_shift) {
    var _menu=global.paused && instance_exists(o_2024pause);
    vsp_drag={start:clamp(_x,6,314),last:-1,loop:_shift,menu:_menu,moved:false};
    if (_menu) {
        // Keep Resume/Retry/Exit from acting on a key during a gesture.
        o_2024pause.active=false;
        if (!_shift) o_2024pause.visible=false;
    }
    if (!_shift) {
        vsp_freeze();
        vsp_reset_feedback();
    }
}

function vsp_update_drag(_x) {
    var _drag=vsp_drag;
    if (_drag.last==_x) return;
    _drag.last=_x;
    if (abs(_drag.start-_x)>=2) _drag.moved=true;
    if (!_drag.loop) vsp_position_chart(vsp_destination(vsp_bar_time(_x)));
}

function vsp_release(_x,_interrupted) {
    var _drag=vsp_drag;
    vsp_drag=undefined;
    if (_drag.menu) {
        o_2024pause.active=true;
        o_2024pause.visible=true;
    }
    if (_drag.loop) {
        if (_interrupted) return;
        if (abs(_drag.start-_x)>=2) vsp_set_loop(vsp_bar_time(_drag.start),vsp_bar_time(_x));
        else vsp_mark(vsp_bar_time(_drag.start));
        return;
    }
    // An Esc-menu click still seeks in pause. A drag explicitly starts play.
    // On focus loss, commit only the last preview and stay paused.
    var _play=!_interrupted && (!_drag.menu || _drag.moved || abs(_drag.start-_x)>=2);
    global.paused=!_play;
    vsp_manual_seek(vsp_bar_time(_x));
    if (_drag.menu && _play) {
        instance_destroy(o_2024pause);
        audio_resume_all();
    }
}

function vsp_clear_selection() {
    if (vsp_drag!=undefined && vsp_drag.loop) vsp_release(vsp_drag.last,true);
    vsp_clear_loop();
}

function vsp_click(_x,_y,_shift,_ctrl,_right) {
    var _s=global.vsp_session;
    if (_x<0 || _x>=320 || _y<159 || _y>=180) return;
    if (_right || _ctrl) {
        vsp_clear_selection();
        return;
    }
    if (_y>=171) {
        vsp_begin_drag(_x,_shift);
        return;
    }
    var _delta=_shift ? 25 : 5;
    if (_x>=62 && _x<79) vsp_apply_rate(_s.rate-_delta);
    if (_x>=79 && _x<117) vsp_apply_rate(100);
    if (_x>=117 && _x<134) vsp_apply_rate(_s.rate+_delta);
    if (_x>=222 && _x<267) vsp_mark(max(0,cpos));
    if (_x>=267) vsp_clear_selection();
}

function vsp_key_free(_key) {
    // A user's custom lane/pause/retry binding always takes priority.
    return _key!=global.l1in && _key!=global.l6in
        && _key!=global.l2in && _key!=global.l3in
        && _key!=global.l4in && _key!=global.l5in && _key!=global.menu_cancel
        && (!global.op_quick_restart || _key!=global.quick_restart_key);
}

function vsp_key(_key) {
    return keyboard_check_pressed(_key) && vsp_key_free(_key);
}

function vsp_key_held(_key) {
    return keyboard_check(_key) && vsp_key_free(_key);
}

function vsp_slow_seek(_direction) {
    if (!global.paused) vsp_freeze();
    var _frame=max(delta_time/1000000,1/60);
    var _distance=clamp(_frame*3,0.01,0.12);
    vsp_manual_seek(cpos+_distance*_direction);
    return true;
}

// True means a transport action already placed the clock for this frame.
function vsp_controls(_menu) {
    var _s=global.vsp_session;
    var _mx=device_mouse_x_to_gui(0)*320/display_get_gui_width();
    var _my=device_mouse_y_to_gui(0)*180/display_get_gui_height();
    vsp_pointer_x=_mx;
    vsp_pointer_y=_my;
    var _shift=keyboard_check(vk_shift);
    var _ctrl=keyboard_check(vk_control);
    var _increment=_shift ? 25 : 5;
    // The transport panel stays usable even with Space and both arrows
    // assigned to lanes. Never steal a preview release or a menu click.
    if (!_menu && vsp_drag==undefined && _mx>=2 && _mx<110 && _my>=45 && _my<69 && mouse_check_button_pressed(mb_left)) {
        if (_my<57) vsp_toggle_pause();
        else vsp_manual_seek(max(0,cpos)+(_mx<56 ? -5 : 5));
        return true;
    }
    if (_ctrl && vsp_key(67)) vsp_clear_selection();
    if (mouse_check_button_pressed(mb_right)) vsp_click(_mx,_my,_shift,_ctrl,true);
    else if (vsp_drag==undefined && mouse_check_button_pressed(mb_left)) vsp_click(_mx,_my,_shift,_ctrl,false);
    if (vsp_drag!=undefined) {
        var _x=clamp(_mx,6,314);
        if (!mouse_check_button(mb_left)) {
            vsp_release(_x,false);
            return true;
        }
        vsp_update_drag(_x);
        return false;
    }
    if (vsp_key(219) || vsp_key(189) || vsp_key(109)) vsp_apply_rate(_s.rate-_increment);
    if (vsp_key(221) || vsp_key(187) || vsp_key(107)) vsp_apply_rate(_s.rate+_increment);
    if (!_menu) {
        if (vsp_key(32)) {
            vsp_toggle_pause();
            return true;
        }
        if (_shift) {
            var _slow_direction=vsp_key_held(39)-vsp_key_held(37);
            if (_slow_direction!=0) return vsp_slow_seek(_slow_direction);
        }
        var _direction=vsp_key(39)-vsp_key(37);
        if (_direction!=0) {
            vsp_manual_seek(max(0,cpos)+5*_direction);
            return true;
        }
    }
    return false;
}

function vsp_time(_time) {
    var _secs=max(0,floor(_time));
    return string(_secs div 60)+":"+((_secs mod 60)<10 ? "0" : "")+string(_secs mod 60);
}

function vsp_stamp(_time) {
    var _t=max(0,round(_time*10));
    return vsp_time(_t/10)+"."+string(_t mod 10);
}

function vsp_rect(_x1,_y1,_x2,_y2,_colour) {
    draw_set_color(_colour);
    draw_rectangle(_x1,_y1,_x2,_y2,false);
}

function vsp_label(_left,_right,_y,_label,_colour) {
    draw_set_halign(fa_center);
    draw_set_color(_colour);
    var _w=string_width(_label);
    var _scale=min(1,(_right-_left)/max(1,_w));
    draw_text_transformed(floor((_left+_right)/2),_y,_label,_scale,1,0);
}

function vsp_button(_left,_right,_label,_on) {
    var _hot=vsp_pointer_y>=159 && vsp_pointer_y<171 && vsp_pointer_x>=_left && vsp_pointer_x<_right;
    var _col=_hot ? #FFFFFF : (_on ? #60EAD8 : #393349);
    vsp_rect(_left,160,_right-2,170,_col);
    vsp_label(_left+1,_right-2,160,_label,(_hot || _on) ? #160F25 : #FAF7FF);
}

function vsp_game_overlay() {
    if (!vsp_active()) return false;
    draw_set_default();
    draw_sprite(sp_gameplayoverlay2024,0,0,0);
    draw_text(38,4,get_keycode_name(global.menu_cancel));
    draw_set_halign(fa_center);
    return true;
}

function vsp_hud() {
    if (!vsp_active()) return false;
    var _s=global.vsp_session;
    var _old=matrix_get(matrix_world);
    matrix_set(matrix_world,matrix_build(0,0,0,0,0,0,display_get_gui_width()/320,display_get_gui_height()/180,1));
    draw_set_default();
    var _mx=vsp_pointer_x;
    var _my=vsp_pointer_y;
    var _shift=keyboard_check(vk_shift);
    var _hover=_mx>=0 && _mx<320 && _my>=171 && _my<180;
    var _a=_s.mark_a;
    var _b=_s.mark_b;
    var _dragging=vsp_drag!=undefined;
    var _selecting=_dragging && vsp_drag.loop;
    var _preview=_dragging && !_selecting;
    var _menu=global.paused && instance_exists(o_2024pause);
    var _at_x=clamp(_mx,6,314);
    if (_selecting && abs(vsp_drag.start-_at_x)>=2) {
        _a=vsp_bar_time(min(_at_x,vsp_drag.start));
        _b=vsp_bar_time(max(_at_x,vsp_drag.start));
    }
    var _mint=#64F3D4;
    var _amber=#FFD568;
    var _white=#FCF7FF;
    var _dark=#130E20;
    var _track=global.songname;
    if (string_width(_track)>101) {
        var _len=string_length(_track);
        while (_len>1 && string_width(string_copy(_track,1,_len)+"...")>101) _len--;
        _track=string_copy(_track,1,_len)+"...";
    }
    draw_set_alpha(0.83);
    vsp_rect(2,18,109,41,_dark);
    draw_set_alpha(1);
    vsp_rect(2,18,3,41,#C889FC);
    vsp_label(5,108,19,_track,_white);
    vsp_label(5,108,30,global.df_load+"  "+string(global.songdifficulty),#DDAAFC);
    if (!_menu || _preview) {
        draw_set_alpha(0.83);
        vsp_rect(2,45,109,68,_dark);
        draw_set_alpha(1);
        vsp_rect(2,45,3,68,_preview || global.paused ? _amber : _mint);
        if (_preview) {
            vsp_label(5,108,46,"PREVIEW  "+vsp_stamp(cpos),_amber);
            vsp_label(5,108,57,_menu && !vsp_drag.moved ? "DRAG TO PLAY" : "RELEASE TO PLAY",_white);
        } else {
            var _point=_mx>=2 && _mx<110 && _my>=45 && _my<69;
            var _pause=vsp_key_free(32) ? "SPACE" : "CLICK";
            vsp_label(5,108,46,_pause+(global.paused ? "  RESUME" : "  PAUSE"),_point && _my<57 ? _mint : (global.paused ? _amber : _white));
            var _seek=_point && _my>=57;
            vsp_label(5,54,57,vsp_key_free(37) ? (_shift ? "Shift Left" : "Left -5s") : "< -5s",_seek && _mx<56 ? _mint : _white);
            vsp_label(57,108,57,vsp_key_free(39) ? (_shift ? "Shift Right" : "Right +5s") : "+5s >",_seek && _mx>=56 ? _mint : _white);
        }
    }
    draw_set_alpha(0.83);
    vsp_rect(210,2,317,50,_dark);
    draw_set_alpha(1);
    vsp_rect(210,2,211,50,_mint);
    vsp_label(214,315,3,"NO SCORE",_mint);
    if (_a>=0) {
        vsp_label(214,315,14,"A  "+vsp_stamp(_a),_mint);
        vsp_label(214,315,25,_b>=0 ? "B  "+vsp_stamp(_b) : "SHIFT+CLICK B",_amber);
    } else {
        vsp_label(214,315,14,"DRAG TO PREVIEW",_white);
        vsp_label(214,315,25,"SHIFT+DRAG LOOP",_white);
    }
    var _adapt="ADAPT "+vsp_adaptive_name();
    var _range=string_format(_s.min_rate/100,1,2)+"-"+string_format(_s.max_rate/100,1,2)+"x";
    var _scroll=_s.fixed_scroll ? "FIXED SCROLL" : "SCROLL x"+string_format(song_speed,1,2);
    vsp_label(214,315,31,_adapt+"  "+_range,_s.adaptive_mode>0 ? _amber : _white);
    vsp_label(214,315,40,_scroll,_s.fixed_scroll ? _mint : _white);
    if (_s.adaptive_mode>0) {
        vsp_rect(214,48,315,49,#524962);
        vsp_rect(214,48,214+round(101*clamp(_s.adaptive_charge/100,0,1)),49,_amber);
    }
    draw_set_alpha(0.96);
    vsp_rect(0,159,319,179,_dark);
    draw_set_alpha(1);
    var _status=_preview ? "PREVIEW" : (_selecting ? "SET A-B" : (global.paused ? "PAUSED" : "PRACTICE"));
    vsp_label(1,61,160,_status,_preview || global.paused ? _amber : _mint);
    vsp_button(62,79,"-",false);
    vsp_button(79,117,string_format(_s.rate/100,1,2)+"x",true);
    vsp_button(117,134,"+",false);
    vsp_label(135,220,160,vsp_time(cpos)+" / "+vsp_time(round(vsp_length)),_white);
    vsp_button(222,267,(_a>=0 && _b<0) ? "SET B" : "SET A",_a>=0 && _b<0);
    vsp_button(267,319,"CLEAR",_b>=0);
    var _p=round(6+308*clamp(cpos/vsp_length,0,1));
    vsp_rect(6,174,314,177,#524962);
    if (_b>=0) {
        vsp_rect(round(6+308*_a/vsp_length),173,round(6+308*_b/vsp_length),178,#A967DB);
    }
    if (_p>6) vsp_rect(6,175,_p,176,_mint);
    if (_a>=0) {
        var _xa=round(6+308*_a/vsp_length);
        vsp_rect(_xa-1,172,_xa+1,179,_mint);
    }
    if (_b>=0) {
        var _xb=round(6+308*_b/vsp_length);
        vsp_rect(_xb-1,172,_xb+1,179,_amber);
    }
    vsp_rect(_p,172,_p+1,179,_white);
    if (_hover || _dragging) {
        var _at=round(_at_x);
        vsp_rect(_at,172,_at,179,_amber);
        var _tip=clamp(_at,26,294);
        vsp_rect(_tip-25,147,_tip+25,158,_dark);
        vsp_label(_tip-24,_tip+24,148,vsp_stamp(vsp_bar_time(_at_x)),_amber);
    }
    draw_set_default();
    matrix_set(matrix_world,_old);
    return true;
}
