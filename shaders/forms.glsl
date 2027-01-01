// The outline of Cookie.qml: how far it is from the middle at an angle, 1 at the tip of a bump, and how
// fast that changes. forms holds bumps and depth of the old and the new form, part how far the change is.
float outlineAt(vec4 forms, float part, float angle, out float slope) {
    vec2 a = forms.xy;
    vec2 b = forms.zw;
    slope = mix(-a.y * a.x * sin(a.x * angle) / (1.0 + abs(a.y)), -b.y * b.x * sin(b.x * angle) / (1.0 + abs(b.y)), part);
    return mix((1.0 + a.y * cos(a.x * angle)) / (1.0 + abs(a.y)), (1.0 + b.y * cos(b.x * angle)) / (1.0 + abs(b.y)), part);
}
