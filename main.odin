package main

import "core:fmt"
import "core:strings"

import rl "vendor:raylib"

camera: rl.Camera3D

render_vertex_prompt: bool
vertex_pos_input: [dynamic; 25]byte

main :: proc() {
	rl.SetConfigFlags({ .VSYNC_HINT })
	rl.InitWindow(1920 / 2, 1080 / 2, "Simple Modeling Software")
	defer rl.CloseWindow()

	camera = {
		position = {},
		target = { 0.0, 0.0, -1.0 },
		up = { 0.0, 1.0, 0.0 },
		fovy = 90.0,
		projection = .PERSPECTIVE,
	}

	for !rl.WindowShouldClose() {
		if rl.IsKeyPressed(.TAB) {
			render_vertex_prompt = !render_vertex_prompt
		}

		if render_vertex_prompt {
			key_pressed := rl.GetKeyPressed()
			if key_pressed != .KEY_NULL {
				key_name := string(rl.GetKeyName(key_pressed))
				if len(key_name) > 0 {
					c := rl.IsKeyDown(.LEFT_SHIFT) ? char_to_upper(key_name[0]) : key_name[0]

					append(&vertex_pos_input, c)
				}
			}

			sb := strings.builder_make()
			defer strings.builder_destroy(&sb)
			strings.write_bytes(&sb, vertex_pos_input[:])

			rl.DrawText(strings.to_cstring(&sb), 100, 100, 12, rl.WHITE)
		}

		render()
	}
}

render :: proc() {
	rl.BeginDrawing()
		rl.ClearBackground(rl.BLACK)

		rl.BeginMode3D(camera)
			rl.DrawCubeV({ 0.0, 0.0, -3.0 }, { 1.0, 1.0, 1.0 }, rl.RED)
		rl.EndMode3D()
	rl.EndDrawing()
}

char_to_upper :: proc(c: byte) -> byte {
	if c < 'a' || c > 'z' do return c
	return 'A' + c - 'a'
}
