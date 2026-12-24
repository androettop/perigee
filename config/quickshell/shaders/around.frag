#version 440
// The flat fill of the screenshots: the color that is most repeated just outside what is covered, which is never read.
// Compile with tools/shaders.sh
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(binding = 1) uniform sampler2D source;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 screen; // everything in logical pixels
    vec4 area; // the screenshot: left, top, right, bottom
    vec4 hidden; // what is covered
};

const float GAP = 3.0; // far enough for the texture filter not to touch what is covered
const int EACH = 24;

void main() {
    vec3 colors[4 * EACH];
    int count = 0;
    for (int side = 0; side < 4; side++)
        for (int i = 0; i < EACH; i++) {
            float t = (float(i) + 0.5) / float(EACH);
            vec2 p = side == 0 ? vec2(hidden.x - GAP, mix(hidden.y, hidden.w, t)) : side == 1 ? vec2(hidden.z + GAP, mix(hidden.y, hidden.w, t))
                : side == 2 ? vec2(mix(hidden.x, hidden.z, t), hidden.y - GAP) : vec2(mix(hidden.x, hidden.z, t), hidden.w + GAP);
            if (p.x < area.x || p.y < area.y || p.x > area.z || p.y > area.w)
                continue; // the screenshot ends there
            colors[count++] = textureLod(source, p / screen, 0.0).rgb;
        }
    vec3 best = vec3(0.35);
    int most = 0;
    for (int i = 0; i < count; i++) {
        vec3 sum = vec3(0.0);
        int alike = 0;
        for (int j = 0; j < count; j++)
            if (distance(colors[i], colors[j]) < 0.04) {
                sum += colors[j];
                alike++;
            }
        if (alike > most) {
            most = alike;
            best = sum / float(alike);
        }
    }
    fragColor = vec4(best, 1.0);
}
