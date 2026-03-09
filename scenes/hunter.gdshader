shader_type canvas_item;

uniform float drip_speed : hint_range(0.0, 2.0) = 0.5;
uniform float drip_amount : hint_range(0.0, 1.0) = 0.3;

void fragment() {
    // offset UV downward over time to simulate dripping
    vec2 uv = UV;
    
    // create drip streaks using sin waves
    float drip = sin(uv.x * 20.0) * 0.5 + 0.5;
    drip = drip * drip_amount;
    
    // move drips downward over time
    uv.y -= TIME * drip_speed * drip;
    
    // sample the blood texture with drip offset
    COLOR = texture(TEXTURE, uv);
    
    // fade out bottom edge so drips disappear naturally
    COLOR.a *= smoothstep(1.0, 0.7, UV.y);
}