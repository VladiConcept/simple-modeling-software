package sms

import "core:fmt"
import "core:os"
import "core:strings"

import rl "vendor:raylib"
import "vendor:raylib/rlgl"

MAX_VERTICES :: 100

camera: rl.Camera3D

vertex_positions: [dynamic; MAX_VERTICES]rl.Vector3
vertex_colors:    [dynamic; MAX_VERTICES]rl.Vector4

main :: proc() {
	rl.SetTraceLogLevel(.ERROR)
	rl.SetConfigFlags({ .VSYNC_HINT })
	rl.InitWindow(1920 / 2, 1080 / 2, "Simple Modeling Software")
	defer rl.CloseWindow()

	rlgl.DisableBackfaceCulling() // for testing

	if len(os.args) < 2 {
		fmt.println("NOTE: Please speicify the file you want to use by typing:\nsms <file path>")
		return
	}

	path := os.args[1]
	parser_state, parse_success := parse_file(path)
	if !parse_success {
		fmt.eprintfln("ERROR: Couldn't parse file at path '%v'.", path)
		return
	}

	camera = {
		position = { 0.0, 0.0, -3.0 },
		target = { 0.0, 0.0, -4.0 },
		up = { 0.0, 1.0, 0.0 },
		fovy = 90.0,
		projection = .PERSPECTIVE,
	}

	for !rl.WindowShouldClose() {
		render(&parser_state)
	}
}

render :: proc(parser_state: ^Parser_State) {
	rl.BeginDrawing()
		rl.ClearBackground(rl.BLACK)

		if parser_state.projection == .Perspective do rl.BeginMode3D(camera)

			rlgl.Begin(rlgl.TRIANGLES)
				for i in 0..<len(vertex_positions) {
					color := vertex_colors[i]
					pos   := vertex_positions[i]

					rlgl.Color4f(color.r, color.g, color.b, color.a)
					rlgl.Vertex3f(pos.x, pos.y, pos.z)
				}
			rlgl.End()

		if parser_state.projection == .Perspective do rl.EndMode3D()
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
