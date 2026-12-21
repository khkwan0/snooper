varying mediump vec2 var_texcoord0;

uniform lowp vec4 tint;

void main()
{
    vec2 p = var_texcoord0 - vec2(0.5, 0.5);
    float r = length(p) * 2.0;

    // Crisp blinding sun disc + soft solar corona + wide atmospheric Mie scattering halo
    float disc = smoothstep(0.18, 0.13, r);
    float corona = exp(-r * r * 14.0) * 0.95;
    float halo = exp(-r * r * 3.0) * 0.42;

    // Subtle 6-point optical diffraction rays
    float ang = atan(p.y, p.x);
    float rays = pow(abs(cos(ang * 3.0)), 18.0) * exp(-r * r * 6.5) * 0.35;

    float edge = smoothstep(1.0, 0.55, r);
    float alpha = clamp((disc + corona + halo + rays) * edge, 0.0, 1.0) * tint.a;
    if (alpha < 0.005) {
        discard;
    }

    vec3 inner_col = vec3(1.0, 0.99, 0.94);
    vec3 outer_col = tint.rgb * vec3(1.0, 0.86, 0.58);
    vec3 col = mix(outer_col, inner_col, clamp(disc + corona * 0.65, 0.0, 1.0));
    gl_FragColor = vec4(col, alpha);
}
