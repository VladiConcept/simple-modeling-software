package sms

import "core:fmt"
import "core:c"

import stbi "vendor:stb/image"

import sg "libs/sokol/gfx"

Texture :: struct {
	view: sg.View,
	width, height: u32,
}

load_texture :: proc(path: cstring) -> (texture: Texture, ok: bool) {
	stbi.set_flip_vertically_on_load(1)

	x, y, num_channels: c.int
	data := stbi.load(path, &x, &y, &num_channels, 4)
	if data == nil do return {}, false
	defer stbi.image_free(data)

	texture = {
		width = u32(x),
		height = u32(y),
		view = sg.make_view({
			texture = {
				image = sg.make_image({
					width = x,
					height = y,
					data = { ptr = data, size = c.size_t(x * y * num_channels) },
				})
			}
		}),
	}
	ok = true

	return
}
