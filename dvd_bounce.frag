// glslViewer wrapper for dvd_bounce.glsl
// Usage: glslViewer dvd_bounce.frag

#ifdef GL_ES
precision mediump float;
#endif

uniform float u_time;
uniform vec2 u_resolution;

#define iTime u_time
#define iResolution vec3(u_resolution, 1.0)

// Uncomment for permanent glossy mode:
// #define GLOSSY_ALWAYS

#include "dvd_bounce.glsl"

void main() {
    mainImage(gl_FragColor, gl_FragCoord.xy);
}
