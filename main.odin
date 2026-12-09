package main

import "core:fmt"
import "core:strings"
import "core:strconv"

import rl "vendor:raylib"
import "vendor:raylib/rlgl"

camera: rl.Camera3D

render_vertex_prompt: bool
vertex_pos_input: [dynamic; 25]byte
curr_pos_axis := 0
curr_vertex_pos: rl.Vector3

vertex_positions: [dynamic; 100]rl.Vector3

main :: proc() {
	rl.SetConfigFlags({ .VSYNC_HINT })
	rl.InitWindow(1920 / 2, 1080 / 2, "Simple Modeling Software")
	defer rl.CloseWindow()

	rlgl.DisableBackfaceCulling() // for testing

	camera = {
		position = { 0.0, 0.0, -3.0 },
		target = { 0.0, 0.0, -4.0 },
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
					str := byte_array_to_string(vertex_pos_input[:])
					fmt.println("str =", str)
					pos, ok := strconv.parse_f32(str)
					if ok {
						axis: rune
						switch curr_pos_axis {
						case 0: axis = 'x'
						case 1: axis = 'y'
						case 2: axis = 'z'
						}

						curr_vertex_pos[curr_pos_axis] = pos
						fmt.printfln("Set %v pos of vertex to %v", axis, pos)

						remove_range(&vertex_pos_input, 0, len(vertex_pos_input))

						curr_pos_axis += 1
						if curr_pos_axis > 2 {
							render_vertex_prompt = false
							curr_pos_axis = 0
							append(&vertex_positions, curr_vertex_pos)
							fmt.printfln("Add vertex at (%v, %v, %v)", curr_vertex_pos.x, curr_vertex_pos.y, curr_vertex_pos.z)
						}
					} else {
						fmt.println("Could not parse vertex pos.")
					}
				} else if rl.IsKeyPressed(.BACKSPACE) {
					pop_safe(&vertex_pos_input)
				} else {
					key_name := string(rl.GetKeyName(key_pressed))
					if len(key_name) > 0 {
						c := key_name[0]
						if strings.last_index_byte("0123456789-.", c) != -1 {
							append(&vertex_pos_input, c)
						}
					}
				}
			}
		}

		render()
	}
}

render :: proc() {
	rl.BeginDrawing()
		rl.ClearBackground(rl.BLACK)

		if render_vertex_prompt {
			sb := strings.builder_make()
			defer strings.builder_destroy(&sb)
			strings.write_string(&sb, "Vertex pos ")
			switch curr_pos_axis {
			case 0: strings.write_string(&sb, "x: ")
			case 1: strings.write_string(&sb, "y: ")
			case 2: strings.write_string(&sb, "z: ")
			}
			strings.write_bytes(&sb, vertex_pos_input[:])

			rl.DrawText(strings.to_cstring(&sb), 100, 100, 32, rl.WHITE)
		}

		rl.BeginMode3D(camera)
			rlgl.Begin(rlgl.TRIANGLES)
				rlgl.Color4f(1.0, 1.0, 1.0, 1.0)
				for &pos in vertex_positions {
					rlgl.Vertex3f(pos.x, pos.y, pos.z)
				}
			rlgl.End()
		rl.EndMode3D()
	rl.EndDrawing()
}

// rlgl.Vertex2f(400, 150)
// rlgl.Vertex2f(250, 400)
// rlgl.Vertex2f(550, 400)

char_to_upper :: proc(c: byte) -> byte {
	if c < 'a' || c > 'z' do return c
	return 'A' + c - 'a'
}

// there's a weird bug that incorrectly parses the byte array but it doesn't always occur for some reason
byte_array_to_string :: proc(arr: []byte) -> string {
	sb := strings.builder_make()
	defer strings.builder_destroy(&sb)
	strings.write_bytes(&sb, arr)

	return strings.to_string(sb)
}
