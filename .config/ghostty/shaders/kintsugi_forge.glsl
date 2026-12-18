// kintsugi_forge.glsl (v2) — Refined Molten-Gold Kintsugi Lacquer Shader
//   - Typing: Cooling hairline molten-gold baseline seam (white-hot -> gold -> bronze)
//   - Enter / Jumps: Molten-gold horizontal anvil streak (anamorphic gold flash)
//   - Backspace: Clean single molten-gold forge rift + 3 rising gold-leaf embers (no messy branches)
//   - Focus: Razor-thin molten-gold calligraphic corner brackets

float hash12(vec2 p) {
    vec3 p3 = fract(vec3(p.xyx) * 0.1031);
    p3 += dot(p3, p3.yzx + 33.33);
    return fract((p3.x + p3.y) * p3.z);
}

float sdSegment(vec2 p, vec2 a, vec2 b) {
    vec2 pa = p - a;
    vec2 ba = b - a;
    float h = clamp(dot(pa, ba) / max(dot(ba, ba), 1e-6), 0.0, 1.0);
    return length(pa - ba * h);
}

vec3 kintsugiColor(float heat) {
    vec3 bronze = vec3(0.58, 0.34, 0.11);
    vec3 gold   = vec3(0.95, 0.77, 0.36);
    vec3 white  = vec3(1.00, 0.97, 0.89);
    vec3 c = mix(bronze, gold, smoothstep(0.0, 0.55, heat));
    return mix(c, white, smoothstep(0.55, 1.0, heat));
}

void mainImage(out vec4 fragColor, in vec2 fragCoord) {
    vec2 uv = fragCoord / iResolution.xy;
    vec4 tex = texture(iChannel0, uv);
    vec3 effectRgb = vec3(0.0);
    float effectAlpha = 0.0;

    // 1. Focus Ignition: Molten-gold corner brackets
    float focusAge = iTime - iTimeFocus;
    if (iFocus != 0 && focusAge >= 0.0 && focusAge < 0.50) {
        float ft = focusAge / 0.50;
        float heat = pow(1.0 - ft, 1.4);
        float arm = min(iResolution.x, iResolution.y) * 0.065 * (0.4 + 0.6 * min(ft * 3.5, 1.0));
        float margin = 6.0;

        vec2 tl = vec2(margin, iResolution.y - margin);
        vec2 br = vec2(iResolution.x - margin, margin);
        float d1 = min(sdSegment(fragCoord, tl, tl + vec2(arm, 0.0)),
                       sdSegment(fragCoord, tl, tl - vec2(0.0, arm)));
        float d2 = min(sdSegment(fragCoord, br, br - vec2(arm, 0.0)),
                       sdSegment(fragCoord, br, br + vec2(0.0, arm)));
        float dCorner = min(d1, d2);

        if (dCorner < 12.0) {
            float core  = exp(-dCorner * 1.65);
            float bloom = exp(-dCorner * 0.35) * 0.25 * smoothstep(12.0, 2.0, dCorner);
            float a = (core * 0.88 + bloom) * heat;
            effectRgb += kintsugiColor(heat) * a;
            effectAlpha = max(effectAlpha, a);
        }
    }

    // 2. Cursor Kinetic Forge Effects
    float elapsed = iTime - iTimeCursorChange;
    if (iCursorVisible != 0 && elapsed >= 0.0 && elapsed <= 0.30) {
        vec4 cur = iCurrentCursor;
        vec4 prev = iPreviousCursor;
        float cellW = max(cur.z, cur.w * 0.42);
        float cellH = max(cur.w, 1.0);
        vec2 curCenter  = vec2(cur.x + cellW * 0.5, cur.y - cellH * 0.5);
        vec2 prevCenter = vec2(prev.x + max(prev.z, cellW) * 0.5, prev.y - max(prev.w, cellH) * 0.5);

        vec2 delta = cur.xy - prev.xy;
        float moveDist = length(curCenter - prevCenter);
        bool isBackspace = (-delta.x > 1.0) && (abs(delta.y) < cellH * 0.6);
        bool isLineJump  = abs(delta.y) >= cellH * 0.75;

        // 2a. Backspace: Clean Single Molten-Gold Rift + Rising Gold-Leaf Embers
        if (isBackspace && elapsed <= 0.28) {
            float t = clamp(elapsed / 0.28, 0.0, 1.0);
            float heat = pow(1.0 - t, 1.5);
            vec2 origin = mix(prevCenter, curCenter, 0.15);

            // Clean canted horizontal seam that opens fast and seals cleanly
            float seed = floor(iTimeCursorChange * 60.0);
            float tilt = (hash12(vec2(seed, 3.1)) - 0.5) * 0.28;
            vec2 dir = vec2(cos(tilt), sin(tilt));
            float halfLen = cellW * (1.25 + 0.65 * (1.0 - pow(1.0 - t, 3.0)));

            // Seam contracts from edges inward as it cools & seals
            float seal = 1.0 - smoothstep(0.45, 1.0, t) * 0.65;
            vec2 pA = origin - dir * halfLen * seal;
            vec2 pB = origin + dir * halfLen * seal;
            float dSeam = sdSegment(fragCoord, pA, pB);

            if (dSeam < 14.0) {
                float core  = exp(-dSeam * 1.95);
                float bloom = exp(-dSeam * 0.38) * 0.32 * smoothstep(14.0, 1.5, dSeam);
                // Crisp center ignition spark on first 0.08s
                float flash = exp(-length(fragCoord - origin) * 0.28) * pow(1.0 - min(t * 2.6, 1.0), 2.0) * 0.65;
                float a = (core * 0.92 + bloom) * heat + flash;
                effectRgb += kintsugiColor(clamp(heat + flash * 0.6, 0.0, 1.0)) * a;
                effectAlpha = max(effectAlpha, clamp(a, 0.0, 1.0));
            }

            // 3 delicate rising gold-leaf embers drifting upward from the sealed cell
            float ease = 1.0 - pow(1.0 - t, 2.2);
            for (int i = 0; i < 3; i++) {
                float fi = float(i);
                float hx = (hash12(vec2(seed, fi + 11.0)) - 0.5) * cellW * 1.4;
                float vy = cellH * (0.55 + 0.55 * hash12(vec2(fi + 2.0, seed)));
                float drift = sin(t * 7.0 + fi * 2.1) * 2.2;
                vec2 ePos = origin + vec2(hx + drift, vy * ease);
                float dE = length(fragCoord - ePos);
                if (dE < 5.0) {
                    float ea = exp(-dE * 2.1) * heat * 0.85;
                    effectRgb += kintsugiColor(clamp(heat * 1.15, 0.0, 1.0)) * ea;
                    effectAlpha = max(effectAlpha, ea);
                }
            }
        }
        // 2b. Typing: Cooling Molten-Gold Baseline Thread
        else if (!isBackspace && moveDist > 1.0 && elapsed <= 0.26) {
            float t = clamp(elapsed / 0.26, 0.0, 1.0);
            float heat = pow(1.0 - t, 1.45);
            float trail = clamp((1.0 - exp(-t * 4.8)) / (1.0 - exp(-4.8)), 0.0, 1.0);

            vec2 pA = vec2(prevCenter.x, prev.y - cellH * 0.92);
            vec2 pB = vec2(curCenter.x,  cur.y  - cellH * 0.92);
            vec2 pTail = mix(pA, pB, trail);

            float dLine = sdSegment(fragCoord, pTail, pB);
            if (dLine < 11.0) {
                vec2 ab = pB - pTail;
                float u = clamp(dot(fragCoord - pTail, ab) / max(dot(ab, ab), 1e-5), 0.0, 1.0);
                float core  = exp(-dLine * 1.8) * (0.25 + 0.75 * u);
                float sheen = exp(-dLine * 0.36) * 0.26 * u * smoothstep(11.0, 1.5, dLine);
                float a = (core * 0.88 + sheen) * heat;
                effectRgb += kintsugiColor(clamp(heat * (0.65 + 0.5 * u), 0.0, 1.0)) * a;
                effectAlpha = max(effectAlpha, a);
            }
        }

        // 2c. Enter / Line Jump: Molten-Gold Horizontal Anvil Streak
        if (isLineJump && elapsed <= 0.24) {
            float t = clamp(elapsed / 0.24, 0.0, 1.0);
            float heat = pow(1.0 - t, 1.8);
            float streakHalf = cellH * (3.8 + 2.4 * (1.0 - pow(1.0 - t, 3.0)));
            vec2 rel = fragCoord - curCenter;
            if (abs(rel.y) < 11.0 && abs(rel.x) < streakHalf) {
                float horiz = pow(1.0 - abs(rel.x) / streakHalf, 2.3);
                float vert  = exp(-abs(rel.y) * 1.45);
                float halo  = exp(-abs(rel.y) * 0.38) * 0.20 * smoothstep(11.0, 2.0, abs(rel.y));
                float a = (vert * 0.85 + halo) * horiz * heat;
                effectRgb += kintsugiColor(clamp(heat * 0.8 + vert * 0.4, 0.0, 1.0)) * a;
                effectAlpha = max(effectAlpha, a * 0.8);
            }
        }
    }

    if (effectAlpha > 0.001) {
        vec3 outRgb = clamp(tex.rgb + effectRgb * (1.0 - tex.rgb * 0.25), 0.0, 1.0);
        fragColor = vec4(outRgb, clamp(max(tex.a, effectAlpha), 0.0, 1.0));
    } else {
        fragColor = tex;
    }
}
