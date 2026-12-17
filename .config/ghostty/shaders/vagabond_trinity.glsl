// vagabond_trinity.glsl — Ultra-Clean, Zero-Box, Single-Pass 3-in-1 Ghostty Shader
// 100% crisp when idle (zero cloudy box!), fires cleanly only on cursor motion:
//   1. Silky elastic accent glide on forward typing & jumps
//   2. Clean expanding ring pulse on Enter / vertical line jumps
//   3. Diagonal katana slash + 6 fading ember sparks on Backspace

vec3 sRGBToLinear(vec3 c) {
    return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), c));
}

float sdSegment(vec2 p, vec2 a, vec2 b) {
    vec2 pa = p - a;
    vec2 ba = b - a;
    float h = clamp(dot(pa, ba) / max(dot(ba, ba), 1e-6), 0.0, 1.0);
    return length(pa - ba * h);
}

float sdBox(vec2 p, vec2 b) {
    vec2 d = abs(p) - b;
    return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0);
}

void mainImage(out vec4 fragColor, in vec2 fragCoord) {
    vec2 uv = fragCoord / iResolution.xy;
    vec4 tex = texture(iChannel0, uv);
    fragColor = tex;

    // Zero work & 100% razor-sharp terminal when cursor is idle
    float elapsed = iTime - iTimeCursorChange;
    if (elapsed < 0.0 || elapsed > 0.28) {
        return;
    }

    vec4 cur = iCurrentCursor;
    vec4 prev = iPreviousCursor;

    float cellW = max(cur.z, cur.w * 0.45);
    float cellH = max(cur.w, 1.0);
    vec2 curCenter  = vec2(cur.x + cellW * 0.5, cur.y - cellH * 0.5);
    vec2 prevCenter = vec2(prev.x + max(prev.z, cellW) * 0.5, prev.y - max(prev.w, cellH) * 0.5);

    // Tight bounding-box cull (every effect smoothly reaches exact 0.0 well inside pad)
    float pad = cellH * 2.8;
    vec2 bbMin = min(curCenter, prevCenter) - vec2(pad);
    vec2 bbMax = max(curCenter, prevCenter) + vec2(pad);
    if (fragCoord.x < bbMin.x || fragCoord.x > bbMax.x ||
        fragCoord.y < bbMin.y || fragCoord.y > bbMax.y) {
        return;
    }

    vec3 accent = sRGBToLinear(iCurrentCursorColor.rgb);
    vec3 addRgb = vec3(0.0);
    float addAlpha = 0.0;

    vec2 delta = cur.xy - prev.xy;
    float moveDist = length(curCenter - prevCenter);
    bool isBackspace = (-delta.x > 1.0) && (abs(delta.y) < cellH * 0.6);
    bool isLineJump  = (abs(delta.y) >= cellH * 0.5);

    // ------------------------------------------------------------------------
    // 1. Silky elastic cursor glide (forward typing & jumps)
    // ------------------------------------------------------------------------
    if (!isBackspace && moveDist > 1.0 && elapsed <= 0.22) {
        float t = clamp(elapsed / 0.22, 0.0, 1.0);
        float easeLead  = 1.0 - pow(1.0 - t, 4.0);
        float easeTrail = 1.0 - pow(1.0 - t, 2.0);

        vec2 headPos = mix(prevCenter, curCenter, easeLead);
        vec2 tailPos = mix(prevCenter, curCenter, easeTrail);

        float dTrail = sdSegment(fragCoord, tailPos, headPos);
        float halfThick = min(cellW, cellH) * 0.44 * (1.0 - t * 0.35);
        float trailMask = smoothstep(halfThick + 1.5, max(halfThick - 1.5, 0.0), dTrail);

        float insideCur = smoothstep(1.0, -1.0, sdBox(fragCoord - curCenter, vec2(cellW, cellH) * 0.5));
        float trailAlpha = trailMask * (1.0 - insideCur * 0.85) * (1.0 - t) * 0.72;

        addRgb += accent * trailAlpha;
        addAlpha += trailAlpha;
    }

    // ------------------------------------------------------------------------
    // 2. Crisp expanding pulse ring on Enter / vertical line jumps
    // ------------------------------------------------------------------------
    if (isLineJump && elapsed <= 0.28) {
        float t = clamp(elapsed / 0.28, 0.0, 1.0);
        float easeOut = 1.0 - pow(1.0 - t, 3.0);
        float fade = pow(1.0 - t, 1.6);
        float distCur = length(fragCoord - curCenter);
        float ringR = mix(cellH * 0.35, cellH * 1.9, easeOut);
        float ringD = abs(distCur - ringR);
        float ring = smoothstep(2.0, 0.3, ringD) * fade;
        // Bounded soft halo that hits exact 0.0 at ringD = 12px (zero box artifact)
        float ringGlow = smoothstep(12.0, 0.0, ringD) * fade * 0.28;

        addRgb += accent * (ring * 0.75 + ringGlow);
        addAlpha += (ring * 0.75 + ringGlow) * 0.8;
    }

    // ------------------------------------------------------------------------
    // 3. Vagabond Backspace: diagonal katana slash + 6 fading ember sparks
    // ------------------------------------------------------------------------
    if (isBackspace && elapsed <= 0.26) {
        float t = clamp(elapsed / 0.26, 0.0, 1.0);
        float easeOut = 1.0 - pow(1.0 - t, 3.0);
        float fade = pow(1.0 - t, 1.65);

        vec3 slashTint = mix(accent, sRGBToLinear(vec3(1.0, 0.32, 0.36)), 0.45);
        vec3 hotCore = vec3(1.0, 0.96, 0.94);

        float halfLen = cellH * 0.82;
        vec2 dir = normalize(vec2(0.72, 0.69));
        vec2 pStart = curCenter - dir * halfLen * (1.0 - t * 0.35);
        vec2 pEnd   = curCenter + dir * halfLen * clamp(t * 4.2, 0.0, 1.0);

        float dSlash = sdSegment(fragCoord, pStart, pEnd);
        float coreLine = smoothstep(2.0 * (1.0 - t * 0.5), 0.2, dSlash) * fade;
        // Bounded glow that reaches exact 0.0 at 14px (zero box artifact)
        float glowLine = smoothstep(14.0, 0.0, dSlash) * fade * 0.55;

        float sparks = 0.0;
        for (int i = 0; i < 6; i++) {
            float fi = float(i);
            float seed = iTimeCursorChange * 17.3 + fi * 12.9898;
            float angle = fi * 1.0471975 + 0.35 + fract(sin(seed) * 43758.5453) * 0.45;
            float speed = cellH * (0.62 + 0.42 * fract(sin(fi * 78.233 + iTimeCursorChange) * 43758.5453));
            vec2 sparkPos = curCenter + vec2(cos(angle), sin(angle)) * speed * easeOut;
            float dSpark = length(fragCoord - sparkPos);
            sparks += smoothstep(mix(2.1, 0.55, t), 0.0, dSpark) * fade;
        }

        vec3 slashRgb = slashTint * glowLine + hotCore * coreLine * 0.9 + mix(slashTint, hotCore, 0.5) * sparks;
        addRgb += slashRgb * 0.85;
        addAlpha += clamp(coreLine + glowLine * 0.6 + sparks * 0.8, 0.0, 1.0) * 0.85;
    }

    fragColor = vec4(clamp(fragColor.rgb + addRgb, 0.0, 1.0), clamp(fragColor.a + addAlpha, 0.0, 1.0));
}
