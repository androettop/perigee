#version 440
// First step of the blur of the screenshots: each pixel is the average of a square of what is covered, a little lighter
// or darker at random, and that is all that is left of it. With big squares it is too little to recover a text, or to tell
// which one it was by trying many; the small ones of the pixelated style keep more. Compile with tools/shaders.sh
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(binding = 1) uniform sampler2D source;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float seed;
    vec2 cells;
    vec4 hidden; // what is covered: left, top, width, height, from 0 to 1 of the source
};

float random(vec2 p) {
    vec3 q = fract(vec3(p.xyx) * 0.1031 + seed);
    q += dot(q, q.yzx + 33.33);
    return fract((q.x + q.y) * q.z);
}

void main() {
    vec2 cell = floor(qt_TexCoord0 * cells);
    vec3 sum = vec3(0.0);
    for (int i = 0; i < 32; i++)
        for (int j = 0; j < 32; j++)
            sum += textureLod(source, hidden.xy + hidden.zw * (cell + (vec2(i, j) + 0.5) / 32.0) / cells, 0.0).rgb;
    fragColor = vec4(clamp(sum / 1024.0 + (random(cell) - 0.5) * 0.12, 0.0, 1.0), 1.0);
}
