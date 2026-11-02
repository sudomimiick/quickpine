// The interactive wallpaper (Quickshell desktop, GPL-3.0): the view swings
// round the subject with the cursor. Far things move with the camera, things
// nearer than the subject a little against it, and the subject itself barely
// at all, as in NextKde's spatial wallpaper (GPL-3.0), whose 3D model
// scripts/depth.py follows. This shader is written anew and stays 2D: one
// pass, light enough for integrated GPUs.
//
//   layers.r  how the backdrop moves: -1 … 1 (stored as 0 … 1; 1 = the most,
//             with the camera; below 0 = against it)
//   layers.g  the same for the subject, smooth so it moves as one piece
//   layers.b  the subject (soft at the edges: hair); 0 for flat pictures
//   backdrop  the picture with the subject painted out (the picture itself
//             for flat pictures)
//
// The backdrop looks along the motion for the nearest surface that lands on
// this pixel, so near things cover far ones as they pass, edges stay sharp
// and nothing stretches like rubber. The subject goes over it; in its soft
// edge the backdrop is taken back out of the picture, so a strand of hair
// carries only its own colour, and at rest the result is exactly the picture.
//
// Build: scripts/build-shaders.sh (qt6-shadertools) → depth.frag.qsb

#version 440

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 offset;    // how far motion 1 moves, as a share of the screen (x, y)
    vec2 travel;    // the subject's own small move (against the camera), same units
    vec2 crop;      // the share of the picture the screen shows, per axis (it's cropped to fill)
    float zoom;     // ≥ 1: enlarged a little, so moving never reaches the picture's edge
    float layered;  // 1 with a subject and a backdrop, 0 for flat pictures
    float nearest;  // the backdrop's lowest motion: where the search starts
} ubuf;

layout(binding = 1) uniform sampler2D picture;
layout(binding = 2) uniform sampler2D backdrop;
layout(binding = 3) uniform sampler2D layers;

const int STEPS = 14;

void main()
{
    vec2 scale = ubuf.crop / ubuf.zoom;
    vec2 uv = vec2(0.5) + (qt_TexCoord0 - vec2(0.5)) * scale;
    vec2 shift = ubuf.offset * scale;
    const vec2 lo = vec2(0.001);
    const vec2 hi = vec2(0.999);

    // behind: a point u of the backdrop shows up at u + shift * motion(u).
    // Walk the motion from the nearest the backdrop has to the farthest; the
    // first point that reaches this pixel covers everything behind it. (Every
    // step reads the texture, found or not, so all pixels run alike.)
    float m0 = ubuf.nearest;
    float dm = (1.0 - m0) / float(STEPS);
    float prevM = m0;
    float prevF = -1e-5;
    float done = 0.0;
    vec2 hit = clamp(uv - shift, lo, hi);
    for (int i = 0; i <= STEPS; ++i) {
        float m = m0 + dm * float(i);
        vec2 u = clamp(uv - shift * m, lo, hi);
        float f = m - (texture(layers, u).r * 2.0 - 1.0); // ≥ 0: reached the surface
        if (done < 0.5 && f >= 0.0) {
            float t = clamp(prevF / min(prevF - f, -1e-5), 0.0, 1.0);
            hit = clamp(uv - shift * mix(prevM, m, t), lo, hi);
            done = 1.0;
        }
        prevM = m;
        prevF = f;
    }
    vec4 behind = texture(backdrop, hit);

    // front: the subject, by its own smooth motion and small move
    vec2 p = clamp(uv - shift * (texture(layers, uv).g * 2.0 - 1.0) - ubuf.travel * scale, lo, hi);
    float near = texture(layers, p).b * ubuf.layered;
    vec4 seen = texture(picture, p);
    vec4 under = texture(backdrop, p);
    float a = max(near, 0.04);
    vec4 front = clamp((seen - (1.0 - a) * under) / a, 0.0, 1.0);

    fragColor = mix(behind, front, near) * ubuf.qt_Opacity;
}
