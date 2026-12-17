// cursor_backspace_slash.glsl — Custom Ghostty Backspace Effect
// Slices a crisp diagonal katana slash + fading sparks across the erased cell on Backspace.

vec3 sRGBToLinearSlash(vec3 c) {
    return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), c));
}

float sdSegment(vec2 p, vec2 a, vec2 b) {
    vec2 pa = p - a, ba = b - a;
    float h = clamp(dot(pa, ba) / max(dot(ba, ba), 1e-6), 0.0, 1.0);
    return length(pa - ba * h);
}

void mainImage(out vec4 fragColor, in vec2 fragCoord) {
    vec4 tex = texture(iChannel0, fragCoord / iResolution.xy);
    fragColor = tex;

    float duration = 0.28;
    float elapsed = iTime - iTimeCursorChange;
    if (elapsed < 0.0 || elapsed > duration) {
        return;
    }

    vec4 cur = iCurrentCursor;
    vec4 prev = iPreviousCursor;
    vec2 delta = cur.xy - prev.xy;

    // Trigger specifically on horizontal leftward movement (Backspace / delete left)
    float isBackspace = step(1.0, -delta.x) * step(abs(delta.y), cur.w * 0.6);
    if (isBackspace < 0.5) {
        return;
    }

    float t = clamp(elapsed / duration, 0.0, 1.0);
    float easeOut = 1.0 - pow(1.0 - t, 3.0);
    float fade = pow(1.0 - t, 1.7);

    // Center of the erased cell (cur.xy is top-left in Y-up pixel coords)
    float cellW = max(cur.z, cur.w * 0.5);
    float cellH = cur.w;
    vec2 center = vec2(cur.x + cellW * 0.55, cur.y - cellH * 0.5);

    // Subtle crimson-tinted accent blade + bright hot core
    vec3 accent = sRGBToLinearSlash(iCurrentCursorColor.rgb);
    vec3 slashTint = mix(accent, sRGBToLinearSlash(vec3(1.0, 0.32, 0.36)), 0.45);
    vec3 hotCore = vec3(1.0, 0.96, 0.94);

    // Diagonal katana slash sweeping rapidly across the erased character
    float halfLen = cellH * 0.85;
    vec2 dir = normalize(vec2(0.72, 0.69));
    vec2 pStart = center - dir * halfLen * (1.0 - t * 0.35);
    vec2 pEnd   = center + dir * halfLen * clamp(t * 4.2, 0.0, 1.0);

    float dSlash = sdSegment(fragCoord, pStart, pEnd);
    float coreLine = smoothstep(2.0 * (1.0 - t * 0.5), 0.2, dSlash) * fade;
    float glowLine = exp(-dSlash * 0.22) * fade * 0.75;

    // 6 crisp radial sparks scattering out from the cut
    float sparks = 0.0;
    for (int i = 0; i < 6; i++) {
        float fi = float(i);
        float angle = fi * 1.0471975 + 0.35 + fract(sin(iTimeCursorChange * 17.3 + fi * 12.9898) * 43758.5453) * 0.45;
        float speed = cellH * (0.65 + 0.45 * fract(sin(fi * 78.233 + iTimeCursorChange) * 43758.5453));
        vec2 sparkPos = center + vec2(cos(angle), sin(angle)) * speed * easeOut;
        float dSpark = length(fragCoord - sparkPos);
        float radius = mix(2.2, 0.6, t);
        sparks += smoothstep(radius, 0.0, dSpark) * fade;
    }

    vec3 effect = slashTint * glowLine + hotCore * coreLine * 0.95 + mix(slashTint, hotCore, 0.5) * sparks;
    fragColor.rgb += effect * 0.85;
}
