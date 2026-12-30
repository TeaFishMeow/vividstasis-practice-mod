// Drive the real video tab, including its option_save path and wrap-around.
function vsp_test_options() {
    vsp_test_reset_inputs();
    global.vsptest_counter++;
    var _t=global.vsptest_counter;
    if (string_pos("keys",global.vsptest_case)==1) {
        vsp_test_keys_options(_t);
        return;
    }
    if (_t==1) {
        var _count=array_length(global.system_options);
        vsp_perf_install();
        vsp_test_assert(array_length(global.system_options)==_count,"registration is idempotent");
        global.vsptest_profile=vsp_test_hash("profile")+"/"+vsp_test_hash("highscore_table");
        global.vsptest_input=13;
    }
    if (_t==3) {
        vsp_test_assert(tab==0 && sel_option.name=="Optimization Mode" && opt_currents[sel_id]==0,"highlight optimization by wrapping up");
    }
    if (_t==42) screen_save("options-off.png");
    if (_t==44 || _t==58 || _t==74) global.vsptest_input=12;
    if (_t==47 || _t==61 || _t==77) {
        var _expected=(_t==47 ? 1 : (_t==61 ? 2 : 0));
        ini_open("system");
        var _saved=ini_read_real("config","optimization_mode",-1);
        ini_close();
        vsp_test_assert(_saved==_expected && opt_currents[sel_id]==_expected && global.op_optimization_mode==_expected,"native settings commit "+string(_expected));
        vsp_test_pages("menu-"+string(_expected));
        var _pages=texturegroup_get_textures("Default");
        if (_expected>0) vsp_test_assert(!texture_is_ready(_pages[43]) && texture_is_ready(_pages[4]),"cold page released, HUD retained");
    }
    if (_t==54) screen_save("options-balanced.png");
    if (_t==67) screen_save("options-maximum.png");
    if (_t==71) {
        var _textures=texturegroup_get_textures("Default");
        vsp_test_assert(texture_is_ready(_textures[43]),"evicted story art reloads on draw");
    }
    if (_t==79) global.vsptest_input=11;
    if (_t==81) {
        vsp_test_assert(option_read_value(sel_option)==2,"left wraps back to Maximum");
        vsp_test_assert(global.vsptest_profile==vsp_test_hash("profile")+"/"+vsp_test_hash("highscore_table"),"options leave score and profile unchanged");
        if (global.vsptest_case=="settings-normal") {
            show_debug_message("VSP QA END");
            game_end();
            return;
        }
        global.vsptest_mode=2;
        global.vsptest_counter=0;
        room_goto(scene_songselect_old);
    }
}
function vsp_test_options_draw() {
    if (global.vsptest_case=="settings-normal" && global.vsptest_counter==69) draw_sprite_stretched(bg_tk_ginza,0,1,1,8,8);
}

// In an isolated menu, let the actual shader owner create, present, and clean up.
function vsp_test_tv() {
    vsp_test_reset_inputs();
    global.vsptest_counter++;
    var _t=global.vsptest_counter;
    var _max=global.vsptest_mode==2;
    if (_t==3 || _t==15) vsptest_tv=instance_create_depth(0,0,-1900,obj_nhmenu_shader);
    if (_t==7 || _t==19) {
        vsp_test_assert(global.vsp_tv_bypass==_max,"TV setup policy");
        if (_max) {
            vsp_test_assert(!global.oldtvfilter_enabled && !variable_global_exists("bufferLastFrame"),"TV allocation skipped");
        } else {
            vsp_test_assert(surface_exists(global.bufferLastFrame) && surface_exists(global.bufferSurface[0]) && surface_exists(global.bufferSurface[1]),"TV buffers active");
        }
        screen_save("tv-"+string(global.vsptest_mode)+".png");
    }
    if (_t==10 || _t==22) instance_destroy(vsptest_tv);
    if (_t==13 || _t==25) {
        vsp_test_assert(global.vsp_filter_owner==noone && !global.vsp_tv_bypass,"TV owner released");
        if (global.vsptest_mode==1) vsp_test_assert(global.bufferLastFrame==-1 && global.bufferSurface[0]==-1 && global.bufferSurface[1]==-1,"TV buffers released");
        vsp_test_assert(display_get_gui_width()==320 && surface_get_width(application_surface)==320 && window_get_width()==960,"original resolution restored");
    }
    if (_t==30) {
        show_debug_message("VSP QA END");
        game_end();
    }
}

// Warm up separately, then collect a fixed number of intervals without
// per-frame logging, screenshots or any edits to the song's clock.
function vsp_test_bench(_t) {
    var _now=get_timer();
    if (_t==1) {
        vsptest_warmup=global.gamefps*5;
        vsptest_frames=global.gamefps*12;
        vsptest_samples=array_create(vsptest_frames,0);
        vsptest_work=array_create(vsptest_frames,0);
        vsptest_index=-1;
        vsp_test_assert(!vsp_active() && global.op_autoplay && global.notecount>1000,"normal auto dense chart");
        show_debug_message("VSP QA BENCH start mode="+string(global.vsptest_mode)+" fps="+string(global.gamefps)+" song="+string(global.song_id_last)+" chart="+string(global.notecount));
    }
    var _i=_t-vsptest_warmup;
    if (_i>=0 && _i<vsptest_frames) {
        vsptest_samples[_i]=_now-vsptest_last;
        vsptest_index=_i;
        vsptest_stamp=_now;
    }
    vsptest_last=_now;
    if (_i==vsptest_frames) {
        var _aud=global.op_use_gamemaker_audio ? audio_sound_get_track_position(playback) : precise_audio_get_time();
        var _err=abs(_aud-cpos);
        vsp_test_assert(abs(cpos-(_aud))<0.16 && global.currentcombo>0 && global.currentscore>0,"benchmark audio sync and autoplay");
        show_debug_message("VSP QA BENCH finish samples="+string(vsptest_frames)+" combo="+string(global.currentcombo)+" sync="+string_format(_err,0,5));
        vsp_test_pages("bench-end");
        var _out=file_text_open_write("frames-"+global.vsptest_case+".csv");
        file_text_write_string(_out,"interval_us,step_to_gui_us");
        file_text_writeln(_out);
        for (var _j=0;_j<vsptest_frames;_j++) {
            file_text_write_string(_out,string(vsptest_samples[_j])+","+string(vsptest_work[_j]));
            file_text_writeln(_out);
        }
        file_text_close(_out);
        show_debug_message("VSP QA END");
        game_end();
    }
}
function vsp_test_gui_stamp() {
    if (global.vsptest_stage==3 && vsptest_index>=0) vsptest_work[vsptest_index]=get_timer()-vsptest_stamp;
}
