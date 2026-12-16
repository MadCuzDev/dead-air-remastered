shader_type spatial;
render_mode cull_disabled, diffuse_burley;

uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
varying vec3 local;
varying vec3 weights;

void vertex() {
 local = VERTEX * 4.5;
 weights = pow(abs(NORMAL), vec3(3.0));
 weights /= max(dot(weights, vec3(1.0)), .001);
}

void fragment() {
 vec3 fleck = texture(grain, local.zy).rgb * weights.x
            + texture(grain, local.xz).rgb * weights.y
            + texture(grain, local.xy).rgb * weights.z;
 float strand = UV.y;
 vec3 n = normalize(NORMAL);
 if (!FRONT_FACING) n = -n;
 float fuzz = pow(clamp(1.0 - abs(dot(n,VIEW)),0.,1.), 3.0);
 ALBEDO = COLOR.rgb * (0.89 + fleck.r * .36 + fleck.g * .32 + fuzz * 1.23);
 ROUGHNESS = .94;
 SPECULAR = .09;
 METALLIC = 0.0;
 NORMAL = normalize(n + (fleck - vec3(.48,.47,.2)) * mix(.28,.04,strand));
}
