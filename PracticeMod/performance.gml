// Boot defaults also cover special rooms reached before the options screen.
global.op_optimization_mode = 0;
global.vsp_play_fx = 0;
global.vsp_filter_owner = noone;
global.vsp_tv_bypass = false;

function vsp_perf_install() {
    var _count=array_length(global.system_options);
    if (_count>0 && global.system_options[_count-1].name=="Optimization Mode") return;
    var _option={
        name:"Optimization Mode",
        type:0,
        values:["Off","Balanced","Maximum"],
        default_value:0,
        max_value:2,
        key:["system","config","optimization_mode"],
        varname:"op_optimization_mode",
        get_description:function() {
            if (global.op_optimization_mode==1) return "Less glow and fewer particles. Loads story art on demand.";
            if (global.op_optimization_mode==2) return "Minimal effects. Loads more art on demand to save memory.";
            return "Original effects and preloading. Choose a preset to save memory.";
        },
        read_value:function() {
            ini_open("system");
            var _n=ini_read_real("config","optimization_mode",0);
            ini_close();
            global.op_optimization_mode=clamp(round(_n),0,2);
            return global.op_optimization_mode;
        },
        on_change:function(_n) {
            global.op_optimization_mode=clamp(round(_n),0,2);
            vsp_trim_pages();
        }
    };
    option_read_value(_option);
    array_push(global.system_options,_option);
    array_push(global.options_categories[0].options,_count);
}

// Page numbers are one-based within Default, verified against this build's
// texture table. Keep all jackets, UI, notes, small shader maps and fonts.
// Separate scene loaders, the fallback texture and every audio task stay intact.
function vsp_keep_page(_page,_mode) {
    if (_page<=25 || _page>=64) return true;
    if (_page==27 || _page==29 || _page==31 || _page==37) return true;
    // Test the largest story background page independently in Maximum.
    if (_page==48 || _page==49) return _mode==1;
    if (_page==50 || (_page>=53 && _page<=59)) return true;
    // Balanced also warms rare stage effects and large transitions.
    if (_mode==1) {
        return _page==26 || _page==28 || _page==30 || (_page>=33 && _page<=36)
            || _page==41 || _page==42 || _page==45 || _page==52 || _page==60 || _page==61;
    }
    return false;
}

function vsp_prefetch_pages(_group) {
    var _pages=texturegroup_get_textures(_group);
    var _mode=global.op_optimization_mode;
    if (!_mode || _group!="Default" || array_length(_pages)!=78) return _pages;
    var _warm=[];
    for (var _i=0;_i<78;_i++) {
        if (vsp_keep_page(_i+1,_mode)) array_push(_warm,_pages[_i]);
    }
    return _warm;
}

// Only unload whole, unused pages at a menu boundary. GameMaker can still
// load these on the first draw. Never evict during gameplay or a story scene.
function vsp_trim_pages() {
    var _mode=global.op_optimization_mode;
    if (!_mode || (room!=scene_options && room!=scene_songselect_old)) return;
    var _pages=texturegroup_get_textures("Default");
    if (array_length(_pages)!=78) return;
    for (var _i=25;_i<63;_i++) {
        if (!vsp_keep_page(_i+1,_mode) && texture_is_ready(_pages[_i])) texture_flush(_pages[_i]);
    }
}

function vsp_perf_gameplay_begin() {
    global.vsp_play_fx=global.op_optimization_mode;
    if (global.vsp_play_fx==2 && room==scene_gameplay) {
        // Disable the three optional post-process layers once. The controller
        // skips their per-frame parameter updates only in this ordinary room.
        if (layer_exists("FX_film")) layer_set_visible(layer_get_id("FX_film"),false);
        if (layer_exists("FX_chroma")) layer_set_visible(layer_get_id("FX_chroma"),false);
        if (layer_exists("FX_contrast")) layer_set_visible(layer_get_id("FX_contrast"),false);
    }
}

function vsp_perf_gameplay_end() {
    global.vsp_play_fx=0;
    global.vsp_tv_bypass=false;
}

function vsp_skip_fx_updates() {
    return global.vsp_play_fx==2 && room==scene_gameplay;
}

function vsp_glow_guard() {
    return global.vsp_play_fx>0;
}

// Read-only overrides for particle emitters. Do not mutate the player's
// preferences, even during play. Zero means disabled, not highest density.
function vsp_density() {
    var _density=global.op_bgparticles;
    if (_density==0 || global.vsp_play_fx==2) return 0;
    if (global.vsp_play_fx==1) return max(2,_density);
    return _density;
}
function vsp_square_guard() {
    return global.vsp_play_fx>0;
}
function vsp_diamond_guard() {
    return global.vsp_play_fx==2 || (global.vsp_play_fx==1 && global.op_bgparticles==0);
}
function vsp_minimal_particles() {
    return global.vsp_play_fx==2;
}
function vsp_menu_particles() {
    if (global.op_optimization_mode==0) return false;
    if (global.op_optimization_mode==2 || global.op_bgparticles==0) return true;
    if (!variable_instance_exists(id,"vsp_thin")) vsp_thin=false;
    vsp_thin=!vsp_thin;
    return vsp_thin;
}

// OLDTV normally replaces automatic presentation and allocates three full
// window surfaces. Bypass setup AND drawing together; never suppress presentation.
function vsp_oldtv_setup_guard() {
    global.vsp_tv_bypass=global.op_optimization_mode==2;
    global.vsp_filter_owner=id;
    if (!global.vsp_tv_bypass) return false;
    global.oldtvfilter_enabled=false;
    application_surface_draw_enable(true);
    return true;
}
function vsp_oldtv_draw_guard() {
    return global.vsp_tv_bypass;
}
function vsp_oldtv_cleanup() {
    if (global.vsp_filter_owner!=id) return;
    global.vsp_filter_owner=noone;
    if (!global.vsp_tv_bypass && global.op_optimization_mode>0) {
        if (surface_exists(global.bufferLastFrame)) surface_free(global.bufferLastFrame);
        global.bufferLastFrame=-1;
        for (var _i=0;_i<2;_i++) {
            if (surface_exists(global.bufferSurface[_i])) surface_free(global.bufferSurface[_i]);
            global.bufferSurface[_i]=-1;
        }
    }
    global.vsp_tv_bypass=false;
}
