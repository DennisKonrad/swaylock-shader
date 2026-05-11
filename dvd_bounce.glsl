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

float hash11(float p) {
    p = fract(p * 0.1031);
    p *= p + 33.33;
    p *= p + p;
    return fract(p);
}

float hash21(vec2 p) {
    vec3 p3 = fract(vec3(p.xyx) * 0.1031);
    p3 += dot(p3, p3.yzx + 33.33);
    return fract((p3.x + p3.y) * p3.z);
}

vec3 hsvToRgb(float h, float s, float v) {
    vec3 c = clamp(abs(mod(h * 6.0 + vec3(0.0, 4.0, 2.0), 6.0) - 3.0) - 1.0, 0.0, 1.0);
    return v * mix(vec3(1.0), c, s);
}

vec2 bezier(float t, vec2 p0, vec2 p1, vec2 p2) {
    float u = 1.0 - t;
    return u * u * p0 + 2.0 * u * t * p1 + t * t * p2;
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
// Fireworks effect (opt-in via FIREWORKS_ENABLED)
// ============================================================

#ifdef FIREWORKS_ENABLED
#define FW_NUM_ROCKETS   4
#define FW_TOTAL_TIME    4.5
#define FW_LAUNCH_TIME   1.2
#define FW_EXPLODE_TIME  2.0
#define FW_STAGGER       0.35
#define FW_NUM_PARTICLES 24

vec3 fireworks(vec2 coords, float aspect, float cornerAge, float cornerSeed) {
    if (cornerAge > FW_TOTAL_TIME || cornerAge > 998.0) return vec3(0.0);

    vec3 col = vec3(0.0);

    for (int i = 0; i < FW_NUM_ROCKETS; i++) {
        float rSeed = cornerSeed + float(i) * 7.13;
        float localTime = cornerAge - float(i) * FW_STAGGER;
        if (localTime < 0.0) continue;
        if (localTime > FW_LAUNCH_TIME + FW_EXPLODE_TIME) continue;

        // Per-rocket random parameters
        float launchX  = mix(0.15 * aspect, 0.85 * aspect, hash11(rSeed));
        float apexY    = mix(0.55, 0.85, hash11(rSeed + 1.0));
        float curveDir = (hash11(rSeed + 2.0) - 0.5) * 0.16 * aspect;
        float hue      = hash11(rSeed + 3.0);

        // Bezier control points: bottom → curved midpoint → apex
        vec2 p0 = vec2(launchX, 0.0);
        vec2 p1 = vec2(launchX + curveDir, apexY * 0.5);
        vec2 p2 = vec2(launchX + curveDir * 0.3, apexY);

        // --- Launch phase ---
        if (localTime < FW_LAUNCH_TIME) {
            float rocketT = localTime / FW_LAUNCH_TIME;
            vec2 headPos = bezier(rocketT, p0, p1, p2);

            // Early-out: skip trail if pixel is far from the rocket path
            float headDist2 = dot(coords - headPos, coords - headPos);
            if (headDist2 < 0.25) {
                // Trail: 8 sample points along the curve behind the head
                float trailLen = 0.3;
                for (int s = 0; s < 8; s++) {
                    float st = rocketT - trailLen * float(s) / 7.0;
                    if (st < 0.0) break;
                    vec2 trailPt = bezier(st, p0, p1, p2);
                    float d = length(coords - trailPt);
                    float fade = 1.0 - float(s) / 7.0;
                    float width = mix(0.004, 0.002, float(s) / 7.0);
                    vec3 trailCol = mix(
                        vec3(1.0, 0.95, 0.8),
                        vec3(1.0, 0.6, 0.2),
                        float(s) / 7.0
                    );
                    col += trailCol * fade * smoothstep(width, 0.0, d) * 0.5;
                }
            }

            // Bright rocket head (use squared distance, no sqrt needed)
            col += vec3(1.0, 0.95, 0.85) * exp(-headDist2 * 8000.0);
        }

        // --- Explosion phase ---
        float explodeT = localTime - FW_LAUNCH_TIME;
        if (explodeT > 0.0 && explodeT < FW_EXPLODE_TIME) {
            vec2 apexPos = p2;

            // Early-out: max particle travel distance ~0.5, skip if too far
            float apexDist2 = dot(coords - apexPos, coords - apexPos);
            if (apexDist2 > 1.0) continue;

            float explodeFade = 1.0 - explodeT / FW_EXPLODE_TIME;
            explodeFade *= explodeFade; // quadratic: bright burst, long tail

            // Precompute rocket base color (avoid hsvToRgb per particle)
            vec3 baseCol = hsvToRgb(hue, 0.7, 1.0);

            for (int j = 0; j < FW_NUM_PARTICLES; j++) {
                float pSeed = rSeed + float(j) * 3.17;

                // Hash-based unit direction (avoids cos/sin)
                float h1 = hash21(vec2(pSeed, 0.0));
                float h2 = hash21(vec2(pSeed, 1.0));
                vec2 dir = normalize(vec2(h1 - 0.5, h2 - 0.5));
                float spd = mix(0.15, 0.40, h2);

                vec2 vel = dir * spd;
                vec2 particlePos = apexPos + vel * explodeT
                                   + vec2(0.0, -0.125 * explodeT * explodeT);

                // Squared distance (no sqrt needed for Gaussian falloff)
                vec2 delta = coords - particlePos;
                float d2 = dot(delta, delta);
                if (d2 > 0.003) continue; // early-out: beyond visible radius
                float spark = exp(-d2 * 15000.0) * explodeFade;

                // Slight color variation per particle via mix
                float hueShift = (hash21(vec2(pSeed, 2.0)) - 0.5) * 0.3;
                vec3 sparkCol = baseCol + hueShift * vec3(-0.2, 0.1, 0.3);
                col += sparkCol * spark;
            }
        }
    }

    return col;
}
#endif

// ============================================================
// DVD Bounce
// ============================================================

// NixOS official colors: light #7EBAE4, dark #5277C3
#define COLOR_LIGHT vec3(0.494, 0.729, 0.894)
#define COLOR_DARK  vec3(0.322, 0.467, 0.765)

// Corner detection threshold (triangle-wave units).
// Controls how close both axes must be to a wall simultaneously.
#define CORNER_EPSILON 0.03
// Duration of glossy effect after corner hit (seconds)
#define GLOSSY_DURATION 30.0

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
    // RANDOM_SEED (injected by lock.sh) provides per-session randomness.
    // Falls back to resolution-based hash when not defined.
#ifdef RANDOM_SEED
    float dirX = step(0.5, fract(RANDOM_SEED * 7.919 + iResolution.x * 0.00173));
    float dirY = step(0.5, fract(RANDOM_SEED * 13.337 + iResolution.y * 0.00319));
#else
    float dirX = step(0.5, fract(iResolution.x * 0.00173 + iResolution.y * 0.00791));
    float dirY = step(0.5, fract(iResolution.x * 0.00537 + iResolution.y * 0.00319));
#endif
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

    // ============================================================
    // Corner-hit detection (stateless)
    // ============================================================
    // Bounces occur at integer values of tX/tY. A corner hit is when
    // both axes hit a wall simultaneously. We search backwards through
    // recent bounces (within GLOSSY_DURATION) to find the most recent
    // corner hit.

    float cornerAge = 999.0;
    float cornerSeed = 0.0;

    // How many bounces to check per axis (covers GLOSSY_DURATION window)
    // X-bounces per second: speed.x / rangeX, so in 30s: ~30 * speed.x / rangeX
    // With typical values this is ~5-8 bounces, cap at 12 for safety.
    float floorTX = floor(tX);
    float floorTY = floor(tY);

    // Check recent X-bounces: at each, was Y near a wall?
    for (int k = 0; k < 12; k++) {
        float intX = floorTX - float(k);
        float age = (tX - intX) * rangeX / speed.x;
        if (age > GLOSSY_DURATION) break;
        float iTimeAtX = (intX - seedX) * rangeX / speed.x;
        if (iTimeAtX < 0.0) break;
        float tYatX = iTimeAtX * speed.y / rangeY + seedY;
        float pyAtX = abs(mod(tYatX, 2.0) - 1.0);
        if (min(pyAtX, 1.0 - pyAtX) < CORNER_EPSILON) {
            if (age < cornerAge) {
                cornerAge = age;
                cornerSeed = intX * 3.7 + 1.0;
            }
            break;
        }
    }

    // Check recent Y-bounces: at each, was X near a wall?
    for (int k = 0; k < 12; k++) {
        float intY = floorTY - float(k);
        float age = (tY - intY) * rangeY / speed.y;
        if (age > GLOSSY_DURATION) break;
        float iTimeAtY = (intY - seedY) * rangeY / speed.y;
        if (iTimeAtY < 0.0) break;
        float tXatY = iTimeAtY * speed.x / rangeX + seedX;
        float pxAtY = abs(mod(tXatY, 2.0) - 1.0);
        if (min(pxAtY, 1.0 - pxAtY) < CORNER_EPSILON) {
            if (age < cornerAge) {
                cornerAge = age;
                cornerSeed = intY * 5.3 + 2.0;
            }
            break;
        }
    }

    // Fade: 1s fade-in, then slowly fades out over GLOSSY_DURATION
    float cornerFade = clamp(1.0 - cornerAge / GLOSSY_DURATION, 0.0, 1.0);
    float fadeInRamp = smoothstep(0.0, 1.0, cornerAge); // 0→1 over first second
    // Slow pulse on glow intensity (~3s period, oscillates between 0.5 and 1.0)
    float pulse = 0.75 + 0.25 * sin(cornerAge * 2.1);
    float easedFade = smoothstep(0.0, 1.0, cornerFade) * fadeInRamp * pulse;
    // Periodic sweep within the glossy window (8s cycle, same as GLOSSY_ALWAYS)
    float sweepCycle = mod(cornerAge, 8.0);
    float sweepFadeIn = smoothstep(0.0, 1.0, sweepCycle);
    float sweepFadeOut = 1.0 - smoothstep(1.1, 2.1, sweepCycle);
    float sweepIntensity = easedFade * sweepFadeIn * sweepFadeOut;
    float sweepPhase = clamp(sweepCycle / 1.5, 0.0, 1.0);

#ifdef GLOSSY_ALWAYS
    // Glow always on, sweep every 8 seconds (1.5s sweep, 6.5s pause)
    // with 0.4s fade-in and 0.4s fade-out transitions
    float cycle = mod(iTime, 8.0);
    cornerFade = 1.0;
    float glPulse = 0.75 + 0.25 * sin(iTime * 2.1);
    float fadeIn = smoothstep(0.0, 1.0, cycle);
    float fadeOut = 1.0 - smoothstep(1.1, 2.1, cycle);
    easedFade = fadeIn * fadeOut * glPulse;
    sweepIntensity = easedFade;
    sweepPhase = clamp(cycle / 1.5, 0.0, 1.0);
#endif

    // Transform pixel into logo SDF space
    vec2 p = (coords - logoCenter) / logoScale;
    float aa = 2.0 / iResolution.y / logoScale;

    // Painter's algorithm: back group first, front group on top.
    // Arm i is "dark" when (i + shift) is even, "light" when odd.
    // Dark arms rendered first (back), light arms on top (front).
    //
    // Even/odd test: fract(x / 2.0) < 0.25 means even (robust for integers)

    vec3 col = vec3(0.0);
    float logoMask = 0.0;  // tracks if pixel is inside any arm
    float minDist = 999.0; // closest SDF distance (for glow)

    // Back layer (dark arms)
    for (int i = 0; i < 6; i++) {
        float idx = float(i) + shift;
        bool even = fract(idx * 0.5) < 0.25;
        if (!even) continue;
        float d = nixArm(p, i);
        minDist = min(minDist, d);
        float a = 1.0 - smoothstep(-aa, aa, d);
        col = mix(col, COLOR_DARK, a);
        logoMask = max(logoMask, a);
    }

    // Front layer (light arms, drawn on top)
    for (int i = 0; i < 6; i++) {
        float idx = float(i) + shift;
        bool even = fract(idx * 0.5) < 0.25;
        if (even) continue;
        float d = nixArm(p, i);
        minDist = min(minDist, d);
        float a = 1.0 - smoothstep(-aa, aa, d);
        col = mix(col, COLOR_LIGHT, a);
        logoMask = max(logoMask, a);
    }

    // ============================================================
    // Glossy effect (active when easedFade > 0)
    // ============================================================
    if (easedFade > 0.001) {
        // Outer glow: soft halo around logo edges
        float glowDist = max(minDist, 0.0);
        float glow = exp(-glowDist * 12.0) * easedFade * 0.5;
        col += vec3(0.7, 0.85, 1.0) * glow;

        // Specular sweep: diagonal highlight across logo
        if (logoMask > 0.01) {
            // Sweep line moves diagonally across logo space
            float sweepPos = mix(-2.5, 2.5, sweepPhase);
            float sweepDist = (p.x + p.y) * 0.707 - sweepPos;
            float sweep = exp(-sweepDist * sweepDist * 40.0);

            // Iridescent tint at sweep edges (cosine palette)
            float t = sweepDist * 2.0 + 0.5;
            vec3 iridescent = 0.5 + 0.5 * cos(6.283 * (t + vec3(0.0, 0.33, 0.67)));

            // Blend white core with rainbow edges
            vec3 sweepCol = mix(vec3(1.0), iridescent, 0.3);
            col += sweepCol * sweep * sweepIntensity * logoMask * 0.8;
        }
    }

#ifdef FIREWORKS_ENABLED
    col += fireworks(coords, aspect, cornerAge, cornerSeed);
#endif

    fragColor = vec4(col, 1.0);
}
