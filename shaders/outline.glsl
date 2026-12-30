// Shared by outline.vert and outline.frag: everything OutlineEffect.qml sets, in pixels unless noted
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float kind;         // 0 bars, 1 wave, 2 line, 3 dots over the bars
    float count;        // number of bars
    float part;         // how far the shape has changed from the old form to the new one, 0 to 1
    vec4 forms;         // bumps and depth of the old form, bumps and depth of the new one
    vec2 bumps;         // on how many bumps of the old and the new form a kick shows
    vec2 middle;        // of the shape, or of a straight base line
    float radius;       // from the middle to the tip of a bump, to the side of a tile, or to the end of the base line
    float corner;       // corner radius of a tile, -1 for a round shape, -2 for a straight line
    float turn;         // radians
    float gap;          // between the outline and the drawing
    float thick;        // half the width of a bar or a line
    float reach;        // length of the loudest bar
    float progress;     // of a line, 0 to 1
    float dim;          // opacity of a silent bar, or of the line's track
    float notes;        // number of levels
    float spread;       // how often the notes go up and down again along the whole outline
    float shift;        // where the lowest note is, as a part of the outline
    float punch;        // the kick right now, 0 to 1
    float glow;         // how far the light around a bar reaches
    float edge;         // part of the width over which a straight drawing fades out at its ends
    vec4 tint;
    vec4 tip;
    mat4 levels0;
    mat4 levels1;
};
