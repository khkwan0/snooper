varying highp vec4 var_position;
varying mediump vec3 var_normal;
varying mediump vec3 var_local_pos;
varying mediump float var_time;

uniform lowp vec4 tint;

void main()
{
    float facing = clamp(abs(normalize(var_normal).z), 0.0, 1.0);
    // Soft rim + center falloff so it reads as translucent conical air rings
    float shell = mix(0.35, 1.0, smoothstep(0.05, 0.65, facing));
    float ends = smoothstep(-0.51, -0.49, var_local_pos.z) * smoothstep(1.75, 0.45, var_local_pos.z);
    float wave = sin(var_local_pos.z * 32.0 - var_time * 48.0);
    float rings = smoothstep(0.0, 0.85, wave);
    float alpha = rings * shell * ends * max(tint.a, 0.55);
    gl_FragColor = vec4(max(tint.rgb, vec3(0.85, 0.92, 1.0)), alpha);
}
