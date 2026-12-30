// Four playable lanes are l2in..l5in. The stock loader, judgement code,
// hold checks and wide notes all share these bindings.
function vsp_keys_current() {
    return [global.l2in,global.l3in,global.l4in,global.l5in];
}

function vsp_keys_label(_k) {
    if (_k>=96 && _k<=105) return "Num "+string(_k-96);
    switch (_k) {
        case 106: return "Num *";
        case 107: return "Num +";
        case 109: return "Num -";
        case 110: return "Num .";
        case 111: return "Num /";
        case 192: return "Grave";
    }
    return get_keycode_name(_k);
}

function vsp_keys_summary() {
    var _keys=vsp_keys_current();
    var _text="";
    for (var _i=0;_i<4;_i++) {
        var _k=_keys[_i];
        var _label=vsp_keys_label(_k);
        if (_k>=96 && _k<=111) _label=string_replace(_label,"Num ","N");
        if (_i>0) _text+=" ";
        _text+=string_copy(_label,1,5);
    }
    if (string_length(_text)>20) _text=string_replace_all(_text,"Space","Spc");
    return _text;
}

function vsp_keys_use_arrows(_p) {
    for (var _i=0;_i<4;_i++) {
        if (_p.draft[_i]>=vk_left && _p.draft[_i]<=vk_down) return true;
    }
    return false;
}

function vsp_keys_install() {
    // Add a shortcut at the top of Gameplay. Retain the original advanced
    // screen, menu shortcuts, controller inputs and the stock option indices.
    var _group=global.options_categories[2];
    if (global.system_options[_group.options[0]].name=="Lane Keys") return;
    var _index=array_length(global.system_options);
    array_push(global.system_options,{
        name:"Lane Keys",
        type:3,
        read_value:function() { return 0; },
        to_string:function(_unused) { return vsp_keys_summary(); },
        get_description:function() {
            return "Press "+get_keycode_name(global.menu_confirm)+" to change or test the four lane keys.";
        },
        do_function:function() {
            with (o_options2025) vsp_keys_open();
        }
    });
    array_insert(_group.options,0,_index);
}

function vsp_keys_init() {
    vsp_panel=undefined;
}

function vsp_keys_open() {
    vsp_panel={draft:vsp_keys_current(),focus:4,capture:-1,all_four:false,
        snapshot:undefined,message:"",hot:-1};
    play_se(sfx_songsel_selectOLD);
}

function vsp_keys_reserved(_k) {
    if (_k==global.menu_cancel || _k==global.menu_confirm) return "Menu key in use. Choose another key.";
    if (global.op_quick_restart && _k==global.quick_restart_key) return "Quick Restart uses this key. Pick another.";
    if ((_k>=65 && _k<=90) || (_k>=48 && _k<=57) || _k==32 || (_k>=37 && _k<=40)
        || (_k>=96 && _k<=111 && _k!=108) || (_k>=186 && _k<=192) || (_k>=219 && _k<=222)) return "";
    return "Use a letter, number, arrow, Space or symbol.";
}

function vsp_keys_arm(_p,_at,_all) {
    _p.snapshot=[_p.draft[0],_p.draft[1],_p.draft[2],_p.draft[3]];
    _p.capture=_at;
    _p.all_four=_all;
    _p.message="";
}

// Look only at fresh key-down edges. Ignore Shift (including its two
// physical variants) and reject chords so one action never fills two lanes.
function vsp_keys_read() {
    if (!keyboard_check_pressed(vk_anykey) || keyboard_check(vk_alt) || keyboard_check(vk_control)) return -1;
    var _found=-1;
    for (var _k=8;_k<=222;_k++) {
        if (_k==vk_shift || _k==160 || _k==161 || !keyboard_check_pressed(_k)) continue;
        if (_found!=-1) return -2;
        _found=_k;
    }
    return _found;
}

function vsp_keys_abort(_p) {
    _p.draft=_p.snapshot;
    _p.snapshot=undefined;
    _p.capture=-1;
    _p.message="Capture cancelled. No keys changed.";
}

function vsp_keys_capture(_p,_k) {
    var _at=_p.capture;
    _p.message=vsp_keys_reserved(_k);
    if (_p.message!="") return;
    // A single edit swaps keys. During a four-key pass never steal a key
    // already entered to the left. Esc reverts the entire unfinished pass.
    var _swapped=false;
    for (var _i=0;_i<4;_i++) {
        if (_i==_at || _p.draft[_i]!=_k) continue;
        if (_p.all_four && _i<_at) {
            _p.message="Lane "+string(_i+1)+" already uses "+vsp_keys_label(_k)+". Try again.";
            return;
        }
        _p.draft[_i]=_p.draft[_at];
        _swapped=true;
        break;
    }
    _p.draft[_at]=_k;
    if (_p.all_four && _at<3) {
        _p.capture++;
        return;
    }
    _p.capture=-1;
    _p.snapshot=undefined;
    _p.message=(_swapped && !_p.all_four) ? "Keys swapped. Apply to save." : "Try the keys, then Apply to save.";
    _p.focus=7;
}

function vsp_keys_apply(_p) {
    var _old=vsp_keys_current();
    var _next=_p.draft;
    var _changed=false;
    for (var _i=0;_i<4;_i++) {
        if (_old[_i]!=_next[_i]) _changed=true;
    }
    if (_changed) {
        for (var _i=0;_i<4;_i++) {
            // A pre-existing advanced binding (e.g. Left Shift) belongs
            // to the player. Editing a different lane must preserve it.
            _p.message=_old[_i]==_next[_i] ? "" : vsp_keys_reserved(_next[_i]);
            if (_p.message!="") {
                _p.focus=_i;
                return;
            }
            for (var _j=0;_j<_i;_j++) {
                if (_next[_j]==_next[_i] && (_old[_j]!=_next[_j] || _old[_i]!=_next[_i])) {
                    _p.message="Choose a different key for each lane.";
                    _p.focus=_i;
                    return;
                }
            }
        }
        ini_open("system");
        for (var _i=0;_i<4;_i++) {
            if (_old[_i]!=_next[_i]) ini_write_real("bindings","lane"+string(_i+1),_next[_i]);
        }
        ini_close();
        // Confirm persistence before changing the live layout.
        ini_open("system");
        var _ok=true;
        for (var _i=0;_i<4;_i++) {
            if (ini_read_real("bindings","lane"+string(_i+1),_old[_i])!=_next[_i]) _ok=false;
        }
        ini_close();
        if (!_ok) {
            _p.message="Save failed. Check file permissions.";
            return;
        }
        global.l2in=_next[0];
        global.l3in=_next[1];
        global.l4in=_next[2];
        global.l5in=_next[3];
    }
    vsp_panel=undefined;
    play_se(sfx_songsel_selectOLD);
}

function vsp_keys_action(_p,_which) {
    _p.focus=_which;
    if (_which<4) {
        vsp_keys_arm(_p,_which,false);
    } else if (_which==4) {
        vsp_keys_arm(_p,0,true);
    } else if (_which==5) {
        _p.draft=[83,68,74,75];
        _p.message="Default SDJK selected. Apply to save.";
        _p.focus=7;
    } else if (_which==6) {
        vsp_panel=undefined;
    } else vsp_keys_apply(_p);
}

function vsp_keys_hit(_x,_y) {
    var _col=floor((_x-32)/65);
    if (_col<0 || _col>3 || _x>=32+_col*65+61) return -1;
    if (_y>=43 && _y<90) return _col;
    if (_y>=116 && _y<137) return _col+4;
    return -1;
}

function vsp_keys_step() {
    if (vsp_panel==undefined) {
        if (tab!=2 || cursor_pos!=0 || !mouse_check_button_pressed(mb_left)) return false;
        var _x=device_mouse_x_to_gui(0)*320/display_get_gui_width();
        var _y=device_mouse_y_to_gui(0)*180/display_get_gui_height();
        if (_x<61 || _x>=257 || _y<78 || _y>=101 || !window_has_focus()) return false;
        vsp_keys_open();
        return true;
    }
    // Consume the entire event while editing, including the frame we close.
    // W/E, arrow keys and menu actions must not leak to the underlying tabs.
    var _p=vsp_panel;
    if (!window_has_focus()) {
        if (_p.capture>=0) vsp_keys_abort(_p);
        return true;
    }
    var _mx=device_mouse_x_to_gui(0)*320/display_get_gui_width();
    var _my=device_mouse_y_to_gui(0)*180/display_get_gui_height();
    _p.hot=vsp_keys_hit(_mx,_my);
    var _escape=keyboard_check_pressed(vk_escape) || input_check_pressed(5) || mouse_check_button_pressed(mb_right);
    if (_p.capture>=0) {
        if (_escape || (_p.hot==6 && mouse_check_button_pressed(mb_left))) {
            vsp_keys_abort(_p);
        } else {
            var _code=vsp_keys_read();
            if (_code==-2) _p.message="Press one key at a time.";
            if (_code>=0) vsp_keys_capture(_p,_code);
        }
        return true;
    }
    if (_escape) {
        vsp_panel=undefined;
        return true;
    }
    if (_p.hot>=0 && mouse_check_button_pressed(mb_left)) {
        vsp_keys_action(_p,_p.hot);
        return true;
    }
    // Auditioning arrow keys must not move Apply to Cancel. Keep gamepad
    // navigation intact, and allow Shift + arrows for a keyboard-only user.
    var _arrow=keyboard_check_pressed(vk_left) || keyboard_check_pressed(vk_right)
        || keyboard_check_pressed(vk_up) || keyboard_check_pressed(vk_down);
    if (!_arrow || keyboard_check(vk_shift) || !vsp_keys_use_arrows(_p)) {
        var _dx=input_check_pressed(12)-input_check_pressed(11);
        if (_dx!=0) _p.focus=(_p.focus div 4)*4+((_p.focus+4+_dx) mod 4);
        if (input_check_pressed(13) || input_check_pressed(14)) _p.focus=(_p.focus+4) mod 8;
    }
    if (input_check_pressed(4) || keyboard_check_pressed(vk_enter)) vsp_keys_action(_p,_p.focus);
    return true;
}

function vsp_keys_draw() {
    if (vsp_panel==undefined) return;
    var _p=vsp_panel;
    var _old=matrix_get(matrix_world);
    matrix_set(matrix_world,matrix_build(0,0,0,0,0,0,display_get_gui_width()/320,display_get_gui_height()/180,1));
    draw_set_default();
    var _ink=#130E20;
    var _white=#FCF7FF;
    var _mint=#64F3D4;
    var _gold=#FFD568;
    var _muted=#BFB6D9;
    var _recording=_p.capture>=0;
    draw_set_alpha(0.74);
    vsp_rect(0,0,319,179,#080411);
    draw_set_alpha(1);
    vsp_rect(24,18,295,164,#080411);
    vsp_rect(23,16,296,161,#8975AE);
    vsp_rect(24,17,295,160,_ink);
    vsp_rect(24,17,295,35,#32264C);
    vsp_rect(24,17,26,35,_mint);
    draw_set_halign(fa_left);
    draw_set_color(_white);
    draw_text(33,22,"LANE KEYS");
    draw_set_halign(fa_right);
    draw_set_color(_recording ? _gold : _mint);
    draw_text(286,22,_recording ? "PRESS KEY  "+string(_p.capture+1)+" / 4" : "KEYBOARD");
    var _buttons=["Set all","Reset","Cancel","Apply"];
    if (_recording) _buttons[2]="Stop";
    for (var _i=0;_i<4;_i++) {
        var _x=32+65*_i;
        var _on=_p.capture==_i;
        var _focus=!_recording && _p.focus==_i;
        var _held=window_has_focus() && keyboard_check(_p.draft[_i]);
        var _accent=_i<2 ? #CDA6FF : _mint;
        var _rim=_on ? _gold : (_focus ? _mint : (!_recording && _p.hot==_i ? _white : #665783));
        vsp_rect(_x,43,_x+60,89,_rim);
        vsp_rect(_x+1,44,_x+59,87,_on ? _gold : (_held ? _accent : #29213F));
        var _light=_on || _held;
        vsp_label(_x+2,_x+58,47,"Lane "+string(_i+1),_light ? _ink : _accent);
        var _name=_on ? "?" : vsp_keys_label(_p.draft[_i]);
        var _zoom=string_length(_name)<=2 ? 2 : 1;
        draw_set_color(_light ? _ink : _white);
        draw_text_transformed(_x+30,_zoom==2 ? 61 : 66,_name,min(_zoom,56/max(1,string_width(_name))),_zoom,0);
        if (_held && !_on) vsp_rect(_x+19,83,_x+41,84,_ink);
        _focus=!_recording && _p.focus==_i+4;
        var _disabled=_recording && _i!=2;
        var _hot=!_disabled && _p.hot==_i+4;
        var _fill=_focus ? _mint : (_hot ? _white : (_disabled ? #231C33 : #3B3053));
        vsp_rect(_x,116,_x+60,136,_fill);
        vsp_label(_x+2,_x+58,121,_buttons[_i],_disabled ? #847799 : ((_focus || _hot) ? _ink : (_i==3 ? _mint : _white)));
    }
    var _hint=_p.message;
    if (_hint=="") _hint=_recording ? "Press a key for Lane "+string(_p.capture+1) : "Try your keys or select a lane.";
    vsp_label(31,289,97,_hint,_recording ? _gold : _white);
    var _nav=vsp_keys_use_arrows(_p) ? "Shift+Arrows move  Enter select  Esc back" : "Arrows move   Enter select   Esc cancel";
    vsp_label(31,289,144,_recording ? "Esc to undo this recording" : _nav,_muted);
    draw_set_default();
    matrix_set(matrix_world,_old);
}
