varying mediump vec2 var_texcoord0;

uniform lowp vec4 tint;

void main()
{
    vec2 p = var_texcoord0 - vec2(0.5, 0.5);
    float r = length(p) * 2.0;

    // Bright center core + wide warm atmospheric glow
    float core = exp(-r * r * 12.0);
    float inner_glow = exp(-r * r * 4.2) * 0.75;
    float outer_glow = exp(-r * r * 1.8) * 0.42;

    // Crisp 4-point starburst streaks
    float ax = abs(p.x) * 2.0;
    float ay = abs(p.y) * 2.0;
    float streak_h = exp(-ay * ay * 240.0) * exp(-ax * ax * 2.2);
    float streak_v = exp(-ax * ax * 240.0) * exp(-ay * ay * 2.2);
    float flare = clamp(core + inner_glow + outer_glow + (streak_h + streak_v) * 0.95, 0.0, 1.0);

    // Smoothly fade to zero before quad edges
    float edge = smoothstep(1.0, 0.55, r);
    float alpha = flare * edge * tint.a;
    if (alpha < 0.01) {
        discard;
    }

    vec3 glow_col = tint.rgb * 1.25;
    vec3 col = mix(glow_col, vec3(1.0, 1.0, 1.0), core * 0.9);
    gl_FragColor = vec4(col, alpha);
}
