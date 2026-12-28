# Realism in Godot 4 on a Steam Deck

A gritty sci-fi corridor and a combat arena, built only from boxes, tubes and noise: no model files, no photographs. Everything below is the finished project in `examples/facility/`, tested in Godot 4.8 on a Steam Deck.

**To see it:** open Godot, *Import*, choose `examples/facility/project.godot`, press F5. Left stick or WASD walks, right stick or mouse looks, R2 or left button fires, L2 or right button aims, A or Space jumps, L3 or Shift sprints, Escape frees the mouse.

Contents: [1 Project settings](#1-project-settings) · [2 What things cost](#2-what-things-cost-on-the-deck) · [3 Scene tree](#3-scene-tree) · [4 Materials](#4-materials) · [5 WorldEnvironment](#5-worldenvironment) · [6 Lights](#6-lights) · [7 Global illumination](#7-global-illumination-which-one) · [8 Player and gun](#8-player-and-gun) · [9 Impacts](#9-impacts) · [10 Shaders](#10-shaders) · [11 Scripts](#11-scripts) · [12 When something looks wrong](#12-when-something-looks-wrong)

## 1. Project settings

*Project > Project Settings*, with *Advanced Settings* switched on.

| Setting | Value | Why |
|---|---|---|
| Rendering > Renderer > Rendering Method | `forward_plus` | SSR, volumetric fog, SDFGI, VoxelGI and FSR 2 need it |
| Display > Window > Size | 1280 x 800, mode Fullscreen | The Deck's own screen |
| Rendering > Anti Aliasing > Quality > MSAA 3D | 2x | Clean edges on rails and pipes |
| Rendering > Lights and Shadows > Directional Shadow > Size | 2048 | 4096 is hard to tell apart on a 7 inch screen |
| Rendering > Lights and Shadows > Positional Shadow > Atlas Size | 2048 | Shared by every spot and omni light with shadows |
| Rendering > Environment > SSAO > Quality | Low | The blur hides the difference |
| Rendering > Global Illumination > GI > Use Half Resolution | On | Only matters with SDFGI or VoxelGI |

**FSR** is under *Rendering > Scaling 3D*. This level runs at full resolution without it. If yours doesn't, set *Mode* to FSR 1.0 and *Scale* to 0.77 first: menus and text stay sharp because only the 3D picture is scaled. FSR 2.2 looks calmer in motion but costs much more on this chip, see below. Don't combine FSR 2 with MSAA or TAA, because it does its own smoothing.

## 2. What things cost on the Deck

At 60 frames a second there are **16.7 ms** for a frame. Measured on the GPU at 1280 x 800, standing in the arena doorway, by switching one thing off and on again four times:

| What | GPU time | Lowest to highest of 4 or 5 runs |
|---|---|---|
| The whole picture, as shipped | **13.10 ms** | 13.10 to 13.14 |
| SSAO | **0.65 ms** | 0.63 to 0.67 |
| Screen-space reflections | **2.18 ms** | 2.17 to 2.21 |
| Volumetric fog | **1.24 ms** | 1.22 to 1.27 |
| Glow | **1.46 ms** | 1.42 to 1.47 |
| Shadows of 5 lights | **1.42 ms** | 1.40 to 1.42 |
| MSAA 2x | **1.18 ms** | 1.14 to 1.24 |
| MSAA 4x instead of 2x, extra | **0.33 ms** | 0.32 to 0.36 |
| SDFGI, 4 cascades, half size, extra | **1.97 ms** | 1.95 to 1.98 |
| VoxelGI, 128, half size, extra | **2.14 ms** | 1.77 to 2.34 |
| FSR 1 at 77 %, saves | **3.70 ms** | 3.70 to 3.72 |
| FSR 1 at 67 %, saves | **5.18 ms** | 5.14 to 5.21 |
| FSR 1 at 59 %, saves | **6.30 ms** | 6.25 to 6.32 |
| FSR 2 at 67 %, saves | **1.35 ms** | 1.35 to 1.36 |

Costs depend on the view and don't add up exactly. Measure with the frame limit off: at a steady 60 the Deck slows its graphics chip down when there is little to do, and then removing an effect can look as if it made things slower. That happened to me on an earlier run. The script does this for you: `godot --path examples/facility --script tools/look.gd -- /some/folder --cost`

When you need time: FSR 1 at 77 % saves the most for the least visible loss. Next, turn off screen-space reflections and let the probes do the work. After that, glow and the shadows of all but one or two lamps. SSAO is cheap for what it does, so keep it. The table counts graphics time only: scripts, physics and enemies need their share of the processor as well.

## 3. Scene tree

```
Facility (Node3D)
├── WorldEnvironment (WorldEnvironment)
├── Moonlight (DirectionalLight3D)
├── Level (Node3D)
│   ├── CorridorFloor, CorridorRoof, CorridorWallL/R, RibL0-4, RibR0-4, Beam0-4 ... (StaticBody3D)
│   │   ├── Mesh (MeshInstance3D, BoxMesh)
│   │   └── Shape (CollisionShape3D, BoxShape3D)
│   ├── KickL/R, ColumnL1Band ..., MezzanineEdge (MeshInstance3D: trim without collision)
│   ├── PipeA-C, Main1-2, Riser, Cross + flanges (MeshInstance3D, CylinderMesh)
│   ├── ArenaFloor, WallWest/East/North/SouthL/SouthR/SouthTop, RoofA-D, ColumnL/R... (StaticBody3D)
│   ├── Mezzanine, Ramp, CrateA-E, BarrierA-B, DeskWall, DeskTop, Console, Projector (StaticBody3D)
│   ├── GlassFront, GlassSide (StaticBody3D, glass.gdshader)
│   ├── Screens (MeshInstance3D, glowing)
│   ├── Hologram (MeshInstance3D, hologram.gdshader)
│   └── ShieldGate (StaticBody3D, shield_gate.gd)
│       ├── Skin (MeshInstance3D, QuadMesh, shield.gdshader)
│       └── Shape (CollisionShape3D)
├── Lights (Node3D)
│   ├── CorridorLamp1-3, ArenaLamp1-5, MezzanineLamp (SpotLight3D; CorridorLamp2 and ArenaLamp2 have flicker.gd)
│   ├── ...Tube, ...Case (MeshInstance3D: the part that glows, and its housing)
│   └── WarningL, HoloGlow, GateGlow, UnderMezzanine (OmniLight3D)
├── Steam (Node3D)
│   └── LeakCorridor, LeakRiser, FloorMist (FogVolume)
├── ProbeCorridor, ProbeArena (ReflectionProbe)
├── Impacts (Node3D, impacts.gd)
│   └── Sparks (GPUParticles3D)
└── Player (CharacterBody3D, player.gd)
    ├── Shape (CollisionShape3D, CapsuleShape3D: radius 0.35, height 1.8)
    └── Head (Node3D, y = 1.65)
        └── Camera3D
            ├── Aim (RayCast3D)
            └── Gun (Node3D)
                ├── Receiver, Barrel, Magazine, Stock ... (MeshInstance3D)
                └── Muzzle (OmniLight3D)
                    └── Flash (MeshInstance3D, QuadMesh)
```

**Visual layers** matter here. The level is on layer 1. The player and gun are on layer 2. Bullet-hole decals only touch layer 1, so they never stick to a gun or a robot.

`tools/build_scene.gd` makes the scene, the materials and the textures from nothing. You only need it to start over: **it overwrites `facility.tscn`**, so don't run it after editing the scene by hand.

## 4. Materials

Real surfaces are rarely one value. Bare metal shines, paint doesn't, dirt collects in corners. The trick is one **ORM texture** in which red is ambient occlusion, green is roughness and blue is metal, so a chip in the paint is metallic *and* smoother at exactly the same pixel.

### Painted steel panels: `ORMMaterial3D` (`materials/wall.tres`)

1. New Material: **ORMMaterial3D**.
2. *Albedo > Texture*: `textures/panel_albedo.res`
3. *ORM > Texture*: `textures/panel_orm.res`
4. *Normal Map*: Enabled, *Texture*: `textures/panel_normal.res`
5. *Ambient Occlusion*: Enabled
6. *UV1 > Triplanar*: On, *World Triplanar*: On, *Sharpness*: 8, *Scale*: 0.5, 0.5, 0.5 (a 2 metre panel)

World triplanar projects the texture from the world, not from the mesh. A stretched box therefore keeps the right scale and neighbouring walls line up, with no UV work. It reads each texture three times, so use normal UVs on finished models.

`hazard.tres`, `wall_dark.tres` and `box.tres` are the same material with another *Albedo > Color* and scale. The floor works the same way with its own set; its puddles are only places where roughness falls to 0.07 and the normal map goes flat.

### Bare metal: `StandardMaterial3D` with `FastNoiseLite` (`materials/steel.tres`)

1. New Material: **StandardMaterial3D**, *Albedo > Color*: 0.42, 0.43, 0.45
2. *Metallic*: 0.75, *Roughness*: 0.45
3. *Roughness > Texture*: New **NoiseTexture2D**. *Seamless*: On. *Noise*: New **FastNoiseLite**, *Frequency* 0.05. *Color Ramp*: grey 0.55 to white. *Texture Channel*: Grayscale
4. *Normal Map*: Enabled, *Texture*: New **NoiseTexture2D** with the same noise, *Seamless* and *As Normal Map* on, *Bump Strength* 0.5
5. *UV1 > Triplanar*: On

| Material | Colour | Metallic | Roughness | Frequency | Bump |
|---|---|---|---|---|---|
| steel | 0.42, 0.43, 0.45 | 0.75 | 0.45 | 0.05 | 0.5 |
| pipe | 0.50, 0.30, 0.17 | 0.75 | 0.62 | 0.03 | 1.6 |
| rubber | 0.025, 0.025, 0.027 | 0.0 | 0.85 | 0.09 | 0.8 |
| crate | 0.20, 0.24, 0.17 | 0.15 | 0.68 | 0.04 | 1.2 |

Keep *Bump Strength* low. Above about 2, noise stops looking like metal and starts looking like bark.

### Lamps and screens

Screens: StandardMaterial3D, *Emission*: Enabled, *Energy Multiplier* 1.6. Lamp tubes: ShaderMaterial with `lamp.gdshader`, *Power* 5, so that each lamp can flicker on its own while all share one material. Glow starts at 1.1, so lamps bloom and screens barely do. Emission doesn't light the room by itself: each lamp needs a light next to it, unless you use baked or dynamic GI.

## 5. WorldEnvironment

Add a **WorldEnvironment**, then *Environment > New Environment*:

| Section | Setting | Value |
|---|---|---|
| Background | Mode / Color | Custom Color / `05070a` |
| Ambient Light | Source / Color / Energy | Color / `6a7c8c` / 1.0 |
| Reflected Light | Source | Disabled (the probes do it) |
| Tonemap | Mode / Exposure / White | ACES / 1.45 / 6.0 |
| SSR | Max Steps / Fade In / Fade Out / Depth Tolerance | 32 / 0.12 / 2.0 / 0.3 |
| SSAO | Radius / Intensity / Power / Light Affect | 1.2 / 2.6 / 1.5 / 0.2 |
| Glow | Intensity / Bloom / HDR Threshold / Blend Mode | 0.7 / 0.04 / 1.1 / Screen |
| Volumetric Fog | Density / Albedo / Anisotropy / Length | 0.018 / `c4ccd0` / 0.4 / 40 |
| Volumetric Fog | Ambient Inject / Temporal Reprojection Amount | 0.3 / 0.88 |
| Adjustments | Contrast / Saturation | 1.06 / 0.96 |

ACES darkens the middle tones, so a scene that looked right with Linear needs more exposure. If shadows turn pure black, raise ambient energy before you add lights.

**Local steam** is a **FogVolume** with a **FogMaterial**: *Shape* Ellipsoid, *Density* 0.6 to 0.7, *Edge Fade* 0.5, *Density Texture* a NoiseTexture3D of 32 x 32 x 32. `FloorMist` is a flat box, 18 x 0.9 x 20 m, density 0.12, *Height Falloff* 0.6.

**ReflectionProbe**, one per room: size just larger than the room, *Box Projection* on, *Interior* on, *Update Mode* Once, *Ambient Mode* Color `6a7c8c` at 0.9. Without a probe, metal outside the reach of SSR reflects nothing and turns black.

## 6. Lights

| Node | Settings |
|---|---|
| **Moonlight** (DirectionalLight3D) | Rotation -58, 38, 0. Color `9fc0e8`. Energy 1.3. *Angular Distance* 0.5 for shadows that soften with distance. Shadow on, *Blur* 1.2, *Mode* PSSM 2 Splits, *Max Distance* 45. *Volumetric Fog Energy* 2.2 for the shafts under the skylight |
| **Lamps** (SpotLight3D) | Pointing down. Angle 62, *Angle Attenuation* 0.8, *Size* 0.12, *Attenuation* 1.1. Corridor: energy 5.5, range 6.5. Arena: energy 20, range 12. *Volumetric Fog Energy* 1.6. *Distance Fade* on, begin 28 |
| **Small glows** (OmniLight3D) | Energy 1.4 to 1.8, range 4 to 6, no shadow, *Distance Fade* on, begin 25 |

Only five lights cast shadows: the moon, two corridor lamps and two arena lamps. The others are fill, and nobody notices.

`flicker.gd` goes on any lamp that should misbehave. Drag the glowing tube into its *Tube* field so the glass and the light go dark together.

## 7. Global illumination: which one?

| | Good for | On the Deck |
|---|---|---|
| **LightmapGI** | Levels that don't change. The best picture for the least work per frame | First choice for a finished level. Not used here because it needs a bake after each change |
| **VoxelGI** | One closed room with moving lights | See the table above. Bake it once, box around the room, subdivision 128 |
| **SDFGI** | Large outdoor levels, or levels made while playing | See the table above. Leaks light through walls thinner than one cell |
| **Ambient colour + probes + SSAO** | Everything else | What this level ships with |

**LightmapGI, step by step.** Select each `Mesh` that doesn't move: *Geometry > Global Illumination > Mode*: Static. Each mesh needs a second UV set: BoxMesh and CylinderMesh have *Add UV2* in their own properties, imported models have *Meshes > Light Baking > Static Lightmaps* in the Import dock. Set lamps to *Light > Bake Mode* Static, and leave flickering lamps on Dynamic, because a baked lamp can't flicker. Add a **LightmapGI** node, *Quality* Low while trying things and High at the end, *Bounces* 3, *Denoiser* on, then press **Bake Lightmaps** above the 3D view. I haven't baked this level, so I have no measured cost for it.

**VoxelGI:** add the node, *Size* 24 x 9 x 44, position 0, 3.5, 2, *Subdiv* 128, press **Bake VoxelGI**.
**SDFGI:** *Environment > SDFGI > Enabled*, *Cascades* 4, *Min Cell Size* 0.2, *Use Occlusion* on.

## 8. Player and gun

**Player** (CharacterBody3D): *Floor > Snap Length* 0.3, script `player.gd`, and drag `Impacts` into its *Impacts* field.

**Input Map** (*Project Settings > Input Map*):

| Action | Pad | Keyboard and mouse |
|---|---|---|
| move_left / right / forward / back | Left stick, dead zone 0.12 | A / D / W / S |
| look_left / right / up / down | Right stick | The mouse is read directly in the script |
| jump | A | Space |
| sprint | L3 (left stick press) | Shift |
| fire / aim | R2 / L2 | Left / right button |

**A gun that never pokes through walls.** No second camera or viewport is needed. In each material of the gun, set two things:

* *Z Clip Scale*: On, 0.35. The gun is drawn as if it were much nearer, so it passes in front of a wall you stand against.
* *FOV Override*: On, 58. The gun keeps its shape when the view widens or zooms.

Give the gun its own copies of the materials (`gun_steel.tres` and so on), because the setting would do strange things to a wall. Put the gun on visual layer 2 with *Cast Shadow* off.

**Sway, bob and recoil** move only the gun. The shot always starts at the camera, so what's under the crosshair is what gets hit. The gun follows turns on a damped spring (stiffness 190, damping 19): raise the damping for a lighter feel, lower the stiffness for a heavier one.

**Muzzle flash:** `Muzzle` is an OmniLight3D, energy 0, range 7, color `ffbf73`, no shadow, *Cull Mask* layers 1 and 2. The script sets it to 5 on each shot and it's gone after about a twentieth of a second.

**Hits:** `Aim` is a RayCast3D, *Target Position* 0, 0, -120, *Enabled* off. The script calls `force_raycast_update()` only on a shot, so it costs nothing in between and is never a frame old.

## 9. Impacts

`impacts.gd` creates 32 decals and 8 bursts of sparks at the start and reuses them. Creating nodes on each shot causes stutters.

**Sparks** (GPUParticles3D): *Emitting* off, *Amount* 14, *Lifetime* 0.45, *One Shot* on, *Explosiveness* 1, *Fixed FPS* 60. *Process Material* > ParticleProcessMaterial: *Direction* 0, 1, 0, *Spread* 48, *Initial Velocity* 2 to 6.5, *Align Y* on, *Color Ramp* white-yellow to orange to clear. *Draw Pass 1*: BoxMesh 0.008 x 0.075 x 0.008, unshaded, *Vertex Color > Use as Albedo* on.

**Bullet holes** (Decal): *Size* 0.16 x 0.12 x 0.16, albedo and normal texture, *Distance Fade* from 18 m, *Cull Mask* layer 1. A decal projects along its own -Y, so its Y axis must point along the surface normal.

## 10. Shaders

Save each as shown, then make a **ShaderMaterial** and put the file in *Shader*.

### `shaders/glass.gdshader`

*Dirt* needs a seamless NoiseTexture2D (FastNoiseLite, frequency 0.012).

```glsl
shader_type spatial;
// Thick, dirty safety glass: bends what is behind it, reflects at the edges, smeared and scratched.
render_mode blend_mix, depth_draw_opaque, cull_back, specular_schlick_ggx;

uniform sampler2D screen_tex : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform sampler2D dirt : hint_default_black, repeat_enable, filter_linear_mipmap;
uniform vec3 tint : source_color = vec3(0.72, 0.86, 0.84);
uniform float bend : hint_range(0.0, 0.1) = 0.018;
uniform float smear : hint_range(0.0, 1.0) = 0.35;

void fragment() {
	float grime = texture(dirt, UV * 1.7).r;
	float streak = texture(dirt, UV * vec2(9.0, 0.6)).r;
	float dirty = smear * smoothstep(0.45, 0.9, grime * 0.6 + streak * 0.5);
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 5.0);
	vec2 uv = SCREEN_UV + NORMAL.xy * bend + (vec2(grime, streak) - 0.5) * 0.004;
	vec3 behind = textureLod(screen_tex, uv, 0.4 + dirty * 3.0).rgb;
	ALBEDO = vec3(0.10, 0.10, 0.09) * dirty;
	EMISSION = behind * tint * (1.0 - dirty * 0.7) * (1.0 - edge * 0.8);
	ROUGHNESS = mix(0.04, 0.55, dirty);
	SPECULAR = 0.6;
	METALLIC = 0.0;
}
```

### `shaders/shield.gdshader`

Goes on a QuadMesh called `Skin` below a StaticBody3D with `shield_gate.gd`.

```glsl
shader_type spatial;
// Energy barrier: hexagons, a bright line where it meets the world, and a ripple where something hit it.
render_mode blend_add, depth_draw_never, cull_disabled, unshaded, shadows_disabled;

uniform vec3 colour : source_color = vec3(0.25, 0.75, 1.0);
uniform float power : hint_range(0.0, 4.0) = 1.0;
instance uniform vec3 hit_at = vec3(0.0);        // in the barrier's own space
instance uniform float hit_age = 9.0;            // seconds since the last hit
uniform sampler2D depth_tex : hint_depth_texture, repeat_disable, filter_nearest;
varying vec3 here;

void vertex() { here = VERTEX; }

float hexes(vec2 p) {
	const vec2 s = vec2(1.0, 1.7320508);
	vec2 a = mod(p, s) - s * 0.5;
	vec2 b = mod(p - s * 0.5, s) - s * 0.5;
	vec2 g = abs(dot(a, a) < dot(b, b) ? a : b);
	return max(dot(g, normalize(s)), g.x);  // 0.5 on the border of a cell
}

void fragment() {
	float d = hexes(here.xy * 5.0);
	float line = smoothstep(0.44, 0.49, d);
	float rim = pow(1.0 - abs(dot(NORMAL, VIEW)), 2.5);
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(depth_tex, SCREEN_UV).r, 1.0);
	float touch = 1.0 - smoothstep(0.0, 0.35, VERTEX.z - v.z / v.w);
	float r = distance(here, hit_at);
	float wave = exp(-abs(r - hit_age * 4.0) * 5.0) * exp(-hit_age * 3.0) * 4.0;
	float scan = 0.85 + 0.15 * sin(here.y * 40.0 - TIME * 6.0);
	ALBEDO = colour * power * (0.035 + line * (0.10 + wave) + rim * 0.35 + touch * 0.9 + wave * 0.25) * scan;
}
```

### `shaders/hologram.gdshader`

Works on any mesh. *Cast Shadow* off.

```glsl
shader_type spatial;
// A projected figure: scan lines, a rolling band, now and then a tear.
render_mode blend_add, depth_draw_never, cull_back, unshaded, shadows_disabled;

uniform vec3 colour : source_color = vec3(0.35, 0.95, 0.85);
uniform float power = 1.2;
varying vec3 world;

float rnd(float x) { return fract(sin(x * 91.7) * 43758.5); }

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float slice = floor(world.y * 24.0);
	float t = floor(TIME * 9.0);
	float tear = step(0.985, rnd(slice * 0.37 + t));
	VERTEX.x += tear * (rnd(t + slice) - 0.5) * 0.25;
}

void fragment() {
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 1.6);
	float lines = 0.55 + 0.45 * sin(world.y * 320.0);
	float band = smoothstep(0.96, 1.0, sin(world.y * 2.2 - TIME * 1.7));
	float flick = 0.88 + 0.12 * rnd(floor(TIME * 24.0));
	ALBEDO = colour * power * flick * (0.10 + edge * 0.8) * lines + colour * band * 0.5;
}
```

### `shaders/lamp.gdshader`

Goes on the glowing tube of a lamp. `flicker.gd` drives *Level*.

```glsl
shader_type spatial;
// Glowing tube of a lamp. flicker.gd sets "level" for each lamp on its own, so all lamps can share one material.
render_mode unshaded, shadows_disabled;

uniform vec3 colour : source_color = vec3(0.87, 0.92, 1.0);
uniform float power = 5.0;
instance uniform float level : hint_range(0.0, 1.0) = 1.0;

void fragment() {
	float edge = clamp(dot(NORMAL, VIEW), 0.0, 1.0);          // a little dimmer towards the rim, like real glass
	ALBEDO = colour * mix(0.03, power * mix(0.6, 1.0, edge), level);
}
```

## 11. Scripts

### `scripts/player.gd`

```gdscript
extends CharacterBody3D
## First-person controller for a gamepad or mouse and keyboard, with a gun that has weight.

@export_group("Moving")
@export var walk := 4.6
@export var run := 7.4
@export var accel := 42.0
@export var brake := 52.0
@export var air_accel := 12.0
@export var jump_height := 1.1
@export_group("Looking")
@export var mouse_speed := 0.0018
@export var stick_speed := 3.4        ## Radians a second with the stick pushed all the way.
@export var stick_curve := 2.2        ## Above 1: finer control near the middle.
@export_group("Gun")
@export var rounds_per_minute := 620.0
@export var recoil_up := 0.011
@export var sway := 0.035
@export var hip := Vector3(0.125, -0.135, -0.25)
@export var aimed := Vector3(0.0, -0.080, -0.30)

@onready var head: Node3D = $Head
@onready var cam: Camera3D = $Head/Camera3D
@onready var gun: Node3D = $Head/Camera3D/Gun
@onready var muzzle: OmniLight3D = $Head/Camera3D/Gun/Muzzle
@onready var flash: MeshInstance3D = $Head/Camera3D/Gun/Muzzle/Flash
@onready var aim: RayCast3D = $Head/Camera3D/Aim
@export var impacts: Node3D

var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var _cool := 0.0
var _ads := 0.0
var _kick := 0.0          # gun pushed back, springs forward
var _climb := 0.0         # recoil the view still has to give back
var _lag := Vector2.ZERO  # how far the gun trails behind the view
var _lag_v := Vector2.ZERO
var _turned := Vector2.ZERO
var _bob := 0.0
var _dip := 0.0

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	aim.add_exception(self)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_look(event.relative * mouse_speed * lerpf(1.0, 0.6, _ads))
	elif event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED else Input.MOUSE_MODE_CAPTURED

func _look(by: Vector2) -> void:
	rotate_y(-by.x)
	head.rotation.x = clampf(head.rotation.x - by.y, -1.5, 1.5)
	_turned += by

func _physics_process(delta: float) -> void:
	var stick := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var wish := (basis * Vector3(stick.x, 0, stick.y)).limit_length(1.0)
	var top := run if Input.is_action_pressed("sprint") and stick.y < -0.5 and _ads < 0.5 else walk
	top *= lerpf(1.0, 0.6, _ads)
	var flat := Vector3(velocity.x, 0, velocity.z)
	var rate := accel if wish.length() > 0.1 else brake
	flat = flat.move_toward(wish * top, (rate if is_on_floor() else air_accel) * delta)
	var falling := velocity.y
	if is_on_floor():
		falling = -0.5
		if Input.is_action_just_pressed("jump"):
			falling = sqrt(2.0 * _gravity * jump_height)
	else:
		falling -= _gravity * delta
	var was_down := velocity.y
	var was_floor := is_on_floor()
	velocity = Vector3(flat.x, falling, flat.z)
	move_and_slide()
	if is_on_floor() and not was_floor:
		_dip = clampf(-was_down * 0.02, 0.0, 0.25)
	_cool -= delta
	if Input.is_action_pressed("fire") and _cool <= 0.0:
		_shoot()

func _shoot() -> void:
	_cool = 60.0 / rounds_per_minute
	_kick = 1.0
	var up := recoil_up * lerpf(1.0, 0.6, _ads)
	head.rotation.x = clampf(head.rotation.x + up, -1.5, 1.5)
	_climb += up * 0.6
	rotate_y(randf_range(-0.4, 0.4) * up)
	muzzle.light_energy = 5.0
	flash.visible = true
	flash.rotation.z = randf() * TAU
	aim.force_raycast_update()           # up to date this very tick
	if aim.is_colliding():
		var what := aim.get_collider()
		if what and what.has_method("struck"):
			what.struck(aim.get_collision_point())
		elif impacts:
			impacts.hit(aim.get_collision_point(), aim.get_collision_normal())

func _process(delta: float) -> void:
	# Right stick: round dead zone, then a curve, then speed.
	var s := Input.get_vector("look_left", "look_right", "look_up", "look_down", 0.12)
	if s.length() > 0.0:
		_look(s.normalized() * pow(s.length(), stick_curve) * stick_speed * delta * lerpf(1.0, 0.55, _ads))
	_ads = move_toward(_ads, 1.0 if Input.is_action_pressed("aim") else 0.0, delta * 6.5)
	cam.fov = lerpf(75.0, 55.0, smoothstep(0.0, 1.0, _ads))

	# The view comes back down after a burst.
	var back := _climb * minf(1.0, delta * 7.0)
	_climb -= back
	head.rotation.x -= back

	# The gun trails behind turns on a damped spring: heavy, but never where the shot goes.
	var pull := (-_turned / maxf(delta, 0.001)) * sway * 0.02
	_turned = Vector2.ZERO
	pull = pull.limit_length(0.06) * lerpf(1.0, 0.35, _ads)
	_lag_v += ((pull - _lag) * 190.0 - _lag_v * 19.0) * delta
	_lag += _lag_v * delta

	var speed := Vector2(velocity.x, velocity.z).length()
	if is_on_floor():
		_bob += speed * delta * 1.55
	var steps := clampf(speed / run, 0.0, 1.0) * (1.0 - _ads * 0.85)
	_kick = lerpf(_kick, 0.0, minf(1.0, delta * 16.0))
	_dip = lerpf(_dip, 0.0, minf(1.0, delta * 9.0))
	var at := hip.lerp(aimed, smoothstep(0.0, 1.0, _ads))
	at += Vector3(sin(_bob) * 0.014, -absf(cos(_bob)) * 0.012, 0.0) * steps
	at += Vector3(_lag.x, -_lag.y, _kick * 0.05)
	at.y -= _dip * 0.3
	gun.position = at
	gun.rotation = Vector3(_kick * 0.035 - _lag.y * 1.5, _lag.x * 1.8, _lag.x * 1.2)
	cam.position.y = -_dip - absf(sin(_bob * 0.5)) * 0.02 * steps

	muzzle.light_energy = move_toward(muzzle.light_energy, 0.0, delta * 90.0)
	if muzzle.light_energy < 2.5:
		flash.visible = false
```

### `scripts/impacts.gd`

```gdscript
extends Node3D
## Bullet holes and sparks. Everything is made once and reused, so shooting never allocates anything.

@export var holes := 32
@export var bursts := 8
@export var hole_albedo: Texture2D
@export var hole_normal: Texture2D
@export var spark_scene: GPUParticles3D   ## The one in the scene is the pattern the others are copied from.
var _holes: Array[Decal] = []
var _sparks: Array[GPUParticles3D] = []
var _h := 0
var _s := 0

func _ready() -> void:
	for i in holes:
		var d := Decal.new()
		d.size = Vector3(0.16, 0.12, 0.16)
		d.texture_albedo = hole_albedo
		d.texture_normal = hole_normal
		d.distance_fade_enabled = true
		d.distance_fade_begin = 18.0
		d.distance_fade_length = 6.0
		d.cull_mask = 1          # layer 1 is the level: robots, players and the gun are on layer 2
		d.visible = false
		add_child(d)
		_holes.append(d)
	_sparks.append(spark_scene)
	for i in bursts - 1:
		var p := spark_scene.duplicate() as GPUParticles3D
		add_child(p)
		_sparks.append(p)

func hit(at: Vector3, normal: Vector3) -> void:
	if not at.is_finite() or normal.length_squared() < 0.5:
		return
	# A decal projects along its own -Y, so its Y axis has to be the surface normal.
	var side := normal.cross(Vector3.UP if absf(normal.y) < 0.9 else Vector3.RIGHT).normalized()
	var facing := Basis(side, normal, side.cross(normal)).orthonormalized()
	var d := _holes[_h]
	_h = (_h + 1) % _holes.size()
	d.global_transform = Transform3D(facing * Basis(Vector3.UP, randf() * TAU), at)
	d.visible = true
	var p := _sparks[_s]
	_s = (_s + 1) % _sparks.size()
	p.global_transform = Transform3D(facing, at + normal * 0.02)
	p.restart()
```

### `scripts/flicker.gd`

The tube needs `lamp.gdshader`. With a plain glowing material only the light flickers and the tube stays bright.

```gdscript
extends Light3D
## A lamp that is about to give up. Works on SpotLight3D and OmniLight3D.

@export var steady := 0.75          ## Share of the time it behaves.
@export var tube: MeshInstance3D    ## Glowing part that should flicker along.
@export var hum: AudioStreamPlayer3D
var _full := 1.0
var _left := 0.0
var _level := 1.0

func _ready() -> void:
	_full = light_energy
	_left = randf() * 2.0

func _process(delta: float) -> void:
	_left -= delta
	if _left <= 0.0:
		var good := randf() < steady
		_level = 1.0 if good else randf_range(0.0, 0.5)
		_left = randf_range(0.6, 4.0) if good else randf_range(0.03, 0.14)
	light_energy = lerpf(light_energy, _full * _level, minf(1.0, delta * 40.0))
	if tube:
		tube.set_instance_shader_parameter("level", _level)
	if hum:
		hum.volume_db = linear_to_db(0.2 + 0.8 * _level)
```

### `scripts/shield_gate.gd`

```gdscript
extends StaticBody3D
## Tells its shader where and how long ago it was hit.

@onready var skin: MeshInstance3D = $Skin
var _age := 9.0

func struck(at: Vector3) -> void:
	_age = 0.0
	skin.set_instance_shader_parameter("hit_at", skin.to_local(at))

func _process(delta: float) -> void:
	_age += delta
	skin.set_instance_shader_parameter("hit_age", minf(_age, 9.0))
```

## 12. When something looks wrong

| You see | Usually |
|---|---|
| Metal is black | No ReflectionProbe around it, or *Metallic* at 1 with nothing to reflect |
| Everything looks like plastic | Roughness is the same everywhere. Add a roughness texture before you add detail |
| Walls look like camouflage | Noise contrast too high. Put wear at edges and seams, not evenly everywhere |
| Puddles look like holes | They need something to reflect: a lamp, a sign, a bright wall |
| Reflections vanish at the edge of the screen | That's how SSR works. The probe fills in |
| Fog trails behind moving lights | Lower *Temporal Reprojection Amount* to about 0.8 |
| Stripes on lit surfaces | Raise *Shadow > Normal Bias* a little, then *Bias* |
| Shadows float away from objects | *Bias* too high |
| The first shot stutters | The shader is being prepared. Fire one burst out of sight while loading |
