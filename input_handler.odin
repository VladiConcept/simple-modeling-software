package sms

import sapp "libs/sokol/app"

Input_Handler :: struct {
	curr_keys, prev_keys: [349]bool,
	curr_mouse, prev_mouse: [3]bool,
}

input_handler_tick :: proc(ih: ^Input_Handler) {
	for val, i in ih.curr_keys  do ih.prev_keys[i]  = val
	for val, i in ih.curr_mouse do ih.prev_mouse[i] = val
}

input_handler_event :: proc(ih: ^Input_Handler, event: ^sapp.Event) {
	#partial switch event.type {
	case .KEY_DOWN:   ih.curr_keys[event.key_code]      = true
	case .KEY_UP:     ih.curr_keys[event.key_code]      = false
	case .MOUSE_DOWN: ih.curr_mouse[event.mouse_button] = true
	case .MOUSE_UP:   ih.curr_mouse[event.mouse_button] = false
	}
}

is_key_down :: proc(ih: ^Input_Handler, keycode: sapp.Keycode) -> bool {
	return ih.curr_keys[keycode]
}

is_key_pressed :: proc(ih: ^Input_Handler, keycode: sapp.Keycode) -> bool {
	return ih.curr_keys[keycode] && !ih.prev_keys[keycode]
}

is_mouse_down :: proc(ih: ^Input_Handler, button: sapp.Mousebutton) -> bool {
	return ih.curr_mouse[button]
}

is_mouse_pressed :: proc(ih: ^Input_Handler, button: sapp.Mousebutton) -> bool {
	return ih.curr_mouse[button] && !ih.prev_mouse[button]
}
