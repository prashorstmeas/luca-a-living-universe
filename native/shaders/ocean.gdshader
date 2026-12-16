shader_type spatial;
render_mode specular_schlick_ggx;

uniform float motion_enabled = 1.0;
uniform vec4 ocean_color : source_color = vec4(0.012, 0.08, 0.16, 1.0);
uniform vec4 rock_color : source_color = vec4(0.3, 0.26, 0.18, 1.0);

float hash(vec3 p) { return fract(sin(dot(p,vec3(127.1,311.7,74.7)))*43758.5453); }
float noise(vec3 p) {
    vec3 i=floor(p),f=fract(p);f=f*f*(3.0-2.0*f);
    return mix(mix(mix(hash(i),hash(i+vec3(1,0,0)),f.x),mix(hash(i+vec3(0,1,0)),hash(i+vec3(1,1,0)),f.x),f.y),mix(mix(hash(i+vec3(0,0,1)),hash(i+vec3(1,0,1)),f.x),mix(hash(i+vec3(0,1,1)),hash(i+vec3(1,1,1)),f.x),f.y),f.z);
}
float fbm(vec3 p) {
    float result=0.0,amplitude=0.5;
    for(int i=0;i<4;i++){result+=noise(p)*amplitude;p=p*2.03+7.0;amplitude*=0.5;}
    return result;
}
varying vec3 surface_position;
void vertex(){surface_position=VERTEX;}
void fragment(){
    vec3 p=normalize(surface_position);
    float elevation=fbm(p*4.3);
    float land=smoothstep(0.52,0.55,elevation);
    float coast=smoothstep(0.49,0.53,elevation)*(1.0-land);
    vec3 water=mix(ocean_color.rgb,vec3(0.03,0.29,0.31),coast);
    vec3 terrain=rock_color.rgb*(0.65+fbm(p*45.0));
    float clouds=smoothstep(0.53,0.7,fbm(p*9.0+vec3(TIME*0.009*motion_enabled,0.0,0.0)));
    ALBEDO=mix(mix(water,terrain,land),vec3(0.75,0.82,0.85),clouds*0.9);
    ROUGHNESS=mix(0.2,0.85,max(land,clouds));
    METALLIC=0.0;
    SPECULAR=0.5;
    float rim=pow(1.0-max(0.0,dot(normalize(NORMAL),normalize(VIEW))),4.0);
    EMISSION=vec3(0.025,0.12,0.25)*rim*0.5;
}
