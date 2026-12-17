// cursor_glow.glsl — Subtle Ambient Cursor Halo + Clean Enter/Line-Jump Pulse Ring
// Designed to stack cleanly with cursor_warp + cursor_backspace_slash with zero clutter.

vec3 sRGBToLinearGlow(vec3 c) {
    return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), c));
}

void mainImage(out vec4 fragColor, in vec2 fragCoord) {
    vec4 tex = texture(iChannel0, fragCoord / iResolution.xy);
    fragColor = tex;

    vec4 cur = iCurrentCursor;
    vec4 prev = iPreviousCursor;
    vec3 accent = sRGBToLinearGlow(iCurrentCursorColor.rgb);

    // 1. Soft breathing ambient halo around the active cursor
    float cellW = max(cur.z, cur.w * 0.45);
    float cellH = cur.w;
    vec2 center = vec2(cur.x + cellW * 0.5, cur.y - cellH * 0.5);
    float dist = length(fragCoord - center);
    float breathe = 0.82 + 0.18 * sin(iTime * 3.0);
    float halo = exp(-dist / (cellH * 0.95)) * 0.16 * breathe;
    fragColor.rgb += accent * halo;

    // 2. Crisp expanding pulse ring on vertical jumps (Enter / Up / Down / Page jumps)
    float duration = 0.30;
    float elapsed = iTime - iTimeCursorChange;
    float isLineJump = step(cellH * 0.5, abs(cur.y - prev.y));
    if (isLineJump > 0.5 && elapsed >= 0.0 && elapsed <= duration) {
        float t = clamp(elapsed / duration, 0.0, 1.0);
        float easeOut = 1.0 - pow(1.0 - t, 3.0);
        float ringR = mix(cellH * 0.35, cellH * 2.1, easeOut);
        float ringD = abs(dist - ringR);
        float ring = smoothstep(2.2, 0.3, ringD) * pow(1.0 - t, 1.6);
        float softGlow = exp(-ringD * 0.25) * pow(1.0 - t, 1.8) * 0.45;
        fragColor.rgb += accent * (ring * 0.75 + softGlow);
    }
}
