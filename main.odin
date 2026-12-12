package sms

import "core:fmt"
import "core:os"
import "core:c"

import rl "vendor:raylib"
import "vendor:raylib/rlgl"

MAX_VERTICES :: 100

vertex_positions:  [dynamic; MAX_VERTICES]rl.Vector3
vertex_colors:     [dynamic; MAX_VERTICES]rl.Vector4
vertex_tex_coords: [dynamic; MAX_VERTICES]rl.Vector2

texture_ids:       [MAX_VERTICES]c.uint

paused := false

main :: proc() {
	rl.SetTraceLogLevel(.ERROR)
	rl.SetConfigFlags({ .VSYNC_HINT })
	rl.InitWindow(1920 / 2, 1080 / 2, "Simple Modeling Software")
	defer rl.CloseWindow()

	rl.SetExitKey(.KEY_NULL)
	rl.DisableCursor()

	if len(os.args) < 2 {
		fmt.println("NOTE: Specify the file you want to use by typing:\nsms <file path>")
		return
	}

	path := os.args[1]
	parser_state: Parser_State
	if !parse_file(path, &parser_state) {
		delete(parser_state.textures)
		fmt.eprintfln("ERROR: Couldn't parse file at path '%v'.", path)
		return
	}
	defer {
		for _, &tex in parser_state.textures {
			rl.UnloadTexture(tex)
		}

		delete(parser_state.textures)
	}

	camera := Camera {
		rl_camera = {
			position = { 0.0, 0.0, 3.0 },
			up = { 0.0, 1.0, 0.0 },
			fovy = 90.0,
			projection = (parser_state.projection == .Perspective) ? .PERSPECTIVE : .ORTHOGRAPHIC,
		},
		yaw = -90.0,
	}

	for !rl.WindowShouldClose() {
		tick(&camera)
		render(&parser_state, &camera)
	}
}

tick :: proc(camera: ^Camera) {
	if rl.IsKeyPressed(.ESCAPE) || !rl.IsWindowFocused() {
		paused = true
		rl.EnableCursor()
	}

	if rl.IsMouseButtonDown(.LEFT) {
		paused = false
		rl.DisableCursor()
	}

	if !paused {
		SENSITIVITY :: 0.1

		mouse_movement := rl.GetMouseDelta()
		camera.yaw   += mouse_movement.x * SENSITIVITY
		camera.pitch -= mouse_movement.y * SENSITIVITY
		camera.pitch = clamp(camera.pitch, -89.0, 89.0)

		MOVE_SPEED :: 0.1

		movement: rl.Vector3
		if rl.IsKeyDown(.W) do movement += camera.look
		if rl.IsKeyDown(.A) do movement -= camera.right
		if rl.IsKeyDown(.S) do movement -= camera.look
		if rl.IsKeyDown(.D) do movement += camera.right
		movement = rl.Vector3Normalize(movement)

		camera.position += movement * MOVE_SPEED

		camera_update_vectors(camera)
	}
}

render :: proc(parser_state: ^Parser_State, camera: ^Camera) {
	curr_texture_id := c.uint(0)

	rl.BeginDrawing()
		rl.ClearBackground(rl.BLACK)

		rl.BeginMode3D(camera.rl_camera)
			rlgl.Begin(rlgl.TRIANGLES)
				for i in 0..<len(vertex_positions) {
					tex_coord := vertex_tex_coords[i]
					color     := vertex_colors[i]
					pos       := vertex_positions[i]

					if curr_texture_id != texture_ids[i] {
						curr_texture_id = texture_ids[i]
						rlgl.SetTexture(curr_texture_id)
					}

					rlgl.TexCoord2f(tex_coord.x, tex_coord.y)
					rlgl.Color4f(color.r, color.g, color.b, color.a)
					rlgl.Vertex3f(pos.x, pos.y, pos.z)
				}
			rlgl.End()
			rlgl.SetTexture(0)
		rl.EndMode3D()
	rl.EndDrawing()
}

char_to_upper :: proc(c: byte) -> byte {
	if c < 'a' || c > 'z' do return c
	return 'A' + c - 'a'
}
