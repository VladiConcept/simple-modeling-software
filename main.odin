package main

import "core:math"
import la "core:math/linalg"
import "base:runtime"

import sapp "libs/sokol/app"
import sg "libs/sokol/gfx"
import sglue "libs/sokol/glue"
import slog "libs/sokol/log"

import cs "compiled_shaders"

MAX_VERTICES :: 1000
MAX_INDICES  :: 500

state: struct {
	pipeline: sg.Pipeline,
	bindings: sg.Bindings,
	pass_action: sg.Pass_Action,
	vertex_data: [MAX_VERTICES * 3]f32,
	index_data:  [MAX_INDICES]u32,
	vertex_count: u32,
	index_count:  u32,
}

camera_pos: la.Vector3f32

@(private="file")
input_handler: Input_Handler

main :: proc() {
	sapp.run({
		init_cb = init,
		frame_cb = frame,
		event_cb = event,
		cleanup_cb = cleanup,
		window_title = "Modeling Software",
		icon = { sokol_default = true },
		width = 1920 / 2,
		height = 1080 / 2,
	})
}

init :: proc "c" () {
	context = runtime.default_context()

	sg.setup({
		environment = sglue.environment(),
		logger = { func = slog.func },
	})

	state.pipeline = sg.make_pipeline({
		shader = sg.make_shader(cs.solid_color_shader_desc(sg.query_backend())),
		layout = {
			attrs = {
				cs.ATTR_solid_color_solid_color_a_position = { format = .FLOAT3 },
			},
		},
		depth = {
			write_enabled = true,
			compare = .LESS_EQUAL,
		},
		index_type = .UINT32,
		cull_mode = .BACK,
	})


	state.bindings = {
		vertex_buffers = {
			0 = sg.make_buffer({
				usage = {
					vertex_buffer = true,
					write_transient = true,
				},
				size = size_of(state.vertex_data),
			})
		},
		index_buffer = sg.make_buffer({
			usage = {
				vertex_buffer = true,
				write_transient = true,
			},
			size = size_of(state.index_data),
		})
	}

	state.pass_action = {
		colors = {
			0 = { load_action = .CLEAR, clear_value = { 0.0, 0.0, 0.0, 1.0 } }
		}
	}

	cube_vertices := [?]f32 {
		-0.5, -0.5, -0.5,
		 0.5, -0.5, -0.5,
		 0.5,  0.5, -0.5,
		-0.5,  0.5, -0.5,

		-0.5, -0.5,  0.5,
		 0.5, -0.5,  0.5,
		 0.5,  0.5,  0.5,
		-0.5,  0.5,  0.5,

		-0.5, -0.5, -0.5,
		-0.5,  0.5, -0.5,
		-0.5,  0.5,  0.5,
		-0.5, -0.5,  0.5,

		 0.5, -0.5, -0.5,
		 0.5,  0.5, -0.5,
		 0.5,  0.5,  0.5,
		 0.5, -0.5,  0.5,

		-0.5, -0.5, -0.5,
		-0.5, -0.5,  0.5,
		 0.5, -0.5,  0.5,
		 0.5, -0.5, -0.5,

		-0.5,  0.5, -0.5,
		-0.5,  0.5,  0.5,
		 0.5,  0.5,  0.5,
		 0.5,  0.5, -0.5,
	}

	cube_indices := [?]u32 {
		0, 1, 2,  0, 2, 3,
	    6, 5, 4,  7, 6, 4,
	    8, 9, 10,  8, 10, 11,
	    14, 13, 12,  15, 14, 12,
	    16, 17, 18,  16, 18, 19,
	    22, 21, 20,  23, 22, 20,
	}

	state.vertex_count = len(cube_vertices) / 3
	state.index_count = len(cube_indices)

	for i in 0..<len(cube_vertices) do state.vertex_data[i] = cube_vertices[i]
	for i in 0..<len(cube_indices)  do state.index_data[i]  = cube_indices[i]
}

frame :: proc "c" () {
	context = runtime.default_context()

	sg.write_buffer_transient({
		src = {
			data = { ptr = &state.vertex_data[0], size = size_of(state.vertex_data) }
		},
		dst = {
			buffer = state.bindings.vertex_buffers[0],
		},
		size = uint(state.vertex_count) * size_of(f32),
	})

	sg.write_buffer_transient({
		src = {
			data = { ptr = &state.index_data[0], size = size_of(state.index_data) },
		},
		dst = {
			buffer = state.bindings.index_buffer,
		},
		size = uint(state.index_count) * size_of(u32),
	})

	tick()
	render()
}

tick :: proc() {
	if is_key_down(&input_handler, .S) do camera_pos.z += 0.01

	input_handler_tick(&input_handler)
}

render :: proc() {
	model := la.matrix4_translate_f32({ 0.0, 0.0, -3.0 })
	view := la.matrix4_look_at_f32(camera_pos, { 0.0, 0.0, -1.0 }, { 0.0, 1.0, 0.0 })
	projection := la.matrix4_perspective(math.PI * 0.5, sapp.widthf() / sapp.heightf(), 0.1, 100.0)

	vs_params := cs.Solid_Color_Vs_Params {
		u_transform = projection * view * model,
	}

	sg.begin_pass({
		action = state.pass_action,
		swapchain = sglue.swapchain(),
	})

	sg.apply_pipeline(state.pipeline)
	sg.apply_bindings(state.bindings)
	sg.apply_uniforms(cs.UB_solid_color_vs_params, { ptr = &vs_params, size = size_of(vs_params) })
	sg.draw(0, 36, 1)
	sg.end_pass()
	sg.commit()
}

event :: proc "c" (event: ^sapp.Event) {
	context = runtime.default_context()

	input_handler_event(&input_handler, event)
}

cleanup :: proc "c" () {
	context = runtime.default_context()

	sg.shutdown()
}
