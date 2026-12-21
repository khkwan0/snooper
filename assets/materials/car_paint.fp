varying highp vec4 var_position;
varying mediump vec3 var_normal;
varying mediump vec2 var_texcoord0;

uniform lowp sampler2D tex0;
uniform lowp vec4 tint;

void main()
{
    vec3 n = normalize(var_normal);
    vec3 v = normalize(-var_position.xyz);
    vec3 l = normalize(vec3(0.45, 0.78, 0.42));
    vec3 h = normalize(l + v);

    // Metallic diffuse base
    float ndl = max(dot(n, l), 0.0);
    float ndv = clamp(dot(n, v), 0.0, 1.0);
    vec3 ambient = mix(vec3(0.18, 0.20, 0.24), vec3(0.38, 0.42, 0.48), clamp(n.y * 0.5 + 0.5, 0.0, 1.0));
    vec3 base = tint.rgb * (ambient + vec3(0.75, 0.73, 0.68) * ndl);

    // Fresnel clearcoat reflection of sky gradient & city horizon
    vec3 r = reflect(-v, n);
    float sky_t = clamp(r.y * 0.5 + 0.5, 0.0, 1.0);
    vec3 env_ground = vec3(0.18, 0.20, 0.22);
    vec3 env_horizon = vec3(0.78, 0.84, 0.90);
    vec3 env_zenith = vec3(0.32, 0.52, 0.84);
    vec3 env = mix(env_ground, mix(env_horizon, env_zenith, smoothstep(0.48, 1.0, sky_t)), smoothstep(0.38, 0.55, sky_t));

    float fresnel = 0.14 + 0.86 * pow(1.0 - ndv, 3.2);
    // Sharp clearcoat sun glint + broader metallic sheen
    float spec_coat = pow(max(dot(n, h), 0.0), 96.0) * 1.15;
    float spec_base = pow(max(dot(n, h), 0.0), 20.0) * 0.28;

    vec3 col = mix(base, env, fresnel * 0.62) + vec3(1.0, 0.97, 0.90) * (spec_coat + spec_base);
    gl_FragColor = vec4(col, 1.0);
}
