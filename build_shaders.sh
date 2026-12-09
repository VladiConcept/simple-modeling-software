#!/bin/bash

FLAGS="-l glsl430:metal_macos:hlsl5:glsl300es -f sokol_odin"

./sokol-shdc -i ./resources/shaders/solid_color.glsl -o ./compiled_shaders/solid_color.odin ${FLAGS}
