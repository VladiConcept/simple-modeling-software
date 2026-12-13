#!/bin/bash

mkdir compiled_shaders
./sokol-shdc -i resources/shaders/colored_texture.glsl -o compiled_shaders/colored_texture.odin -l glsl430:metal_macos:hlsl5 -f sokol_odin
./sokol-shdc -i resources/shaders/solid_color.glsl -o compiled_shaders/solid_color.odin -l glsl430:metal_macos:hlsl5 -f sokol_odin

mkdir build
odin build . -out=build/sms
