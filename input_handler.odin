package main

import sapp "libs/sokol/app"

Input_Handler :: struct {
	curr_keys, prev_keys: [349]bool,
}

input_handler_tick :: proc(input_handler: ^Input_Handler) {
	for i in 0..<349 {
		input_handler.prev_keys[i] = input_handler.curr_keys[i]
	}
}

input_handler_event :: proc(input_handler: ^Input_Handler, event: ^sapp.Event) {
	if event.type == .KEY_DOWN {
		input_handler.curr_keys[event.key_code] = true
	} else if event.type == .KEY_UP {
		input_handler.curr_keys[event.key_code] = false
	}
}

is_key_down :: proc(input_handler: ^Input_Handler, key_code: sapp.Keycode) -> bool {
	return input_handler.curr_keys[key_code]
}

is_key_pressed :: proc(input_handler: ^Input_Handler, key_code: sapp.Keycode) -> bool {
	return input_handler.curr_keys[key_code] && !input_handler.prev_keys[key_code]
}
