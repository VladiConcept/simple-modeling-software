package sms

import "core:c"

import stbi "vendor:stb/image"

import sg "libs/sokol/gfx"

Texture :: struct {
	view: sg.View,
	width, height: u32,
}

load_texture :: proc(path: cstring) -> Texture {
	x, y, num_channels: c.int
	data := stbi.load(path, &x, &y, &num_channels, 4)
	defer stbi.image_free(data)

	return {
		width = u32(x),
		height = u32(y),
		view = sg.make_view({
			texture = {
				image = sg.make_image({
					width = x,
					height = y,
					pixel_format = .RGBA8,
					data = { ptr = data, size = c.size_t(x * y) * 4 },
				})
			}
		}),
	}
}
