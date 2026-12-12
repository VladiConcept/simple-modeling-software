package sms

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
	Vertex, Vertex_X, Vertex_Y, Vertex_Z,
	Color, Color_R, Color_G, Color_B, Color_A,
	Tex_Coord, Tex_Coord_X, Tex_Coord_Y,
	Texture, Texture_Name, Texture_Path,
}

Token_Types :: bit_set[Token_Type]

Parser_State :: struct {
	textures: map[string]rl.Texture2D,

	line: u32,
	projection: Projection_Type,
	expected_tokens: Token_Types,
	curr_pos: rl.Vector3,
	curr_color: rl.Vector4,
	curr_tex_coord: rl.Vector2,
	is_comment_line: bool,
	curr_texture_name: string,
}

// Return true if no error has occurred, false otherwise.
//
// This will also create a map on the heap so state.textures should be deleted when no longer in use.
parse_file :: proc(path: string, state: ^Parser_State) -> bool {
	state^ = {
		textures = make(map[string]rl.Texture),
		line = 1,
		expected_tokens = { .Projection },
		curr_color = { 1.0, 1.0, 1.0, 1.0 },
	}

	data, err := os.read_entire_file_from_path(path, context.allocator)
	if err != nil {
		fmt.eprintfln("Couldn't read file at path '%v'.", path)
		return false
	}

	buf: [dynamic; 25]byte
	for c in data {
		if state.is_comment_line {
			if c == '\n' do state.is_comment_line = false
			continue
		}

		if strings.last_index_byte(" \n,", c) == -1 {
			append(&buf, c)

			str := byte_array_to_string(buf[:])
			if c == '/' && strings.compare(str, "//") == 0 {
				state.is_comment_line = true
				remove_range(&buf, 0, len(buf))
			}
		} else if len(buf) > 0 {
			str := byte_array_to_string(buf[:])

			if strings.compare(str, "ortho") == 0 {
				if !token_expected(state, .Projection) {
					fmt.eprintfln("ERROR: Unexpected projection token at line %v.", state.line)
					return false
				}

				state.projection = .Orthographic
				state.expected_tokens = { .Vertex, .Color, .Tex_Coord, .Texture }
			} else if strings.compare(str, "persp") == 0 {
				if !token_expected(state, .Projection) {
					fmt.eprintfln("ERROR: Unexpected projection token at line %v.", state.line)
					return false
				}

				state.projection = .Perspective
				state.expected_tokens = { .Vertex, .Color, .Tex_Coord, .Texture }
			} else if strings.compare(str, "vertex") == 0 {
				if !token_expected(state, .Vertex) {
					fmt.eprintfln("ERROR: Unexpected vertex token at line %v.", state.line)
					return false
				}

				state.expected_tokens = { .Vertex_X }
			} else if strings.compare(str, "color") == 0 {
				if !token_expected(state, .Color) {
					fmt.eprintfln("ERROR: Unexpected color token at line %v.", state.line)
					return false
				}

				state.expected_tokens = { .Color_R }
 			} else if strings.compare(str, "texcoord") == 0 {
    			if !token_expected(state, .Tex_Coord) {
   					fmt.eprintfln("ERROR: Unexpected texcoord token at line %v.", state.line)
					return false
       			}

          		state.expected_tokens = { .Tex_Coord_X }
    		} else if strings.compare(str, "texture") == 0 {
      			if !token_expected(state, .Texture) {
      				fmt.eprintfln("ERROR: Unexpected texture token at line %v.", state.line)
					return false
         		}

           		state.expected_tokens = { .Texture_Name }
      		} else if res, val := is_numeric_literal(buf[:]); res {
				if token_expected(state, .Vertex_X) {
					state.curr_pos.x = val
					state.expected_tokens = { .Vertex_Y }
				} else if token_expected(state, .Vertex_Y) {
					state.curr_pos.y = val
					state.expected_tokens = { .Vertex_Z }
				} else if token_expected(state, .Vertex_Z) {
					state.curr_pos.z = val
					state.expected_tokens = { .Vertex, .Color, .Tex_Coord, .Texture }

					append(&vertex_positions, state.curr_pos)
					append(&vertex_colors, state.curr_color)
				} else if token_expected(state, .Color_R) {
					state.curr_color.r = val
					state.expected_tokens = { .Color_G }
				} else if token_expected(state, .Color_G) {
					state.curr_color.g = val
					state.expected_tokens = { .Color_B }
				} else if token_expected(state, .Color_B) {
					state.curr_color.b = val
					state.expected_tokens = { .Color_A }
				} else if token_expected(state, .Color_A) {
					state.curr_color.a = val
					state.expected_tokens = { .Vertex, .Color, .Tex_Coord, .Texture }
				} else if token_expected(state, .Tex_Coord_X) {
					state.curr_tex_coord.x = val
					state.expected_tokens = { .Tex_Coord_Y }
				} else if token_expected(state, .Tex_Coord_Y) {
					state.curr_tex_coord.y = val
					state.expected_tokens = { .Vertex, .Color, .Tex_Coord, .Texture }

					append(&vertex_tex_coords, state.curr_tex_coord)
				} else {
					fmt.eprintfln("ERROR: Unexpected numeric literal token at line %v.", state.line)
					return false
				}
			} else {
				if token_expected(state, .Texture_Name) {
					state.curr_texture_name = str

					state.expected_tokens = { .Texture_Path }
				} else if token_expected(state, .Texture_Path) {
					state.textures[state.curr_texture_name] = rl.LoadTexture(strings.clone_to_cstring(str))

					state.expected_tokens = { .Vertex, .Color, .Tex_Coord, .Texture }
				} else {
					fmt.eprintfln("ERROR: Unknown or unexpected token '%v' at line %v.", str, state.line)
					return false
				}
			}

			if c == '\n' {
				state.line += 1
				state.is_comment_line = false
			}

			remove_range(&buf, 0, len(buf))
		}
	}

	return true
}

token_expected :: proc(state: ^Parser_State, token: Token_Type) -> bool {
	return token in state.expected_tokens
}

is_numeric_literal :: proc(buf: []byte) -> (res: bool, val: f32) {
	val, res = strconv.parse_f32(byte_array_to_string(buf))
	return
}
