#version 440
#extension GL_GOOGLE_include_directive : require

// Puts bars, a wave or a line on the outline of a cover. The mesh is a strip of quads: for bars every
// second quad is a gap, which outline.frag leaves out.
layout(location = 0) in vec4 qt_Vertex;
layout(location = 1) in vec2 qt_MultiTexCoord0;
layout(location = 0) out vec4 spot;     // column, across, along, length
layout(location = 1) out vec2 share;    // part of the way around, loudness

#include "outline.glsl"
#include "forms.glsl"

const float ROUND = 6.283185307;

float stretch(vec2 form, float angle) {
    // How far the way along the outline runs ahead of the angle, for a circle with bumps
    float extra = form.x * form.x * form.y * form.y * 0.25;
    return (form.y / form.x * sin(form.x * angle) - extra / (2.0 * form.x) * sin(2.0 * form.x * angle)) / (1.0 + extra);
}

float lean(vec2 form) {
    // Bars stand upright on the outline, but never so much that they meet in a hollow
    return min(1.0, 0.8 / max(0.001, abs(form.y) * form.x * form.x));
}

void onCookie(float angle, out vec2 point, out vec2 way) {
    float slope;
    float r = outlineAt(forms, part, angle, slope);
    float up = angle - atan(slope, r) * mix(lean(forms.xy), lean(forms.zw), clamp(part, 0.0, 1.0));
    point = radius * r * vec2(cos(angle), sin(angle));
    way = vec2(cos(up), sin(up));
}

void onTile(float where, out vec2 point, out vec2 way) {
    float straight = radius - corner;
    float bend = corner * ROUND * 0.25;
    float quarter = floor(where * 4.0);
    float l = (where * 4.0 - quarter) * (2.0 * straight + bend);
    if (l < straight) {
        point = vec2(radius, l);
        way = vec2(1.0, 0.0);
    } else if (l < straight + bend) {
        float angle = (l - straight) / max(0.001, corner);
        way = vec2(cos(angle), sin(angle));
        point = vec2(straight) + corner * way;
    } else {
        point = vec2(2.0 * straight + bend - l, radius);
        way = vec2(0.0, 1.0);
    }
    float a = quarter * ROUND * 0.25;
    mat2 side = mat2(cos(a), sin(a), -sin(a), cos(a));
    point = side * point;
    way = side * way;
}

float at(float index) {
    int i = int(clamp(index, 0.0, notes - 1.0) + 0.5);
    bool late = i > 15;
    if (late) i -= 16;
    int row = i / 4;
    int column = i - row * 4;
    return late ? levels1[column][row] : levels0[column][row];
}

float note(float where) {
    // From the low notes to the high ones and back, so there is no seam
    float x = (1.0 - abs(2.0 * fract(where * spread) - 1.0)) * (notes - 1.0);
    float i = floor(x);
    float f = x - i;
    if (kind < 0.5 || kind > 1.5) return mix(at(i), at(i + 1.0), f);
    vec4 w = vec4((1.0 - f) * (1.0 - f) * (1.0 - f), 3.0 * f * f * f - 6.0 * f * f + 4.0, -3.0 * f * f * f + 3.0 * f * f + 3.0 * f + 1.0, f * f * f) / 6.0;
    return dot(w, vec4(at(abs(i - 1.0)), at(i), at(i + 1.0), at(notes - 1.0 - abs(notes - 3.0 - i))));
}

float onBump(float where, float many) {
    if (many < 0.5) return 0.55;
    float high = 0.5 + 0.5 * cos(ROUND * many * where);
    return high * high;
}

float loud(float where) {
    // The notes stay where they are on the screen while the shape turns below them. A kick pushes out the bumps.
    float push = mix(onBump(where, bumps.x), onBump(where, bumps.y), clamp(part, 0.0, 1.0));
    return min(1.15, 0.85 * note(where + turn / ROUND + shift) + 0.5 * punch * push);
}

void main() {
    float x = qt_MultiTexCoord0.x;
    float outer = 1.0 - qt_MultiTexCoord0.y;
    vec2 point, way;
    float column = 0.0, across = 0.0, along, len = 0.0, level = 0.0, where = x;

    bool bars = kind < 0.5 || kind > 2.5;
    if (bars) {
        column = floor(x * (2.0 * count - 1.0) + 0.5);
        float bar = floor(column * 0.5);
        across = ((column - 2.0 * bar) * 2.0 - 1.0) * (thick + 1.0 + glow);
        where = corner < -1.5 ? (bar + 0.5) / count : bar / count;
    }

    bool line = kind > 1.5 && kind < 2.5;
    if (corner < -1.5) {
        point = vec2((where * 2.0 - 1.0) * radius, 0.0);
        way = vec2(0.0, -1.0);
    } else if (corner >= 0.0) {
        onTile(line ? fract(x + 0.75) : fract(where), point, way);
    } else if (line) {
        onCookie((x - 0.25) * ROUND - turn, point, way);        // a line starts at the top, however the shape is turned
    } else {
        float angle = where * ROUND;
        for (int i = 0; i < 4; i++) angle = where * ROUND - mix(stretch(forms.xy, angle), stretch(forms.zw, angle), part);
        onCookie(angle, point, way);
    }

    float lift = gap;
    if (!line) level = loud(where);

    if (kind < 0.5) {
        len = 2.0 * thick + reach * level;
        along = mix(-1.0 - glow, len + 1.0 + glow, outer);
    } else if (kind < 1.5) {
        len = reach * level;
        along = mix(corner < -1.5 ? 0.0 : -gap - radius * 0.08, len + 1.0, outer);      // from below the cover
    } else if (line) {
        len = ROUND * radius;
        along = mix(-thick - 1.0, thick + 1.0, outer);
    } else {
        len = 2.0 * thick;
        along = mix(-1.0, len + 1.0, outer);
        lift += reach * level + 3.5 * thick;
    }

    point += way * (lift + along) + vec2(-way.y, way.x) * across;
    point = vec2(point.x * cos(turn) - point.y * sin(turn), point.x * sin(turn) + point.y * cos(turn));
    spot = vec4(column, across, along, len);
    share = vec2(where, level);
    if (line) share.x = x;

    gl_Position = qt_Matrix * vec4(middle + point, 0.0, 1.0);
}
