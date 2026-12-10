package main

import "core:rexcode/ir/spirv"
import "core:fmt"
import "core:os"
import "core:strings"
import "core:strconv"

import rl "vendor:raylib"

Projection_Type :: enum {
	Orthographic,
	Perspective,
}

Token_Type :: enum {
	Projection,
	Vertex,
	Vertex_X,
	Vertex_Y,
	Vertex_Z,
}

Token_Types :: bit_set[Token_Type]

Parser_State :: struct {
	line: u32,
	projection: Projection_Type,
	expected_tokens: Token_Types,
	curr_vertex: rl.Vector3,
}

// Return true if no error has occurred;
// false otherwise.
parse_file :: proc(path: string) -> bool {
	state := Parser_State {
		expected_tokens = { .Projection },
	}

	data, err := os.read_entire_file_from_path(path, context.allocator)
	if err != nil {
		fmt.eprintfln("Couldn't read file at path '%v'.", path)
		return false
	}

	sb := strings.builder_make_len(25)
	defer strings.builder_destroy(&sb)
	for c, i in data {
		if strings.last_index_byte(" \n", c) == -1 {
			strings.write_byte(&sb, c)
		} else if strings.builder_len(sb) > 0 {
			str := strings.to_string(sb)

			if strings.compare(str, "ortho") == 0 {
				if !token_expected(&state, .Projection) {
					fmt.eprintfln("ERROR: Unexpected projection token at line %v.", state.line)
					return false
				}

				state.projection = .Orthographic
				state.expected_tokens = { .Vertex }
			} else if strings.compare(str, "persp") == 0 {
				if !token_expected(&state, .Projection) {
					fmt.eprintfln("ERROR: Unexpected projection token at line %v.", state.line)
					return false
				}

				state.projection = .Perspective
				state.expected_tokens = { .Vertex }
			} else if strings.compare(str, "vertex") == 0 {
				if !token_expected(&state, .Vertex) {
					fmt.eprintfln("ERROR: Unexpected vertex token at line %v.", state.line)
					return false
				}

				state.expected_tokens = { .Vertex_X }
			} else if res, val := is_numeric_literal(sb); res {
				if token_expected(&state, .Vertex_X) {
					state.curr_vertex.x = val
					state.expected_tokens = { .Vertex_Y }
				} else if token_expected(&state, .Vertex_Y) {
					state.curr_vertex.y = val
					state.expected_tokens = { .Vertex_Z }
				} else if token_expected(&state, .Vertex_Z) {
					state.curr_vertex.z = val
					state.expected_tokens = { .Vertex }

					append(&vertex_positions, state.curr_vertex)
				} else {
					fmt.eprintfln("ERROR: Unexpected numeric literal token at line %v.", state.line)
					return false
				}
			}

			if c == '\n' {
				state.line += 1
			}
		}
	}

	return true
}

token_expected :: proc(state: ^Parser_State, token: Token_Type) -> bool {
	return token in state.expected_tokens
}

is_numeric_literal :: proc(sb: strings.Builder) -> (res: bool, val: f32) {
	val, res = strconv.parse_f32(strings.to_string(sb))
	return
}
