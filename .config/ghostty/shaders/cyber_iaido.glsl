// cyber_iaido.glsl — Spatial Cleave & Chromatic Anamorphic Shader ("cleave")
// Fuses precision katana kinetics with cinema-scope RGB prism optics:
//   - Backspace: Spatial Dimension Cleave! Physically shears framebuffer pixels apart
//     on opposite sides of a razor-sharp diagonal cut with RGB split before snapping closed
//   - Typing: Sleek tapered velocity wake with subtle trailing chromatic edge
//   - Enter / Jumps: Crisp adaptive cinema-scope horizontal anamorphic streak
//   - Focus: Sharp dual-tone horizon flash along the active split's top edge

float hash11(float p) {
    p = fract(p * 0.1031);
    p *= p + 33.33;
    p *= p + p;
    return fract(p);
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
    vec3 rgb = tex.rgb;
    float alpha = tex.a;

    // 1. Focus Gain: Crisp cinema-scope top-edge flash
    float focusAge = iTime - iTimeFocus;
    if (iFocus != 0 && focusAge >= 0.0 && focusAge < 0.38) {
        float ft = focusAge / 0.38;
        float fade = pow(1.0 - ft, 1.8);
        float dTop = abs(fragCoord.y - (iResolution.y - 1.5));
        if (dTop < 10.0) {
            float halfW = iResolution.x * 0.5;
            float span  = halfW * (0.25 + 0.75 * (1.0 - pow(1.0 - ft, 2.8)));
            float horiz = clamp(1.0 - abs(fragCoord.x - halfW) / max(span, 1.0), 0.0, 1.0);
            horiz = pow(horiz, 1.5);
            float beam = (exp(-dTop * 1.55) * 0.85 + exp(-dTop * 0.38) * 0.22 * smoothstep(10.0, 2.0, dTop)) * horiz * fade;
            vec3 flashCol = mix(vec3(0.45, 0.82, 1.0), vec3(1.0), exp(-dTop * 1.55) * 0.6);
            rgb = clamp(rgb + flashCol * beam, 0.0, 1.0);
            alpha = clamp(max(alpha, beam), 0.0, 1.0);
        }
    }

    float elapsed = iTime - iTimeCursorChange;
    if (iCursorVisible != 0 && elapsed >= 0.0 && elapsed <= 0.25) {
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

        // 2a. BACKSPACE: Spatial Pixel-Shear Cleave!
        // Literally splits & offsets pixels on opposite sides of the cut before snapping shut
        if (isBackspace && elapsed <= 0.23) {
            float t = elapsed / 0.23;
            float fade = pow(1.0 - t, 1.75);
            vec2 cutOrigin = mix(prevCenter, curCenter, 0.15);

            float seed = floor(iTimeCursorChange * 60.0);
            float angle = 0.65 + (hash11(seed) - 0.5) * 0.42;
            vec2 dir  = vec2(cos(angle), sin(angle));
            vec2 perp = vec2(-dir.y, dir.x);

            vec2 rel = fragCoord - cutOrigin;
            float along  = dot(rel, dir);
            float across = dot(rel, perp);
            float cutHalf = cellH * 1.15;

            if (abs(along) < cutHalf + 18.0 && abs(across) < cellH * 1.2) {
                // Smooth envelope localized tightly around the cut zone
                float alongEnv  = smoothstep(cutHalf + 14.0, cutHalf * 0.45, abs(along));
                float acrossEnv = exp(-(across * across) / (2.0 * (cellH * 0.42) * (cellH * 0.42)));
                float side = across >= 0.0 ? 1.0 : -1.0;

                // Physical shear along the cut line + subtle RGB prism separation!
                float shearPx = side * 4.5 * sin(t * 3.14159265) * pow(1.0 - t, 0.7) * alongEnv * acrossEnv;
                vec2 shearUv  = clamp(uv + (dir * shearPx) / iResolution.xy, 0.0, 1.0);
                vec2 rgbOff   = (perp * 1.8 * fade * alongEnv * acrossEnv) / iResolution.xy;

                float rS = texture(iChannel0, clamp(shearUv + rgbOff, 0.0, 1.0)).r;
                float gS = texture(iChannel0, shearUv).g;
                float bS = texture(iChannel0, clamp(shearUv - rgbOff, 0.0, 1.0)).b;
                float mixAmt = clamp(alongEnv * acrossEnv * (1.0 - t * 0.4), 0.0, 1.0);
                rgb = mix(rgb, vec3(rS, gS, bS), mixAmt);

                // Razor-thin sweeping blade line right along the spatial fracture
                float u = along / (cutHalf * 2.0) + 0.5;
                float uHead = clamp(t * 5.2, 0.0, 1.0);
                float uTail = smoothstep(0.18, 0.96, t);
                float span  = smoothstep(uTail - 0.05, uTail + 0.06, u) * smoothstep(uHead + 0.04, uHead - 0.03, u);
                float taper = sin(clamp(u, 0.0, 1.0) * 3.14159265);
                float dCut  = abs(across);

                float core  = exp(-dCut * 2.1) * span * taper * fade;
                float sheen = exp(-dCut * 0.42) * span * taper * fade * 0.45 * smoothstep(10.0, 1.5, dCut);

                // Electric crimson/cyan split rim + pure white razor core
                vec3 rimCol = across >= 0.0 ? vec3(0.96, 0.30, 0.42) : vec3(0.42, 0.85, 1.0);
                rgb = clamp(rgb + rimCol * sheen + vec3(1.0) * core * 0.95, 0.0, 1.0);
                alpha = clamp(max(alpha, core + sheen * 0.7), 0.0, 1.0);
            }
        }
        // 2b. Typing: Crisp Velocity Wake + Localized Micro-Prism Edge
        else if (!isBackspace && moveDist > 1.0 && elapsed <= 0.17) {
            float t = elapsed / 0.17;
            float decay = pow(1.0 - t, 1.65);
            float dSeg = sdSegment(fragCoord, prevCenter, curCenter);
            float wakeR = cellH * 0.92;
            if (dSeg < wakeR) {
                float mask = exp(-(dSeg * dSeg) / (2.0 * (wakeR * 0.34) * (wakeR * 0.34))) * decay;
                vec2 dir = normalize(curCenter - prevCenter);
                vec2 off = (dir * 1.8 * mask) / iResolution.xy;
                float rS = texture(iChannel0, clamp(uv + off, 0.0, 1.0)).r;
                float bS = texture(iChannel0, clamp(uv - off, 0.0, 1.0)).b;
                rgb.r = mix(rgb.r, rS, clamp(mask, 0.0, 0.85));
                rgb.b = mix(rgb.b, bS, clamp(mask, 0.0, 0.85));
                vec3 accent = clamp(iCurrentCursorColor.rgb, 0.0, 1.0);
                rgb = clamp(rgb + mix(accent, vec3(0.55, 0.85, 1.0), 0.45) * mask * 0.22, 0.0, 1.0);
            }
        }

        // 2c. Enter / Jumps: Cinema-Scope Anamorphic Flare
        if ((isLineJump || moveDist > cellW * 6.0) && elapsed <= 0.24) {
            float t = elapsed / 0.24;
            float fade = pow(1.0 - t, 1.85);
            float streakHalf = cellH * (4.4 + 2.8 * (1.0 - pow(1.0 - t, 3.0)));
            vec2 rel = fragCoord - curCenter;
            if (abs(rel.y) < 12.0 && abs(rel.x) < streakHalf) {
                float horiz = pow(1.0 - abs(rel.x) / streakHalf, 2.2);
                float vert  = exp(-abs(rel.y) * 1.4);
                float halo  = exp(-abs(rel.y) * 0.36) * 0.22 * smoothstep(12.0, 2.0, abs(rel.y));
                float a = (vert * 0.88 + halo) * horiz * fade;
                vec3 col = mix(vec3(0.45, 0.82, 1.0), vec3(1.0), vert);
                rgb = clamp(rgb + col * a * 0.78, 0.0, 1.0);
                alpha = clamp(max(alpha, a * 0.7), 0.0, 1.0);
            }
        }
    }

    fragColor = vec4(rgb, alpha);
}
