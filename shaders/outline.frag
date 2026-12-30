#version 440
#extension GL_GOOGLE_include_directive : require

layout(location = 0) in vec4 spot;
layout(location = 1) in vec2 share;
layout(location = 0) out vec4 fragColor;

#include "outline.glsl"

void main() {
    float along = spot.z;
    float len = spot.w;
    float see;
    vec3 shade = tint.rgb;

    if (kind < 0.5 || kind > 2.5) {
        float side = spot.x - 2.0 * floor(spot.x * 0.5);
        float away = length(vec2(spot.y, along - clamp(along, thick, max(thick, len - thick)))) - thick;
        float loud = clamp(share.y * 1.5, 0.0, 1.0);
        see = clamp(0.5 - away, 0.0, 1.0);
        if (kind < 0.5) {
            see *= mix(dim, 1.0, loud);
            if (glow > 0.5) {
                // The light falls off to nothing at the edge of the quad
                float light = clamp(1.0 - max(0.0, away) / glow, 0.0, 1.0);
                see = max(see, light * light * light * share.y * (0.3 + 0.35 * punch));
            }
            shade = mix(shade, tip.rgb, clamp(along / max(1.0, reach) * 1.1 + 0.4 * punch, 0.0, 1.0));
        } else {
            see *= 0.9 * clamp(share.y * 5.0 - 0.25, 0.0, 1.0);
            shade = tip.rgb;
        }
        if (side > 1.001) see = 0.0;
    } else if (kind < 1.5) {
        float inside = clamp(len - along + 0.5, 0.0, 1.0);
        float rim = thick > 0.0 ? clamp(thick + 0.5 - (len - along), 0.0, 1.0) * clamp(share.y * 8.0, 0.0, 1.0) : 0.0;
        see = inside * mix(dim, 0.95, rim);
        shade = mix(shade, tip.rgb, clamp(along / max(1.0, reach) + 0.3 * punch, 0.0, 1.0));
    } else {
        // Round ends: the way past the end of the line counts as distance too
        float past = max(0.0, (share.x - progress) * len);
        past = min(past, (1.0 - share.x) * len);
        float line = clamp(thick + 0.5 - length(vec2(past, along)), 0.0, 1.0);
        float track = clamp(thick + 0.5 - abs(along), 0.0, 1.0) * dim;
        see = progress > 0.0 ? max(line, track) : track;
        shade = mix(tip.rgb, shade, progress > 0.0 ? line : 0.0);
    }

    if (edge > 0.0) see *= smoothstep(0.0, edge, share.x) * smoothstep(0.0, edge, 1.0 - share.x);
    fragColor = vec4(shade, 1.0) * see * qt_Opacity;
}
