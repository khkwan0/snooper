varying highp vec4 var_position;
varying mediump vec3 var_normal;
varying mediump vec2 var_texcoord0;

uniform lowp vec4 tint;

void main()
{
    float facing = clamp(abs(normalize(var_normal).z), 0.0, 1.0);
    float glow = pow(facing, 2.2);
    gl_FragColor = vec4(tint.rgb, glow * tint.a);
}
