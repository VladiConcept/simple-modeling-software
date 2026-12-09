@module solid_color

@header package compiled_shaders
@header import sg "../libs/sokol/gfx"
@header import la "core:math/linalg"

@ctype mat4 la.Matrix4f32

@vs vs

layout(binding=0) uniform vs_params {
    mat4 u_transform;
};

in vec3 a_position;

void main() {
    gl_Position = u_transform * vec4(a_position, 1.0);
}

@end

@fs fs

out vec4 frag_color;

void main() {
    frag_color = vec4(1.0, 0.0, 0.0, 1.0);
}

@end

@program solid_color vs fs
