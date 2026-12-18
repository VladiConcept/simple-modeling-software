package sms

import "core:fmt"
import "core:math"
import la "core:math/linalg"
import "core:os"
import "core:strings"
import "core:encoding/json"
import "base:runtime"

import sapp "libs/sokol/app"
import slog "libs/sokol/log"
import sg "libs/sokol/gfx"
import sglue "libs/sokol/glue"

import cs "compiled_shaders"

MAX_VERTICES :: 500

vertex_positions:  [dynamic; MAX_VERTICES]la.Vector3f32
vertex_colors:     [dynamic; MAX_VERTICES]la.Vector4f32
vertex_tex_coords: [dynamic; MAX_VERTICES]la.Vector2f32

views:       [MAX_VERTICES]sg.View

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

	argc := len(os.args)

	if argc < 2 {
		fmt.println("NOTE: Specify the file you want to use by typing:\nsms <file path>")
		fmt.println("NOTE: If you just want to export to json:\nsms <file path> -json <json path>")
		fmt.println("NOTE: If you just want to export to text:\nsms <file path> -text <text path>")
		fmt.println("NOTE: If you want to add the 'f' suffix:\nsms <file path> -textc <text path>")
		sg.shutdown()
		sapp.quit()
		os.exit(1)
	}

	if argc > 4 {
		fmt.println("Too many arguments!")
		fmt.println("NOTE: Specify the file you want to use by typing:\nsms <file path>")
		fmt.println("NOTE: If you just want to export to json:\nsms <file path> -json <json path>")
		fmt.println("NOTE: If you just want to export to text:\nsms <file path> -text <text path>")
		fmt.println("NOTE: If you want to add the 'f' suffix:\nsms <file path> -textc <text path>")
		sg.shutdown()
		sapp.quit()
		os.exit(1)
	}

	sg.setup({
		environment = sglue.environment(),
		logger = { func = slog.func },
	})

	parser_state: Parser_State

	path := os.args[1]
	if !parse_file(path, &parser_state) {
		delete(parser_state.textures)
		fmt.eprintfln("ERROR: Couldn't parse file at path '%v'.", path)
		return
	}
	defer delete(parser_state.textures)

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

	if argc > 2 {
		if strings.compare(os.args[2], "-json") == 0 {
			json_path := argc == 4 ? os.args[3] : "data.json"
			export_json(json_path, vertex_data[:len(vertex_positions) * 9])
		} else if strings.compare(os.args[2], "-text") == 0 {
			text_path := argc == 4 ? os.args[3] : "data.txt"
			export_text(text_path, vertex_data[:len(vertex_positions) * 9], false)
		} else if strings.compare(os.args[2], "-textc") == 0 {
			text_path := argc == 4 ? os.args[3] : "data.txt"
			export_text(text_path, vertex_data[:len(vertex_positions) * 9], true)
		} else {
			fmt.printfln("Unknown argument '%v'.", os.args[2])
			fmt.println("NOTE: Specify the file you want to use by typing:\nsms <file path>")
			fmt.println("NOTE: If you just want to export to json:\nsms <file path> -json <json path>")
			fmt.println("NOTE: If you just want to export to text:\nsms <file path> -text <text path>")
			fmt.println("NOTE: If you want to add the 'f' suffix:\nsms <file path> -textc <text path>")
		}

		sg.shutdown()
		sapp.quit()
		os.exit(0)
	}

	start_viewer(vertex_data[:len(vertex_positions) * 9])
}

start_viewer :: proc(vertex_data: []f32) {
	sapp.lock_mouse(true)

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
			},
		},
		cull_mode = .BACK,
		depth = {
			write_enabled = true,
			compare = .LESS_EQUAL,
		},
	})

	state.bindings = {
		vertex_buffers = {
			0 = sg.make_buffer({
				usage = { vertex_buffer = true },
				data = { ptr = &vertex_data[0], size = len(vertex_data) * size_of(f32) },
			})
		},
		views = {
			cs.VIEW_colored_texture_tex = parser_state.textures["none"].view,
		},
		samplers = {
			cs.SMP_colored_texture_smp = sg.make_sampler({}),
		}
	}

	fmt.println(size_of(vertex_data))

	state.pass_action = {
		colors = {
			0 = { load_action = .CLEAR, clear_value = { 0.0, 0.0, 0.0, 1.0 } }
		},
	}
}

export_json :: proc(json_path: string, vertex_data: []f32) {
	data: struct {
		vertices: []f32,
	} = {
		vertices = vertex_data,
	}

	json_data, err := json.marshal(data, {
		pretty = true,
	})

	if err != nil {
		fmt.eprintfln("ERROR: Unable to marshal JSON: %v", err)
		sg.shutdown()
		sapp.quit()
		os.exit(1)
	}

	werr := os.write_entire_file(json_path, json_data)
	if werr != nil {
		fmt.eprintfln("ERROR: Unable to write json file: %v", werr)
		sg.shutdown()
		sapp.quit()
		os.exit(1)
	}

	fmt.println("Json file created successfully!")
}

export_text :: proc(text_path: string, vertex_data: []f32, f_suffix: bool) {
	sb := strings.builder_make()
	defer strings.builder_destroy(&sb)

	strings.write_string(&sb, "NOTE: 3 floats for position, 4 floats for color, 2 floats for texcoord\n\n")

	for vertex in 0..<len(vertex_data) / 9 {
		for i in 0..<9 {
			if i == 3 || i == 7                   do strings.write_string(&sb, "    ") // 4 spaces
			if vertex_data[vertex * 9 + i] >= 0.0 do strings.write_byte(&sb, ' ')
			strings.write_f32(&sb, vertex_data[vertex * 9 + i], 'g')
			if f_suffix do strings.write_byte(&sb, 'f')
			strings.write_byte(&sb, ',')
			if i < 8 do strings.write_byte(&sb, ' ')
		}
		strings.write_byte(&sb, '\n')
	}

	err := os.write_entire_file(text_path, strings.to_string(sb))
	if err != nil {
		fmt.eprintfln("ERROR: Unable to write text file: %v", err)
		sg.shutdown()
		sapp.quit()
		os.exit(1)
	}

	fmt.println("Text file created successfully!")
}

@(private="file")
frame :: proc "c" () {
	context = runtime.default_context()

	tick(&camera)
	render(&camera)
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

render :: proc(camera: ^Camera) {
	vs_params := cs.Colored_Texture_Vs_Params {
		u_transform = la.matrix4_perspective(math.PI * 0.5, sapp.widthf() / sapp.heightf(), 0.1, 100.0) *
                      la.matrix4_look_at(camera.position, camera.position + camera.look, camera.up)
	}

	// TODO: bake all textures into a single texture atlas instead
	sg.begin_pass({ action = state.pass_action, swapchain = sglue.swapchain() })

	sg.apply_pipeline(state.pipeline)
	sg.apply_uniforms(cs.UB_colored_texture_vs_params, { ptr = &vs_params, size = size_of(vs_params) })

	for i := 0; i < len(views); i += 3 {
		state.bindings.views[cs.VIEW_colored_texture_tex] = views[i]
		sg.apply_bindings(state.bindings)
		sg.draw(i, 3, 1)
	}

	sg.end_pass()
	sg.commit()
}

char_to_upper :: proc(c: byte) -> byte {
	if c < 'a' || c > 'z' do return c
	return 'A' + c - 'a'
}

bind_texture :: proc(name: string, parser_state: ^Parser_State) {
	state.bindings.views[cs.VIEW_colored_texture_tex] = parser_state.textures[name].view
}
