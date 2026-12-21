#version 440
// Dithers an image in the same two styles as the bundled wallpapers. Compile with tools/shaders.sh
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(binding = 1) uniform sampler2D source;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float dotSize; // in pixels
    float contrast;
    float levels;
    float mode; // 1 one color, 2 multicolor
    float strength;
    vec2 size;
    vec4 color;
    vec4 base;
    float dots; // 0 pixels, 1 dots
};

float bayer(ivec2 p) {
    int v = 0;
    for (int i = 0; i < 3; i++) {
        int x = (p.x >> i) & 1, y = (p.y >> i) & 1;
        v |= ((x ^ y) * 2 + y) << (2 * (2 - i));
    }
    return (float(v) + 0.5) / 64.0;
}

vec3 sampleAt(vec2 c, vec2 q) {
    vec3 t = (texture(source, c + q).rgb + texture(source, c - q).rgb
        + texture(source, c + vec2(q.x, -q.y)).rgb + texture(source, c + vec2(-q.x, q.y)).rgb) * 0.25;
    return clamp((t - 0.5) * contrast + 0.5, 0.0, 1.0);
}

void main() {
    // A dot needs a few pixels to look round.
    float cellSize = dots > 0.5 ? dotSize + 2.0 : dotSize;
    vec2 pixel = qt_TexCoord0 * size;
    ivec2 cell = ivec2(floor(pixel / cellSize));
    vec2 cellStep = cellSize / size;
    vec3 t = sampleAt((vec2(cell) + 0.5) * cellStep, cellStep * 0.25);
    float l = dot(t, vec3(0.2126, 0.7152, 0.0722));
    float u = bayer(cell & 7);
    float n = levels - 1.0;
    vec3 ink = mode < 1.5 ? color.rgb : floor(t * n + u) / n;
    float cover;
    if (dots > 0.5) {
        // Bigger where it is brighter; the curve keeps it as bright as the pixels.
        float radius = l > 0.02 ? cellSize * 0.5 * (0.18 + 0.82 * sqrt(pow(l, 0.58))) : 0.0;
        cover = clamp(radius - length(pixel - (vec2(cell) + 0.5) * cellSize) + 0.5, 0.0, 1.0);
        if (mode < 1.5)
            cover *= step(0.5 * u, l);
    } else
        cover = mode < 1.5 ? step(u, l) : 1.0;
    fragColor = vec4(mix(base.rgb, ink, cover) * strength, 1.0) * qt_Opacity;
}
