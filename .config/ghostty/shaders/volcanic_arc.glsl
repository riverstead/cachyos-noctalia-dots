// volcanic_arc.glsl — Precision High-Voltage Plasma Arc & Implosion Snap ("arc")
//   - Typing: Snappy high-voltage micro-filament bridging previous -> current cursor
//   - Backspace: Crisp IMPLODING snap ring collapsing inward onto the deleted cell + flash
//   - Enter / Jumps: High-contrast twin horizontal charge lines snapping together
//   - Focus: Sharp electric corner ticks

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

void mainImage(out vec4 fragColor, in vec2 fragCoord) {
    vec2 uv = fragCoord / iResolution.xy;
    vec4 tex = texture(iChannel0, uv);
    vec3 effectRgb = vec3(0.0);
    float effectAlpha = 0.0;

    vec3 accent = clamp(iCurrentCursorColor.rgb, 0.0, 1.0);
    vec3 arcTint = mix(accent, vec3(0.48, 0.86, 1.0), 0.55);

    // 1. Focus: Sharp electric corner ticks
    float focusAge = iTime - iTimeFocus;
    if (iFocus != 0 && focusAge >= 0.0 && focusAge < 0.36) {
        float ft = focusAge / 0.36;
        float fade = pow(1.0 - ft, 1.6);
        float arm = 20.0 * (1.0 - ft * 0.25);
        float m = 5.0;
        vec2 tl = vec2(m, iResolution.y - m);
        vec2 br = vec2(iResolution.x - m, m);
        float d = min(
            min(sdSegment(fragCoord, tl, tl + vec2(arm, 0.0)), sdSegment(fragCoord, tl, tl - vec2(0.0, arm))),
            min(sdSegment(fragCoord, br, br - vec2(arm, 0.0)), sdSegment(fragCoord, br, br + vec2(0.0, arm)))
        );
        if (d < 9.0) {
            float a = (exp(-d * 1.8) * 0.9 + exp(-d * 0.42) * 0.25 * smoothstep(9.0, 1.5, d)) * fade;
            effectRgb += mix(arcTint, vec3(1.0), exp(-d * 1.8) * 0.65) * a;
            effectAlpha = max(effectAlpha, a);
        }
    }

    float elapsed = iTime - iTimeCursorChange;
    if (iCursorVisible != 0 && elapsed >= 0.0 && elapsed <= 0.24) {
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

        // 2a. Backspace: High-contrast IMPLODING snap ring collapsing inward onto deleted cell!
        if (isBackspace && elapsed <= 0.22) {
            float t = elapsed / 0.22;
            vec2 origin = mix(prevCenter, curCenter, 0.15);
            float dist = length(fragCoord - origin);

            if (dist < cellH * 1.8) {
                // Collapses INWARD from 1.25*cellH -> 0.0 with accelerating snap!
                float r = cellH * 1.25 * pow(1.0 - t, 1.85);
                float dRing = abs(dist - r);
                float ringA = (exp(-dRing * 1.8) * 0.9 + exp(-dRing * 0.4) * 0.24 * smoothstep(10.0, 1.5, dRing))
                              * smoothstep(0.0, 0.12, t) * pow(1.0 - t, 0.65);

                // Crisp pinpoint implosion flash right as the ring collapses near t = 0.7..1.0
                float snapEnv = exp(-pow((t - 0.75) / 0.18, 2.0));
                float coreFlash = exp(-dist * 0.35) * snapEnv * 0.85;

                vec3 implCol = vec3(0.95, 0.36, 0.44);
                effectRgb += mix(implCol, vec3(1.0), exp(-dRing * 1.8) * 0.6) * ringA + vec3(1.0, 0.92, 0.92) * coreFlash;
                effectAlpha = max(effectAlpha, clamp(ringA + coreFlash, 0.0, 1.0));
            }
        }
        // 2b. Typing: Snappy High-Voltage Micro-Filament
        else if (!isBackspace && moveDist > 1.0 && elapsed <= 0.17) {
            float t = elapsed / 0.17;
            float fade = pow(1.0 - t, 1.7);
            vec2 ab = curCenter - prevCenter;
            float len = length(ab);
            vec2 uDir = ab / max(len, 1e-5);
            vec2 vDir = vec2(-uDir.y, uDir.x);

            vec2 rel = fragCoord - prevCenter;
            float along = dot(rel, uDir);
            float u = along / max(len, 1e-5);
            if (u >= -0.05 && u <= 1.05) {
                // Crisp multi-harmonic electric jitter pinned at both ends
                float fSeed = floor(iTime * 45.0);
                float jitter = (sin(u * 18.0 + fSeed * 3.1) * 0.6 + sin(u * 37.0 - fSeed * 5.7) * 0.4)
                               * sin(clamp(u, 0.0, 1.0) * 3.14159265) * min(cellH * 0.22, len * 0.14);
                float dArc = abs(dot(rel, vDir) - jitter);
                if (dArc < 9.0) {
                    float core = exp(-dArc * 2.1);
                    float glow = exp(-dArc * 0.42) * 0.32 * smoothstep(9.0, 1.5, dArc);
                    float a = (core * 0.92 + glow) * fade;
                    effectRgb += mix(arcTint, vec3(1.0), core * 0.72) * a;
                    effectAlpha = max(effectAlpha, a);
                }
            }
        }

        // 2c. Enter / Jumps: Twin Horizon Charge Lines snapping onto cursor line
        if (isLineJump && elapsed <= 0.22) {
            float t = elapsed / 0.22;
            float fade = pow(1.0 - t, 1.7);
            float spread = cellH * 0.75 * pow(1.0 - t, 2.2);
            float halfW = cellH * (3.2 * (1.0 - t * 0.4));
            vec2 rel = fragCoord - curCenter;
            if (abs(rel.x) < halfW && abs(rel.y) < spread + 10.0) {
                float dTwin = min(abs(rel.y - spread), abs(rel.y + spread));
                float horiz = pow(1.0 - abs(rel.x) / halfW, 2.0);
                float a = (exp(-dTwin * 1.75) * 0.82 + exp(-dTwin * 0.42) * 0.2 * smoothstep(9.0, 1.5, dTwin)) * horiz * fade;
                effectRgb += mix(arcTint, vec3(1.0), exp(-dTwin * 1.75) * 0.6) * a;
                effectAlpha = max(effectAlpha, a);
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
