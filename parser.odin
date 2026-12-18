package sms

import "core:fmt"
import la "core:math/linalg"
import "core:os"
import "core:strings"
import "core:strconv"
import "core:c"

import sg "libs/sokol/gfx"

@(private="file")
DEFAULT_TOKENS :: Token_Types { .Vertex, .Color, .Tex_Coord, .Texture, .Set_Texture, .Matrix_Begin }
MATRIX_TOKENS  :: Token_Types { .Translate, .Scale, .Uniform_Scale, .Rotate_X, .Rotate_Y, .Rotate_Z, .Matrix_End }

Projection_Type :: enum {
	Orthographic,
	Perspective,
}

Token_Type :: enum {
	Projection,
	Vertex, Vertex_X, Vertex_Y, Vertex_Z,
	Color, Color_R, Color_G, Color_B, Color_A,
	Tex_Coord, Tex_Coord_X, Tex_Coord_Y,
	Texture, Texture_Name_Literal, Texture_Path,
	Set_Texture, Texture_Name,
	Matrix_Begin, Matrix_End,
	Translate, Translate_X, Translate_Y, Translate_Z,
	Uniform_Scale, Uniform_Scale_Val,
	Scale, Scale_X, Scale_Y, Scale_Z,
	Rotate_X, Rotate_Y, Rotate_Z, Rotation_Degrees,
}

Token_Types :: bit_set[Token_Type]

Parser_State :: struct {
	textures: map[string]Texture,

	line: u32,
	projection: Projection_Type,
	expected_tokens: Token_Types,
	curr_texcoord: la.Vector2f32,
	curr_pos: la.Vector3f32,
	temp_vec4, curr_color: la.Vector4f32,
	is_comment_line: bool,
	curr_texture_name: string,
	curr_texture_id: c.uint,
	curr_matrix: la.Matrix4f32,
	should_use_matrix: bool,
	curr_axis: enum { X, Y, Z }, // for rotations
}

// Return true if no error has occurred, false otherwise.
//
// This will also create a map on the heap so state.textures should be deleted when no longer in use.
parse_file :: proc(path: string, state: ^Parser_State) -> bool {
	state^ = {
		textures = make(map[string]Texture),
		line = 1,
		expected_tokens = { .Projection },
		curr_color = { 1.0, 1.0, 1.0, 1.0 },
		should_use_matrix = false,
	}

	data, err := os.read_entire_file_from_path(path, context.allocator)
	if err != nil {
		fmt.eprintfln("Couldn't read file at path '%v'.", path)
		return false
	}

	default_texture_data := [4]u8 { 255, 255, 255, 255 }
	state.textures["none"] = {
		width = 1,
		height = 1,
		view = sg.make_view({
			texture = {
				image = sg.make_image({
					width = 1,
					height = 1,
					data = { ptr = &default_texture_data, size = size_of(default_texture_data) },
				})
			}
		})
	}

	state.curr_texture_id = state.textures["none"].view.id

	buf: [dynamic; 50]byte
	for c in data {
		if state.is_comment_line {
			if c == '\n' {
				state.is_comment_line = false
				state.line += 1
			}
			continue
		}

		if strings.last_index_byte(" \n,", c) == -1 {
			append(&buf, c)
			// for c in buf {
			// 	fmt.print(rune(c))
			// }
			// fmt.print("\n")

			str := string(buf[:])
			if c == '/' && strings.compare(str, "//") == 0 {
				state.is_comment_line = true
				remove_range(&buf, 0, len(buf))
			}
		} else if len(buf) > 0 {
			str := string(buf[:])
			// fmt.println(str)

			if strings.compare(str, "ortho") == 0 {
				if !token_expected(state, .Projection) {
					fmt.eprintfln("ERROR: Unexpected projection token at line %v.", state.line)
					return false
				}

				state.projection = .Orthographic
				state.expected_tokens = DEFAULT_TOKENS + (state.should_use_matrix ? MATRIX_TOKENS : {})
			} else if strings.compare(str, "persp") == 0 {
				if !token_expected(state, .Projection) {
					fmt.eprintfln("ERROR: Unexpected projection token at line %v.", state.line)
					return false
				}

				state.projection = .Perspective
				state.expected_tokens = DEFAULT_TOKENS + (state.should_use_matrix ? MATRIX_TOKENS : {})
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

           		state.expected_tokens = { .Texture_Name_Literal }
      		} else if strings.compare(str, "set_texture") == 0 {
        		if !token_expected(state, .Set_Texture) {
       				fmt.eprintfln("ERROR: Unexpected set texture token at line %v.", state.line)
					return false
          		}

            	state.expected_tokens = { .Texture_Name }
        	} else if strings.compare(str, "matrix_begin") == 0 {
         		if !token_expected(state, .Matrix_Begin) {
           			fmt.eprintfln("ERROR: Unexpected maxtrix begin token at line %v.", state.line)
					return false
           		}

             	state.curr_matrix = la.MATRIX4F32_IDENTITY
              	state.should_use_matrix = true
             	state.expected_tokens = DEFAULT_TOKENS + MATRIX_TOKENS
           	} else if strings.compare(str, "matrix_end") == 0 {
           		if !token_expected(state, .Matrix_Begin) {
           			fmt.eprintfln("ERROR: Unexpected maxtrix end token at line %v.", state.line)
					return false
          		}

            	state.should_use_matrix = false
            	state.expected_tokens = DEFAULT_TOKENS
            } else if strings.compare(str, "translate") == 0 {
            	if !token_expected(state, .Translate) {
           			fmt.eprintfln("ERROR: Unexpected translate token at line %v.", state.line)
					return false
             	}

              	state.expected_tokens = { .Translate_X }
            } else if strings.compare(str, "scale") == 0 {
            	if !token_expected(state, .Scale) {
          			fmt.eprintfln("ERROR: Unexpected scale token at line %v.", state.line)
					return false
            	}

             	state.expected_tokens = { .Scale_X }
            } else if strings.compare(str, "uniform_scale") == 0 {
           		if !token_expected(state, .Uniform_Scale) {
          			fmt.eprintfln("ERROR: Unexpected uniform scale token at line %v.", state.line)
					return false
            	}

             	state.expected_tokens = { .Uniform_Scale_Val }
            } else if strings.compare(str, "rotate_x") == 0 {
	           	if !token_expected(state, .Uniform_Scale) {
         			fmt.eprintfln("ERROR: Unexpected rotate x token at line %v.", state.line)
					return false
	           	}

				state.curr_axis = .X
				state.expected_tokens = { .Rotation_Degrees }
            } else if strings.compare(str, "rotate_y") == 0 {
	            if !token_expected(state, .Uniform_Scale) {
        			fmt.eprintfln("ERROR: Unexpected rotate y token at line %v.", state.line)
					return false
	           	}

				state.curr_axis = .Y
				state.expected_tokens = { .Rotation_Degrees }
            } else if strings.compare(str, "rotate_z") == 0 {
	           	if !token_expected(state, .Uniform_Scale) {
        			fmt.eprintfln("ERROR: Unexpected rotate z token at line %v.", state.line)
					return false
	           	}

				state.curr_axis = .Z
				state.expected_tokens = { .Rotation_Degrees }
            }
            else if res, val := is_numeric_literal(buf[:]); res {
				if token_expected(state, .Vertex_X) {
					state.curr_pos.x = val
					state.expected_tokens = { .Vertex_Y }
				} else if token_expected(state, .Vertex_Y) {
					state.curr_pos.y = val
					state.expected_tokens = { .Vertex_Z }
				} else if token_expected(state, .Vertex_Z) {
					state.curr_pos.z = val
					state.expected_tokens = DEFAULT_TOKENS

					if state.should_use_matrix {
						state.curr_pos = (state.curr_matrix * la.Vector4f32 { state.curr_pos.x, state.curr_pos.y, state.curr_pos.z, 1.0 }).xyz
					}

					append(&vertex_positions, state.curr_pos)
					append(&vertex_colors, state.curr_color)

					views[len(vertex_positions) - 1] = sg.View { state.curr_texture_id }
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
					state.expected_tokens = DEFAULT_TOKENS + (state.should_use_matrix ? MATRIX_TOKENS : {})
				} else if token_expected(state, .Tex_Coord_X) {
					state.curr_texcoord.x = val
					state.expected_tokens = { .Tex_Coord_Y }
				} else if token_expected(state, .Tex_Coord_Y) {
					state.curr_texcoord.y = val
					state.expected_tokens = DEFAULT_TOKENS + (state.should_use_matrix ? MATRIX_TOKENS : {})

					append(&vertex_tex_coords, state.curr_texcoord)
				} else if token_expected(state, .Translate_X) {
					state.temp_vec4.x = val
					state.expected_tokens = { .Translate_Y }
				} else if token_expected(state, .Translate_Y) {
					state.temp_vec4.y = val
					state.expected_tokens = { .Translate_Z }
				} else if token_expected(state, .Translate_Z) {
					state.temp_vec4.z = val
					state.curr_matrix = la.matrix4_translate(state.temp_vec4.xyz) * state.curr_matrix

					state.expected_tokens = DEFAULT_TOKENS + (state.should_use_matrix ? MATRIX_TOKENS : {})
				} else if token_expected(state, .Scale_X) {
					state.temp_vec4.x = val

					state.expected_tokens = { .Scale_Y }
				} else if token_expected(state, .Scale_Y) {
					state.temp_vec4.y = val

					state.expected_tokens = { .Scale_Z }
				} else if token_expected(state, .Scale_Z) {
					state.temp_vec4.z = val
					state.curr_matrix = la.matrix4_scale(state.temp_vec4.xyz) * state.curr_matrix

					state.expected_tokens = DEFAULT_TOKENS + (state.should_use_matrix ? MATRIX_TOKENS : {})
				} else if token_expected(state, .Uniform_Scale_Val) {
					state.curr_matrix = la.matrix4_scale_f32({ val, val, val }) * state.curr_matrix

					state.expected_tokens = DEFAULT_TOKENS + (state.should_use_matrix ? MATRIX_TOKENS : {})
				} else if token_expected(state, .Rotation_Degrees) {
					axis: la.Vector3f32
					switch state.curr_axis {
					case .X: axis = { 1.0, 0.0, 0.0 }
					case .Y: axis = { 0.0, 1.0, 0.0 }
					case .Z: axis = { 0.0, 0.0, 1.0 }
					}

					state.curr_matrix = la.matrix4_rotate(val, axis) * state.curr_matrix

					state.expected_tokens = DEFAULT_TOKENS + (state.should_use_matrix ? MATRIX_TOKENS : {})
				}
				else {
					fmt.eprintfln("ERROR: Unexpected numeric literal token at line %v.", state.line)
					return false
				}
			} else {
				if token_expected(state, .Texture_Name_Literal) {
					state.curr_texture_name = strings.clone(str)

					state.expected_tokens = { .Texture_Path }
				} else if token_expected(state, .Texture_Path) {
					texture, ok := load_texture(strings.clone_to_cstring(str))
					if !ok {
						fmt.eprintfln("ERROR: Couldn't load texture from file at path '%v'. At line %v.", str, state.line)
						return false
					}
					state.textures[state.curr_texture_name] = texture

					state.expected_tokens = DEFAULT_TOKENS + (state.should_use_matrix ? MATRIX_TOKENS : {})
				} else if token_expected(state, .Texture_Name) {
					if !(str in state.textures) {
						fmt.eprintfln("ERROR: Texture named '%v' does not exist. At line %v.", str, state.line)
						fmt.println(state.textures)
						return false
					} else {
						state.curr_texture_id = state.textures[str].view.id

						state.expected_tokens = DEFAULT_TOKENS + (state.should_use_matrix ? MATRIX_TOKENS : {})
					}
				} else {
					fmt.eprintfln("ERROR: Unknown or unexpected token '%v' at line %v.", str, state.line)
					return false
				}
			}

			remove_range(&buf, 0, len(buf))
		}

		if c == '\n' {
			state.line += 1
			state.is_comment_line = false
		}
	}

	return true
}

token_expected :: proc(state: ^Parser_State, token: Token_Type) -> bool {
	return token in state.expected_tokens
}

is_numeric_literal :: proc(buf: []byte) -> (res: bool, val: f32) {
	val, res = strconv.parse_f32(string(buf))
	return
}
