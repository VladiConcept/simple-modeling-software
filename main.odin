package main

import "core:fmt"
import "core:strings"
import "core:strconv"

import rl "vendor:raylib"

camera: rl.Camera3D

render_vertex_prompt: bool
vertex_pos_input: [dynamic; 25]byte
curr_vertex_pos_axis := 0
curr_vertex_pos: rl.Vector3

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
			if !render_vertex_prompt {
				remove_range(&vertex_pos_input, 0, len(vertex_pos_input))
			}
		}

		if render_vertex_prompt {
			key_pressed := rl.GetKeyPressed()
			if key_pressed != .KEY_NULL {
				if rl.IsKeyDown(.ENTER) {
					str := byte_array_to_string(vertex_pos_input[:len(vertex_pos_input)])
					pos, ok := strconv.parse_f32(str)
					if ok {
						axis: rune
						switch curr_vertex_pos_axis {
						case 0:
							axis = 'x'
						case 1:
							axis = 'y'
						case 2:
							axis = 'z'
						}

						curr_vertex_pos[curr_vertex_pos_axis] = pos
						fmt.printfln("Set %v pos of vertex to %v", axis, pos)

						remove_range(&vertex_pos_input, 0, len(vertex_pos_input))

						curr_vertex_pos_axis += 1
						if curr_vertex_pos_axis > 2 {
							render_vertex_prompt = false
							curr_vertex_pos_axis = 0
							fmt.printfln("Add vertex at (%v, %v, %v)", curr_vertex_pos.x, curr_vertex_pos.y, curr_vertex_pos.z)
						}
					} else {
						fmt.println("Could not parse vertex pos.")
					}
				} else {
					key_name := string(rl.GetKeyName(key_pressed))
					if len(key_name) > 0 {
						c := key_name[0]
						if c == '.' || (c >= '0' && c <= '9') {
							append(&vertex_pos_input, c)
						}
					}
				}
			}

			sb := strings.builder_make()
			defer strings.builder_destroy(&sb)
			strings.write_string(&sb, "Vertex pos ")
			switch curr_vertex_pos_axis {
			case 0:
				strings.write_string(&sb, "x: ")
			case 1:
				strings.write_string(&sb, "y: ")
			case 2:
				strings.write_string(&sb, "z: ")
			}
			strings.write_bytes(&sb, vertex_pos_input[:])

			rl.DrawText(strings.to_cstring(&sb), 100, 100, 32, rl.WHITE)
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

byte_array_to_string :: proc(arr: []byte) -> string {
	sb := strings.builder_make()
	defer strings.builder_destroy(&sb)
	strings.write_bytes(&sb, arr)

	return strings.to_string(sb)
}
