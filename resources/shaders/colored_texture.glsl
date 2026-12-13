@module colored_texture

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
};

in vec3 a_position;
in vec4 a_color;
in vec2 a_texcoord;

out vec4 v_color;
out vec2 v_texcoord;

void main() {
    v_color = a_color;
    v_texcoord = a_texcoord;
    gl_Position = u_transform * vec4(a_position, 1.0);
}

@end

@fs fs

layout(binding=0) uniform texture2D tex;
layout(binding=0) uniform sampler smp;

in vec4 v_color;
in vec2 v_texcoord;

out vec4 frag_color;

void main() {
    vec4 tex_color = texture(sampler2D(tex, smp), v_texcoord);
    frag_color = vec4(v_texcoord, 1.0, 1.0) + tex_color;
    frag_color = v_color;
}

@end

@program colored_texture vs fs
