#version 440

// Lets the content fade out towards its edges instead of being cut off
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 size;
    vec4 edges;     // pixels to fade over: left, top, right, bottom
};
layout(binding = 1) uniform sampler2D source;

float ramp(float distance, float room) {
    return room < 0.5 ? 1.0 : smoothstep(0.0, room, distance);
}

void main() {
    vec2 at = qt_TexCoord0 * size;
    float see = ramp(at.x, edges.x) * ramp(at.y, edges.y) * ramp(size.x - at.x, edges.z) * ramp(size.y - at.y, edges.w);
    fragColor = texture(source, qt_TexCoord0) * see * qt_Opacity;
}
