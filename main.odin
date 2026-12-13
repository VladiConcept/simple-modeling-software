package sms

import "core:fmt"
import la "core:math/linalg"
import "core:os"
import "core:c"
import "base:runtime"

import sapp "libs/sokol/app"
import slog "libs/sokol/log"
import sg "libs/sokol/gfx"
import sglue "libs/sokol/glue"

import cs "cmpiled_shaders"

MAX_VERTICES :: 100

vertex_positions:  [dynamic; MAX_VERTICES]la.Vector3f32
vertex_colors:     [dynamic; MAX_VERTICES]la.Vector4f32
vertex_tex_coords: [dynamic; MAX_VERTICES]la.Vector2f32

texture_ids:       [MAX_VERTICES]c.uint

paused := false
window_focused := false

@(private="file")
camera := Camera {
	position = { 0.0, 0.0, 3.0 },
	up = { 0.0, 1.0, 0.0 },
	yaw = -90.0,
}
@(private="file")
parser_state: Parser_State
@(private="file")
ih: Input_Handler

@(private="file")
state: struct {
	pipeline:    sg.Pipeline,
	bindings:    sg.Bindings,
	pass_action: sg.Pass_Action,
}

main :: proc() {
	sapp.run({
		init_cb = init,
		frame_cb = frame,
		event_cb = event,
		cleanup_cb = cleanup,
		window_title = "Simple Modeling Software",
		width = 1920 / 2,
		height = 1080 / 2,
		icon = { sokol_default = true },
		logger = { func = slog.func },
	})
}

@(private="file")
init :: proc "c" () {
	context = runtime.default_context()

	if len(os.args) < 2 {
		fmt.println("NOTE: Specify the file you want to use by typing:\nsms <file path>")
		return
	}

	sg.setup({
		environment = sglue.environment(),
		logger = { func = slog.func },
	})

	path := os.args[1]
	if !parse_file(path, &parser_state) {
		delete(parser_state.textures)
		fmt.eprintfln("ERROR: Couldn't parse file at path '%v'.", path)
		return
	}
	defer delete(parser_state.textures)

	state.pipeline = sg.make_pipeline({
		shader = cs.colored_texture_shader_desc(sg.query_backend()),
		layout = {
			attrs = {
				cs.ATTR_colored_texture_colored_texture_a_position = { format = .FLOAT3 },
	            cs.ATTR_colored_texture_colored_texture_a_color = { format = .FLOAT4 },
	            cs.ATTR_colored_texture_colored_texture_a_texcoord = { format = .FLOAT2 },
			},
		},
		cull_mode = .NONE,
		depth = {
			write_enabled = true,
			compare = .LESS_EQUAL,
		},
	})
}

@(private="file")
frame :: proc "c" () {
	context = runtime.default_context()

	tick(&camera)
	render(&parser_state, &camera)
}

@(private="file")
event :: proc "c" (event: ^sapp.Event) {
	context = runtime.default_context()

	#partial switch event.type {
	case .FOCUSED:   window_focused = true
	case .UNFOCUSED: window_focused = false
	case .MOUSE_MOVE:
		if !paused {
			SENSITIVITY :: 0.1

			mouse_movement := la.Vector2f32 { event.mouse_dx, event.mouse_dy }
			camera.yaw   += mouse_movement.x * SENSITIVITY
			camera.pitch -= mouse_movement.y * SENSITIVITY
			camera.pitch = clamp(camera.pitch, -89.0, 89.0)
		}
	}

	input_handler_event(&ih, event)
}

@(private="file")
cleanup :: proc "c" () {
	context = runtime.default_context()

	sg.shutdown()
}

tick :: proc(camera: ^Camera) {
	if is_key_pressed(&ih, .ESCAPE) || !window_focused {
		paused = true
		sapp.lock_mouse(false)
	}

	if is_mouse_pressed(&ih, .LEFT) {
		paused = false
		sapp.lock_mouse(true)
	}

	if !paused {
		MOVE_SPEED :: 0.1

		movement: la.Vector3f32
		if is_key_down(&ih, .W) do movement += camera.look
		if is_key_down(&ih, .A) do movement -= camera.right
		if is_key_down(&ih, .S) do movement -= camera.look
		if is_key_down(&ih, .D) do movement += camera.right
		movement = la.normalize(movement)

		camera.position += movement * MOVE_SPEED

		camera_update_vectors(camera)
	}

	input_handler_tick(&ih)
}

render :: proc(parser_state: ^Parser_State, camera: ^Camera) {
	curr_texture_id := c.uint(0)

// 	rl.BeginDrawing()
// 		rl.ClearBackground(rl.BLACK)
//
// 		rl.BeginMode3D(camera.rl_camera)
// 			rlgl.Begin(rlgl.TRIANGLES)
// 				for i in 0..<len(vertex_positions) {
// 					tex_coord := vertex_tex_coords[i]
// 					color     := vertex_colors[i]
// 					pos       := vertex_positions[i]
//
// 					if curr_texture_id != texture_ids[i] {
// 						curr_texture_id = texture_ids[i]
// 						rlgl.SetTexture(curr_texture_id)
// 					}
//
// 					rlgl.TexCoord2f(tex_coord.x, tex_coord.y)
// 					rlgl.Color4f(color.r, color.g, color.b, color.a)
// 					rlgl.Vertex3f(pos.x, pos.y, pos.z)
// 				}
// 			rlgl.End()
// 			rlgl.SetTexture(0)
// 		rl.EndMode3D()
// 	rl.EndDrawing()
}

char_to_upper :: proc(c: byte) -> byte {
	if c < 'a' || c > 'z' do return c
	return 'A' + c - 'a'
}
