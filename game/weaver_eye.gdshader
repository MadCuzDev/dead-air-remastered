shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// Use scene lights and screen-space reflections. Widen just the specular
// lobe at a distance to keep a subpixel reflection from blinking on and off.
void fragment() {
 vec3 n = normalize(NORMAL);
 vec3 dx = dFdx(n);
 vec3 dy = dFdy(n);
 float footprint = dot(dx,dx) + dot(dy,dy);
 ALBEDO = vec3(.002, .003, .004);
 METALLIC = 0.0;
 ROUGHNESS = clamp(.148 + .52*sqrt(footprint), .148, .39);
 SPECULAR = .76;
 CLEARCOAT = 1.0;
 CLEARCOAT_ROUGHNESS = ROUGHNESS * .76;
}
