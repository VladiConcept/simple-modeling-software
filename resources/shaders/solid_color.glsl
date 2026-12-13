@module solid_color

@header package compiled_shaders
@header import la "core:math/linalg"
@header import sg "../libs/sokol/gfx"

@ctype vec2 la.Vector2f32
@ctype vec3 la.Vector3f32
@ctype vec4 la.Vector4f32
@ctype mat4 la.Matrix4f32

@vs vs

layout(binding=0) uniform vs_params {
    mat4 u_transform;
    vec4 u_color;
};

in vec3 a_position;

out vec4 v_color;

void main() {
    v_color = u_color;
    gl_Position = u_transform * vec4(a_position, 1.0);
}

@end

@fs fs

layout(binding=0) uniform texture2D tex;
layout(binding=0) uniform sampler smp;

in vec4 v_color;

out vec4 frag_color;

void main() {
    // frag_color = texture(sampler2D(tex, smp), v_texcoord) * v_color;
    // frag_color = v_color;
    frag_color = v_color;
}

@end

@program solid_color vs fs
