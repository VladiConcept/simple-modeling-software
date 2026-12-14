package sms

import "core:fmt"
import "core:math"
import la "core:math/linalg"
import "core:os"
import "core:c"
import "base:runtime"

import sapp "libs/sokol/app"
import slog "libs/sokol/log"
import sg "libs/sokol/gfx"
import sglue "libs/sokol/glue"

import cs "compiled_shaders"

MAX_VERTICES :: 50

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

@(private="file")
default_texture: Texture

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

	sapp.lock_mouse(true)

	default_texture_data := [1]u32{ 0xffffffff }
	default_texture = {
		width = 1,
		height = 1,
		view = sg.make_view({
			texture = {
				image = sg.make_image({
					width = 1,
					height = 1,
					pixel_format = .RGBA8,
					data = { ptr = &default_texture_data, size = size_of(default_texture_data) },
				})
			}
		})
	}

	state.pipeline = sg.make_pipeline({
		shader = sg.make_shader(cs.colored_texture_shader_desc(sg.query_backend())),
		layout = {
			buffers = {
				0 = { stride = 9 * size_of(f32) },
			},
			attrs = {
				cs.ATTR_colored_texture_colored_texture_a_position = { format = .FLOAT3 },
				cs.ATTR_colored_texture_colored_texture_a_color = { format = .FLOAT4 },
				cs.ATTR_colored_texture_colored_texture_a_texcoord = { format = .FLOAT2 },

				// cs.ATTR_colored_texture_colored_texture_a_position = { format = .FLOAT3 },
	            // cs.ATTR_colored_texture_colored_texture_a_color = { format = .FLOAT4 },
	            // cs.ATTR_colored_texture_colored_texture_a_texcoord = { format = .FLOAT2 },
			},
		},
		cull_mode = .NONE,
		depth = {
			write_enabled = true,
			compare = .LESS_EQUAL,
		},
	})

	vertex_data: [MAX_VERTICES * 9]f32
	for i in 0..<len(vertex_positions) {
		vertex_data[i * 9 + 0] = vertex_positions[i].x
		vertex_data[i * 9 + 1] = vertex_positions[i].y
		vertex_data[i * 9 + 2] = vertex_positions[i].z

		vertex_data[i * 9 + 3] = vertex_colors[i].r
		vertex_data[i * 9 + 4] = vertex_colors[i].g
		vertex_data[i * 9 + 5] = vertex_colors[i].b
		vertex_data[i * 9 + 6] = vertex_colors[i].a

		vertex_data[i * 9 + 7] = vertex_tex_coords[i].x
		vertex_data[i * 9 + 8] = vertex_tex_coords[i].y
	}

	test_data := [?]f32 {
		-0.5, -0.5, 0.0,	1.0, 1.0, 1.0, 1.0, 	0.0, 0.0,
		 0.5, -0.5, 0.0,	1.0, 1.0, 1.0, 1.0,     1.0, 0.0,
		 0.5,  0.5, 0.0,	1.0, 1.0, 1.0, 1.0,     1.0, 1.0,

		 0.5,  0.5, 0.0,	1.0, 1.0, 1.0, 1.0, 	1.0, 1.0,
		-0.5,  0.5, 0.0,	1.0, 1.0, 1.0, 1.0, 	0.0, 1.0,
		-0.5, -0.5, 0.0,	1.0, 1.0, 1.0, 1.0, 	0.0, 0.0,
	}

	state.bindings = {
		vertex_buffers = {
			0 = sg.make_buffer({
				usage = { vertex_buffer = true },
				data = { ptr = &vertex_data, size = size_of(vertex_data) },
			})
		},
		views = {
			cs.VIEW_colored_texture_tex = parser_state.textures["smiley"].view,
		},
		samplers = {
			cs.SMP_colored_texture_smp = sg.make_sampler({}),
		}
	}

	state.pass_action = {
		colors = {
			0 = { load_action = .CLEAR, clear_value = { 0.0, 0.0, 0.0, 1.0 } }
		},
	}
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
		if la.length2(movement) > 0.0 {
			movement = la.normalize(movement)
		}

		camera.position += movement * MOVE_SPEED
	}

	camera_update_vectors(camera)

	input_handler_tick(&ih)
}

render :: proc(parser_state: ^Parser_State, camera: ^Camera) {
	curr_texture_id := c.uint(0)

	vs_params := cs.Colored_Texture_Vs_Params {
		u_transform = la.matrix4_perspective(math.PI * 0.5, sapp.widthf() / sapp.heightf(), 0.1, 100.0) *
                      la.matrix4_look_at(camera.position, camera.position + camera.look, camera.up)
	}

	// vs_params := cs.Solid_Color_Vs_Params {
	// 	u_transform = la.matrix4_perspective(math.PI * 0.5, sapp.widthf() / sapp.heightf(), 0.1, 100.0) *
 //                      la.matrix4_look_at(camera.position, camera.position + camera.look, camera.up)
	// }

	sg.begin_pass({ action = state.pass_action, swapchain = sglue.swapchain() })
	sg.apply_pipeline(state.pipeline)
	sg.apply_bindings(state.bindings)
	sg.apply_uniforms(cs.UB_colored_texture_vs_params, { ptr = &vs_params, size = size_of(vs_params) })
	sg.draw(0, len(vertex_positions), 1)
	sg.end_pass()
	sg.commit()
}

char_to_upper :: proc(c: byte) -> byte {
	if c < 'a' || c > 'z' do return c
	return 'A' + c - 'a'
}
