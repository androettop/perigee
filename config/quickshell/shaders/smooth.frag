#version 440
// Second step of the blur of the screenshots: joins the averages with a curve close to a gaussian, or leaves them as squares. Compile with tools/shaders.sh
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(binding = 1) uniform sampler2D source;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 cells;
    float squares; // 1 to leave them
};

vec4 weights(float t) {
    float u = 1.0 - t;
    return vec4(u * u * u, 3.0 * t * t * t - 6.0 * t * t + 4.0, 3.0 * u * u * u - 6.0 * u * u + 4.0, t * t * t) / 6.0;
}

void main() {
    if (squares > 0.5) {
        fragColor = vec4(textureLod(source, (floor(qt_TexCoord0 * cells) + 0.5) / cells, 0.0).rgb, 1.0) * qt_Opacity;
        return;
    }
    vec2 p = qt_TexCoord0 * cells - 0.5, i = floor(p);
    vec4 x = weights(p.x - i.x), y = weights(p.y - i.y);
    vec3 sum = vec3(0.0);
    for (int a = 0; a < 4; a++)
        for (int b = 0; b < 4; b++)
            sum += x[a] * y[b] * textureLod(source, (clamp(i + vec2(a - 1, b - 1), vec2(0.0), cells - 1.0) + 0.5) / cells, 0.0).rgb;
    fragColor = vec4(sum, 1.0) * qt_Opacity;
}
