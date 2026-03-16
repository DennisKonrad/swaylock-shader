// NixOS Flake DVD Bounce Screensaver
// For use with shaderbg + swaylock-plugin
//
// Usage:
//   shaderbg '*' dvd_bounce.glsl
//   swaylock-plugin --command 'shaderbg "*" dvd_bounce.glsl'
//
// For testing with glslViewer, use dvd_bounce.frag instead.

// ============================================================
// Helpers
// ============================================================

mat2 rot(float a) {
    float s = sin(a), c = cos(a);
    return mat2(c, -s, s, c);
}

// ============================================================
// NixOS Flake Logo SDF
// ============================================================

float sdPolygon9(vec2 p, vec2[9] v) {
    float d = dot(p - v[0], p - v[0]);
    float s = 1.0;
    for (int i = 0, j = 8; i < 9; j = i, i++) {
        vec2 e = v[j] - v[i];
        vec2 w = p - v[i];
        vec2 b = w - e * clamp(dot(w, e) / dot(e, e), 0.0, 1.0);
        d = min(d, dot(b, b));
        bvec3 cond = bvec3(p.y >= v[i].y, p.y < v[j].y, e.x * w.y > e.y * w.x);
        if (all(cond) || all(not(cond))) s *= -1.0;
    }
    return s * sqrt(d);
}

float nixLambda(vec2 p) {
    vec2 c = vec2(407.3, -715.8);
    float k = 1.0 / 155.0;
    vec2 v[9];
    v[0] = (vec2(309.549, -710.388) - c) * vec2(k, -k);
    v[1] = (vec2(431.746, -498.713) - c) * vec2(k, -k);
    v[2] = (vec2(375.589, -498.186) - c) * vec2(k, -k);
    v[3] = (vec2(342.965, -555.055) - c) * vec2(k, -k);
    v[4] = (vec2(310.109, -498.490) - c) * vec2(k, -k);
    v[5] = (vec2(282.207, -498.501) - c) * vec2(k, -k);
    v[6] = (vec2(267.916, -523.191) - c) * vec2(k, -k);
    v[7] = (vec2(314.726, -603.681) - c) * vec2(k, -k);
    v[8] = (vec2(281.497, -661.507) - c) * vec2(k, -k);
    return sdPolygon9(p, v);
}

float nixArm(vec2 p, int idx) {
    float angle = float(idx) * 3.14159265 / 3.0;
    return nixLambda(rot(angle) * p);
}

// ============================================================
// DVD Bounce
// ============================================================

// NixOS official colors: light #7EBAE4, dark #5277C3
#define COLOR_LIGHT vec3(0.494, 0.729, 0.894)
#define COLOR_DARK  vec3(0.322, 0.467, 0.765)

void mainImage(out vec4 fragColor, in vec2 fragCoord) {
    vec2 uv = fragCoord / iResolution.xy;
    float aspect = iResolution.x / iResolution.y;
    vec2 coords = vec2(uv.x * aspect, uv.y);

    // Logo scale and exact bounding box (SDF extents: 1.62 x 1.41)
    float logoScale = 0.11;
    float halfW = logoScale * 1.62;
    float halfH = logoScale * 1.41;

    float minX = halfW, maxX = aspect - halfW;
    float minY = halfH, maxY = 1.0 - halfH;

    // 25% faster than before
    vec2 speed = vec2(0.1875, 0.12875);
    float rangeX = maxX - minX;
    float rangeY = maxY - minY;

    // Start in center, fly off in a pseudo-random direction.
    // Triangle wave = 0.5 (center) at t = 0.5 (rising) or t = 1.5 (falling).
    // Pick one per axis based on resolution hash → 4 possible directions.
    float dirX = step(0.5, fract(iResolution.x * 0.00173 + iResolution.y * 0.00791));
    float dirY = step(0.5, fract(iResolution.x * 0.00537 + iResolution.y * 0.00319));
    float seedX = 0.5 + dirX; // 0.5 (rising = right) or 1.5 (falling = left)
    float seedY = 0.5 + dirY; // 0.5 (rising = up)    or 1.5 (falling = down)

    // Triangle wave bounce (position uses seed + resolution-dependent range)
    float tX = iTime * speed.x / rangeX + seedX;
    float tY = iTime * speed.y / rangeY + seedY;
    float px = abs(mod(tX, 2.0) - 1.0);
    float py = abs(mod(tY, 2.0) - 1.0);
    vec2 logoCenter = vec2(mix(minX, maxX, px), mix(minY, maxY, py));

    // Color shift: count actual bounces (wall hits) per axis.
    // Subtract seed so shift starts at 0.
    float shift = floor(tX) - floor(seedX) + floor(tY) - floor(seedY);

    // Transform pixel into logo SDF space
    vec2 p = (coords - logoCenter) / logoScale;
    float aa = 2.0 / iResolution.y / logoScale;

    // Painter's algorithm: back group first, front group on top.
    // Arm i is "dark" when (i + shift) is even, "light" when odd.
    // Dark arms rendered first (back), light arms on top (front).
    //
    // Even/odd test: fract(x / 2.0) < 0.25 means even (robust for integers)

    vec3 col = vec3(0.0);

    // Back layer (dark arms)
    for (int i = 0; i < 6; i++) {
        float idx = float(i) + shift;
        bool even = fract(idx * 0.5) < 0.25;
        if (!even) continue;
        float d = nixArm(p, i);
        float a = 1.0 - smoothstep(-aa, aa, d);
        col = mix(col, COLOR_DARK, a);
    }

    // Front layer (light arms, drawn on top)
    for (int i = 0; i < 6; i++) {
        float idx = float(i) + shift;
        bool even = fract(idx * 0.5) < 0.25;
        if (even) continue;
        float d = nixArm(p, i);
        float a = 1.0 - smoothstep(-aa, aa, d);
        col = mix(col, COLOR_LIGHT, a);
    }

    fragColor = vec4(col, 1.0);
}
