#version 440
#extension GL_GOOGLE_include_directive : require

// A picture cut out in a Material shape or a rounded square, with smooth edges at every size
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float part;
    vec4 forms;
    vec2 size;
    vec2 crop;      // the part of the picture that is shown, so it fills the shape
    float turn;     // radians
    float corner;   // of a tile, below 0 for a round shape
};
layout(binding = 1) uniform sampler2D source;

#include "forms.glsl"

void main() {
    vec2 at = (qt_TexCoord0 - 0.5) * size;
    float half_ = min(size.x, size.y) * 0.5;
    float inside;
    if (corner >= 0.0) {
        vec2 q = abs(at) - vec2(half_ - corner);
        inside = corner - length(max(q, 0.0)) - min(max(q.x, q.y), 0.0);
    } else {
        float slope;
        float r = max(0.001, length(at));
        float edge = outlineAt(forms, part, atan(at.y, at.x) - turn, slope);
        inside = (edge * half_ - r) / sqrt(1.0 + slope * slope / (edge * edge));
    }

    // Four samples per pixel, since the pictures are bigger than small covers
    vec2 near = 0.25 / size * crop;
    vec2 uv = 0.5 + (qt_TexCoord0 - 0.5) * crop;
    vec4 shade = texture(source, uv + near) + texture(source, uv - near) + texture(source, uv + vec2(near.x, -near.y)) + texture(source, uv + vec2(-near.x, near.y));
    fragColor = shade * 0.25 * clamp(inside + 0.5, 0.0, 1.0) * qt_Opacity;
}
