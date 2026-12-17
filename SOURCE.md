# Dead Air Remastered

Open game/project.godot with Godot 4.8 Standard and press F5. Everything needed to play is in game/. No package installation or external service is required. The main scene builds the station, animated crew, Listener, Weaver, lighting and interface at runtime. The editor viewport starts empty.

## Project guide

- main.gd handles menus, local control, connection lifecycle, host updates and client prediction.
- sim.gd contains the fixed deck plan, shared rules, grid collision, tracking, pathfinding, rescue and extraction. Distances are metres. The second axis of simulation positions corresponds to 3D Z.
- world.gd builds the environment, characters and props. The desktop renderer uses Forward+. The surface and patina shaders handle the deck, architecture and weathered equipment. The CRT and steam shaders animate the relay monitors and vent plumes. The screen shader adds grain and distortion.
- ui.gd draws the HUD and menus. sound.gd mixes the cues and spatial footfalls.

To iterate on the map, edit MAP and SPOTS together. Each console sits against the north wall of its cell. The host runs the simulation, accepts client input and broadcasts compressed snapshots. Both sides must have matching scripts and RPC definitions. Test on loopback by opening two copies and joining 127.0.0.1.

## Build and tests

Run the following from the directory containing this file. Use Godot 4.8 with matching export templates for desktop releases. On Windows, substitute your Godot console executable for godot.

```
godot --headless --path game --import
godot --headless --path game --script ../tests.gd
mkdir dist
godot --headless --path game --export-release Windows
godot --headless --path game --export-release Linux
```

The tests check all possible relay sites, revival, synchronization encoding, focus, tuning, lift conditions and both solo captures. The export presets embed the game data in each executable. Include the engine notices, font licenses and PLAY.txt when sharing a build.

The optional assets.py generator uses Python with numpy, scipy and Pillow. Run it from this directory only if you want to regenerate the procedural textures and synthesized sounds. It overwrites the corresponding art and audio files. The generated files are already included.


## Art pipeline

The mesh and material sources are in tools/. The project already includes all generated assets. To rebuild the art from the archive root, install numpy, scipy, Pillow, scikit-image and fast-simplification in a Python environment. Then run these scripts individually.

```
python tools/surfaces.py
python tools/modules.py
python tools/rooms.py
python tools/equipment.py
python tools/crew.py
python tools/listener.py
```

The generators use foundry.py for geometry and write files to game/art and game/models. Each .meshdata file contains two little-endian int32 counts for vertices and indices, followed by separate float32 arrays for positions, normals, colors with edge wear and material parameters, then int32 triangle indices. Keep the .meshdata export filter enabled in both presets.

## Local co-op checks

On Linux with Godot on the path, run `bash qa/test.sh` for four peers and pings or `bash qa/duo.sh` for a simulated two-player shift. These tests need UDP port 27606 free. The two bots make independent decisions and can lose. The final two numbers on a FINISHED line give locked relay count and result. A result of 1 means extraction succeeded.

## Monster selection

The host chooses the monster and the difficulty on the title screen or in the lobby. The choices are stored locally and copied to each fresh simulation. Snapshots include the monster, difficulty, crouch and rush timers. The host alone simulates rush direction, cooldown and collisions. The Weaver builds its meshes in game/weaver.gd and generates its attack cue in game/sound.gd. The field manual and PLAY.txt cover the controls.

## Difficulty

Four levels cycle from the DIFFICULTY button above the monster choice: EASY, MEDIUM, HARD and NIGHTMARE. Medium reproduces the 1.3 tuning, so the bots and tests keep their baseline. The table in sim.gd sets wake delay, hunt and wander speed, lamp and dark sight ranges, the pause after a capture, the revival grace, and the Weaver leap distance, leap speed and windup time. Nightmare removes the solo emergency recall. Run `godot --headless --path game --script ../qa/difficulty.gd` to check the defaults, snapshot transfer, wake timing and solo recall rules.

Run `bash qa/test.sh` for simulation checks and a four-player selection test. Use matching 1.4 builds for multiplayer.

## Weaver movement

The host tracks the body centre on the station grid and sends the surface, elevation, orientation and attack time in snapshots. The Weaver climbs beside solid walls, follows their length and turns onto the underside of the service racks. It chooses a landing point before the warning sound. A drop cannot capture an operator until the Weaver reaches the floor. Pinning uses a three-dimensional cone while climbing or diving.

Each client animates the eight legs locally. In `game/weaver_leg.gd` each foot holds a world-space contact while the six links bend. Alternating groups release, swing and replant as the torso moves. The rig probes the floor, wall, rack or intervening prop and checks the path of each link. `game/footholds.gd` caches triangle meshes for static pieces and rebuilds the relay list between rounds. Moving fan blades and loose debris are excluded. These visual adjustments leave the host's movement and capture rules unchanged.

Run `godot --headless --path game --script ../qa/legs.gd` for the stance, walking, valve bank, climb and landing checks. Append `-- sweep` to sample all climb routes. The crossing check follows each link's centre line. It cannot detect every graze by the coat or the outside of a joint.

Run `godot --headless --path game --script ../qa/surfaces.gd` to check wall clearance, rotation, overhead pursuit, aiming, synchronized poses and dodging. The four-player and late-join tests also check wall and ceiling orientation.

## Weaver footfalls

Each client plays a short 3D claw tap when a swinging leg finds support. The rig sends the foot position, surface normal and stride length to the local audio mixer. The eight samples have staggered attacks to separate legs landing on the same frame. Wall and ceiling contacts sound brighter. The attack warning and heavy drop impact have their own cues. No footstep packets are required.

Run `godot --headless --path game --script ../qa/footfalls.gd` to check all eight feet, sound positions, surface transitions, silence during holds and rapid steps at low frame rates.

## Weaver materials

The Weaver uses a matte coat shader and separate glossy corneas. The eyes reflect scene lighting and have no emission. The model builds tapered hairs once using a private seeded random generator. Each group of leg segments shares its mesh across all eight legs. Run `godot --headless --path game --script ../qa/coat.gd` to check strand counts, mesh reuse and the absence of attached lights.

## Mouse input

Run `bash qa/sensitivity.sh` on Linux to check the menu controls, both camera axes and persistence across launches with an isolated settings file. The HUD displays integer percentages. The settings file retains the existing multiplier format, where 1.0 means 100%. Mouse look uses screen_relative so viewport stretch does not affect the rotation per mouse count.

## Human Listener sculpt

The Listener now uses six anatomical signed-distance meshes with a gaunt human face, recessed non-emissive eyes, hands, and worn trousers and shoes. The original creature meshes remain available as legacy assets. Regenerate the new meshes from the repository root with `node tools/listener_human.cjs` (no packages required). The compact meshdata variant starts with magic 0x484d0001 and two uint32 counts, then 13 bytes per vertex (three signed int16 positions in units of 1/8192 m, three signed int8 normals, three uint8 colors, one uint8 roughness), followed by uint16 indices. The existing loader still supports the legacy format. The host simulation and monster rules are unchanged.
