// Called with the stock gameplay controller as self. The chart reader, mirror,
// lane layout, input timing and note renderer all remain the game's own.
function vsp_prepare() {
    if (vsp_active()) mods=undefined;
}

function vsp_skip_special() {
    if (!vsp_active()) return false;
    instance_destroy();
    return true;
}

function vsp_ready() {
    if (!vsp_active()) return;
    window_set_cursor(cr_default);
    global.minusscore=0;
    global.notevalue=0;
    global.currentscore=0;
    global.gamescore=0;
    can_pause=true;
    mod_uialpha=1;
    song_speed=global.vsp_session.rate/100;
    vsp_drag=undefined;
    vsp_pointer_x=0;
    vsp_pointer_y=0;
    vsp_track_label=undefined;
    vsp_clock_grace=0;
    vsp_precise_rate=-1;
    vsp_native_loop=false;
    global.vsp_session.scroll_base=mod_scrollspeed;
    global.vsp_session.adaptive_charge=50;
    global.vsp_session.adaptive_target=50;
    global.vsp_session.adaptive_last_change=get_timer();
    global.vsp_session.adaptive_streak=0;
    // Same source as the stock end-of-song check and the freeplay song details.
    // The custom extension can report its short initial buffer as "length" at Create.
    vsp_length=audio_sound_length(global.loadaudio);
    if (vsp_length<0.25) vsp_length=max(1,lastnotems/1000+1);
    vsp_finish=max(vsp_length,lastnotems/1000+0.25)+abs(global.op_timing_offset)*song_speed/1000;
    vsp_holds=[[],[],[],[]];
    vsp_hold_ends=[[],[],[],[]];
    for (var _i=0; _i<4; _i++) {
        var _l=lanes[_i];
        var _end=-infinity;
        for (var _j=0; _j<_l.noteCount; _j++) {
            if (_l.notes[_j].type==3) {
                array_push(vsp_holds[_i],_j);
                // Prefix maxima also cover overlapping holds with unordered ends.
                _end=max(_end,_l.notes[_j].holdEnd);
                array_push(vsp_hold_ends[_i],_end);
            }
        }
    }
    vsp_apply_rate(global.vsp_session.rate);
    if (global.vsp_session.mark_b>=0) vsp_seek(global.vsp_session.mark_a);
}

function vsp_refresh_scroll() {
    if (!vsp_active()) return;
    var _s=global.vsp_session;
    if (!instance_exists(cc)) return;
    with (cc) {
        if (_s.fixed_scroll) mod_scrollspeed=_s.scroll_base/max(0.01,song_speed);
        else mod_scrollspeed=_s.scroll_base;
    }
}

// The precise mixer keeps the last speed until explicitly changed. Its
// resume after the stock pause menu is handled by the next active step.
function vsp_mixer_rate(_speed) {
    if (vsp_precise_rate==_speed) return;
    precise_audio_set_speed(_speed);
    vsp_precise_rate=_speed;
}

// Space and scrubbing freeze the stock judgement objects without opening the
// Esc menu. Only the song voice belongs to this transport.
function vsp_freeze() {
    global.paused=true;
    if (global.op_use_gamemaker_audio) {
        if (audio_is_playing(playback) && !audio_is_paused(playback)) audio_pause_sound(playback);
    } else vsp_mixer_rate(0);
}

function vsp_toggle_pause() {
    if (!global.paused) {
        vsp_freeze();
        return;
    }
    global.paused=false;
    if (prepaused) return;
    if (global.op_use_gamemaker_audio) {
        if (audio_is_playing(playback)) audio_resume_sound(playback);
    } else vsp_mixer_rate(song_speed);
}

function vsp_apply_rate(_rate) {
    var _s=global.vsp_session;
    _s.rate=clamp(round(_rate),_s.min_rate,_s.max_rate);
    song_speed=_s.rate/100;
    vsp_refresh_scroll();
    if (global.op_use_gamemaker_audio) {
        if (audio_is_playing(playback)) audio_sound_pitch(playback,song_speed);
    } else {
        vsp_mixer_rate((global.paused || prepaused) ? 0 : song_speed);
    }
}

function vsp_adaptive_name() {
    if (!vsp_active()) return "OFF";
    switch (global.vsp_session.adaptive_mode) {
        case 1: return "GENTLE";
        case 2: return "TRAINING";
        case 3: return "AGGRESSIVE";
    }
    return "OFF";
}

function vsp_adaptive_judgement(_judge,_early,_hold) {
    if (!vsp_active()) return;
    var _s=global.vsp_session;
    if (_s.adaptive_mode<=0) return;
    var _gain=0;
    if (_judge<=1) {
        _s.adaptive_streak++;
        if (_s.adaptive_mode==1) _gain=2;
        else if (_s.adaptive_mode==2) _gain=3;
        else _gain=4;
    } else {
        _s.adaptive_streak=0;
        if (_judge==2) _gain=-1;
        else if (_judge==3) _gain=(_s.adaptive_mode==1) ? -5 : ((_s.adaptive_mode==2) ? -7 : -9);
        else _gain=(_s.adaptive_mode==1) ? -9 : ((_s.adaptive_mode==2) ? -12 : -15);
    }
    _s.adaptive_charge=clamp(_s.adaptive_charge+_gain,0,100);
    var _step=(_s.adaptive_mode==1) ? 2.5 : ((_s.adaptive_mode==2) ? 5 : 10);
    var _cooldown=(_s.adaptive_mode==1) ? 0.75 : ((_s.adaptive_mode==2) ? 0.5 : 0.35);
    var _now=get_timer();
    if (_now-_s.adaptive_last_change<_cooldown*1000000) return;
    if (_s.adaptive_charge>=100) {
        vsp_apply_rate(_s.rate+_step);
        _s.adaptive_charge=50;
        _s.adaptive_last_change=_now;
    } else if (_s.adaptive_charge<=0) {
        vsp_apply_rate(_s.rate-_step);
        _s.adaptive_charge=50;
        _s.adaptive_last_change=_now;
    }
}

// Set loop points on this voice only, never on the shared sound asset. The
// GameMaker mixer can then repeat without waiting for the next game frame.
function vsp_configure_loop() {
    vsp_native_loop=false;
    if (!global.op_use_gamemaker_audio || !audio_is_playing(playback)) return;
    var _s=global.vsp_session;
    audio_sound_loop(playback,false);
    audio_sound_loop_start(playback,0);
    audio_sound_loop_end(playback,0);
    if (_s.mark_b>_s.mark_a && _s.mark_a>=0) {
        if (_s.mark_b<vsp_length) audio_sound_loop_end(playback,_s.mark_b);
        audio_sound_loop_start(playback,_s.mark_a);
        audio_sound_loop(playback,true);
        vsp_native_loop=true;
    }
}

// The normal and held-note renderers both draw while paused. Update their
// cursors without touching the mixer, allocating feedback objects or firing hits.
function vsp_index_lanes(_ms) {
    for (var _i=0; _i<7; _i++) {
        var _l=lanes[_i];
        var _lo=0;
        var _hi=_l.noteCount;
        var _mid;
        while (_lo<_hi) {
            _mid=(_lo+_hi) div 2;
            if (_l.notes[_mid].ms<_ms) _lo=_mid+1;
            else _hi=_mid;
        }
        _l.nextNote=_lo;
        if (_i<4) {
            var _refs=vsp_holds[_i];
            var _ends=vsp_hold_ends[_i];
            var _h=0;
            _hi=array_length(_refs);
            while (_h<_hi) {
                _mid=(_h+_hi) div 2;
                if (_ends[_mid]<=_ms) _h=_mid+1;
                else _hi=_mid;
            }
            var _live=obj_pressed_holds.lanes[_i];
            var _count=0;
            for (; _h<array_length(_refs); _h++) {
                var _idx=_refs[_h];
                if (_idx>=_lo) break;
                var _n=_l.notes[_idx];
                if (_n.holdEnd>_ms) {
                    var _piece=clamp(floor((_ms-_n.ms)/_n.msPerBeat)+1,1,_n.parts+1);
                    if (_count>=array_length(_live)) array_push(_live,{});
                    var _hold=_live[_count++];
                    _hold.j=_idx;
                    _hold.held=global.op_autoplay || input_lane_check(_l.input);
                    _hold.piece=_piece;
                }
            }
            if (array_length(_live)!=_count) array_resize(_live,_count);
            obj_pressed_holds.lanes[_i]=_live;
        }
    }
}

function vsp_reset_feedback() {
    obj_note_rendering.last_held=[-infinity,-infinity,-infinity,-infinity,-infinity,-infinity,-infinity];
    global.currentcombo=0;
    global.maxcombo=0;
    global.std_dev=new RunningStandardDeviation();
    global.experiencing_lane=0;
    obj_judgement_display.alph=0;
    o_judgement_ingame.image_index=0;
    o_earlylate_display.image_alpha=0;
    instance_destroy(o_hitdisplay_note);
    instance_destroy(obj_noteIndicatorNew);
    instance_destroy(obj_noteIndicatorWideNew);
}

function vsp_reindex(_ms) {
    vsp_index_lanes(_ms);
    vsp_reset_feedback();
}

function vsp_sync_time(_seconds,_jump) {
    cpos=_seconds;
    currentms=cpos*1000;
    timediff=_jump ? 0 : max(0,cpos-ppos);
    ppos=cpos;
    currentbeataccurate=array_length(bpmlist)==0 ? cpos/bps : BeatFromBPMListAndTime(bpmlist,cpos,chartoffset);
}

function vsp_destination(_seconds) {
    return clamp(_seconds,0,max(0,vsp_length-0.001));
}

function vsp_position_chart(_dest) {
    vsp_sync_time(_dest,true);
    vsp_index_lanes(currentms-global.op_timing_offset*song_speed);
    NoteModsFetchMods(self);
    vsp_refresh_scroll();
}

function vsp_seek(_seconds) {
    var _dest=vsp_destination(_seconds);
    if (global.op_use_gamemaker_audio) {
        if (!audio_is_playing(playback)) {
            playback=audio_play_sound(global.loadaudio,1,false,global.op_music_volume,_dest,song_speed);
        } else {
            audio_sound_set_track_position(playback,_dest);
        }
        if (audio_is_playing(playback)) {
            audio_sound_pitch(playback,song_speed);
            vsp_configure_loop();
            if (global.paused) audio_pause_sound(playback);
            else if (audio_is_paused(playback)) audio_resume_sound(playback);
        }
    } else {
        precise_audio_set_time(_dest);
        vsp_mixer_rate(global.paused ? 0 : song_speed);
    }
    prepaused=false;
    can_end=true;
    audio_prev=_dest;
    lagback_time=infinity;
    vsp_clock_grace=0.15;
    vsp_position_chart(_dest);
    vsp_reset_feedback();
}

function vsp_clear_loop() {
    global.vsp_session.mark_a=-1;
    global.vsp_session.mark_b=-1;
    if (vsp_native_loop) vsp_configure_loop();
}

function vsp_set_loop(_a,_b) {
    var _s=global.vsp_session;
    var _lo=clamp(min(_a,_b),0,max(0,vsp_length-0.25));
    var _hi=clamp(max(_a,_b),_lo+0.25,vsp_length);
    _s.mark_a=_lo;
    _s.mark_b=_hi;
    vsp_seek(_lo);
}

function vsp_mark(_target) {
    var _s=global.vsp_session;
    if (_s.mark_a<0 || _s.mark_b>=0) {
        if (_s.mark_b>=0) vsp_clear_loop();
        _s.mark_a=clamp(_target,0,vsp_length);
        _s.mark_b=-1;
    } else {
        vsp_set_loop(_s.mark_a,_target);
    }
}

function vsp_manual_seek(_target) {
    var _s=global.vsp_session;
    if (_s.mark_b>=0 && (_target<_s.mark_a || _target>=_s.mark_b)) vsp_clear_loop();
    vsp_seek(_target);
}

function vsp_advance() {
    var _next=cpos+delta_s*song_speed;
    if (prepaused) {
        if (_next<0) {
            vsp_sync_time(_next,false);
            return;
        }
        prepaused=false;
        can_end=true;
        if (global.op_use_gamemaker_audio) {
            audio_resume_sound(playback);
            audio_sound_pitch(playback,song_speed);
        } else {
            precise_audio_set_time(0);
            vsp_mixer_rate(song_speed);
        }
        _next=0;
    } else {
        var _now=-1;
        if (global.op_use_gamemaker_audio) {
            if (audio_is_playing(playback)) _now=audio_sound_get_track_position(playback);
            if (vsp_native_loop && _now>=0) {
                var _loop=global.vsp_session;
                if (_now>=_loop.mark_a-0.01 && _now<_loop.mark_b && _now<audio_prev-0.05) {
                    _loop.loops++;
                    audio_prev=_now;
                    vsp_sync_time(max(_now,_loop.mark_a),true);
                    vsp_reindex(_loop.mark_a*1000-global.op_timing_offset*song_speed);
                    return;
                }
                // A mixer buffer can span two frames; wait for its actual wrap.
                if (_now>=_loop.mark_a-0.01 && _now<_loop.mark_b) {
                    _next=min(_next,_loop.mark_b-0.00001);
                }
            }
        } else {
            if (vsp_precise_rate!=song_speed) vsp_mixer_rate(song_speed);
            _now=precise_audio_get_time();
        }
        // On seek the precise mixer may first report the old buffer, then
        // the exact destination for several frames. Keep the preview aligned
        // until it starts moving. Fall back to delta if the voice has ended.
        if (_now>audio_prev && (vsp_clock_grace<=0 || abs(_now-_next)<0.12)) {
            audio_prev=_now;
            _next=max(cpos,_now);
            vsp_clock_grace=0;
        } else if (!global.op_use_gamemaker_audio && vsp_clock_grace>0 && cpos<vsp_length-0.002) {
            _next=cpos;
        }
        vsp_clock_grace=max(0,vsp_clock_grace-delta_s);
    }
    vsp_sync_time(_next,false);
}

function vsp_step() {
    if (!vsp_active()) return false;
    delta_ms=0;
    delta_s=0;
    timediff=0;
    if (done) return true;
    var _s=global.vsp_session;
    var _menu=global.paused && instance_exists(o_2024pause);
    if (_menu && !o_2024pause.active && vsp_drag==undefined) return true;
    if ((!_menu || vsp_drag!=undefined) && (input_check_pressed(6) || (global.op_pause_unfocus && !window_has_focus()))) {
        if (vsp_drag!=undefined) vsp_release(vsp_drag.last,true);
        if (!_menu) {
            vsp_freeze();
            if (!global.op_use_gamemaker_audio && !prepaused) precise_audio_set_time(cpos);
            audio_pause_all();
            instance_create_depth(0,0,-500,o_2024pause);
        }
        return true;
    }
    if (!global.paused && vsp_drag==undefined && global.op_quick_restart && input_check_pressed(7)) {
        vsp_seek(_s.mark_b>=0 ? _s.mark_a : 0);
        return true;
    }
    if (vsp_controls(_menu) || global.paused) return true;
    delta_s=delta_time/1000000;
    delta_ms=delta_s*1000;
    vsp_advance();
    if (_s.mark_b>=0 && cpos>=_s.mark_b) {
        _s.loops++;
        vsp_seek(_s.mark_a);
    } else if (can_end && cpos>=vsp_finish) {
        done=true;
        room_goto(scene_songselect_old);
        return true;
    }
    tween_ui_system_set_delta_time(delta_s);
    array_resize(ui_tweens,array_filter_ext(ui_tweens,tween_ui_system_filter_func));
    NoteModsFetchMods(self);
    vsp_refresh_scroll();
    for (var _i=0; _i<4; _i++) indic[_i].set(input_lane_check(_i));
    return true;
}

function vsp_cleanup() {
    if (!vsp_active()) return;
    if (global.op_use_gamemaker_audio) {
        if (audio_is_playing(playback)) audio_stop_sound(playback);
    } else precise_audio_set_speed(0);
}

function vsp_judge(_judge,_early,_hold,_sound) {
    if (!vsp_active()) {
        handle_judgement(_judge,_early,_hold,_sound);
        return;
    }
    vsp_adaptive_judgement(_judge,_early,_hold);
    if (_sound) call_hitsound();
    obj_judgement_display.hit(_judge);
    o_judgement_ingame.hit(_judge);
}

function vsp_text_judgement() {
    if (!vsp_active()) return false;
    if (global.op_text_judgements && alph>0) {
        draw_set_halign(fa_center);
        draw_set_alpha(clamp(alph,0,1));
        draw_set_font(global.default_font);
        draw_text_outlined(160,149,lastjudge,judgecolor,c_black);
        draw_set_alpha(1);
    }
    return true;
}
