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

{{cost}}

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

{{shaders/glass.gdshader}}

### `shaders/shield.gdshader`

Goes on a QuadMesh called `Skin` below a StaticBody3D with `shield_gate.gd`.

{{shaders/shield.gdshader}}

### `shaders/hologram.gdshader`

Works on any mesh. *Cast Shadow* off.

{{shaders/hologram.gdshader}}

### `shaders/lamp.gdshader`

Goes on the glowing tube of a lamp. `flicker.gd` drives *Level*.

{{shaders/lamp.gdshader}}

## 11. Scripts

### `scripts/player.gd`

{{scripts/player.gd}}

### `scripts/impacts.gd`

{{scripts/impacts.gd}}

### `scripts/flicker.gd`

The tube needs `lamp.gdshader`. With a plain glowing material only the light flickers and the tube stays bright.

{{scripts/flicker.gd}}

### `scripts/shield_gate.gd`

{{scripts/shield_gate.gd}}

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
