// A country is kept as one picture of its heights, rolled out round the middle of the arena: across, the bearing; down, how far out, closer together near the middle. dev/lands.gd draws it.
const float P_FAR = 7000.0, P_NEAR = 71.0, P_K = 5.2;
uniform float p_from = 0.0;
float p_radius(float t) { return p_from + P_NEAR * t + (P_FAR - p_from) * (exp(t * P_K) - 1.0) / (exp(P_K) - 1.0); }
vec2 p_place(vec2 uv) { float a = uv.x * 6.28318530718; return vec2(cos(a), sin(a)) * p_radius(uv.y); }
