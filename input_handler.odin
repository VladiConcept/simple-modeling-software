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

is_key_down :: proc(ih: ^Input_Handler, keycode: sapp.Keycode) -> bool {
	return ih.curr_keys[keycode]
}

is_key_pressed :: proc(ih: ^Input_Handler, keycode: sapp.Keycode) -> bool {
	return ih.curr_keys[keycode] && !ih.prev_keys[keycode]
}
