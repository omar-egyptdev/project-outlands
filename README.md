# Project Outlands

**Explore. Gather. Craft. Build. Survive.**

Project Outlands is a low-poly first-person 3D survival game built with **Godot 3.6.3 Standard and GLES2**. GLES2 uses OpenGL ES 2.0 and the desktop backend supports old OpenGL 2.1-class hardware. The project targets low-end Windows computers and Android devices.

## Story

The survey ship *Meridian* was steering by the Outlands Light when it went dark. Washed ashore, you follow the journal of its keeper, Elias Ward, learn that the beacon also held the Shore Stalkers in the deep, relight it and face the Broodmother.

Nine chapters, four journal pages, the wreck, the beacon and a final boss. Press **J** (or use the Journal button) to reread the story.

## Platform targets

| Platform | 32-bit | 64-bit |
|---|---|---|
| Windows | x86 executable | x86-64 executable |
| Android ARM | armeabi-v7a APK | arm64-v8a APK |
| Android Intel | x86 APK | x86_64 APK |

The repository has Windows x86 and x86-64 export presets, plus Android ARMv7, ARM64, x86, x86-64 and Universal presets. The Android action builds custom Godot 3.6.3 templates containing all four native ABIs.

## Current playable systems

- Procedurally generated 3D island with grassy hills, sandy beach, ocean, sky and directional sunlight.
- Craftable Stone Spear with a dedicated first-person model; melee hits damage enemies and consume weapon durability.
- Custom low-poly OBJ models for pine trees, rocks, shrubs, hand tools, campfires, construction pieces and the Shore Stalker creature.
- A hand-authored stylized texture atlas for bark, evergreen needles, rock, leaves, berries, lumber, sand and worked metal.
- Original PCM WAV effects for chopping, mining, footsteps, item pickup, construction, campfire fuel, creature impacts and creature vocalization.
- Title menu with New Expedition, Continue and Quit; in-game pause menu with Resume, Save, Main Menu and Quit.
- Hostile Shore Stalkers pursue and attack the player; defeated creatures drop Raw Meat.
- First-person KinematicBody controller with mouse look, WASD movement, jump, sprint, gravity and collision.
- Resource gathering for wood, stone and plant fiber.
- Three-hit trees and stone deposits. Matching tools triple the yield.
- Six-slot hotbar, number keys 1–6, and touchscreen quick slots.
- Procedural low-poly first-person Stone Axe and Stone Pickaxe models with swing animation and crosshair hit feedback.
- Survival meters for health, hunger, thirst and stamina. Sprinting and jumping use stamina; hunger and thirst drain over time.
- Edible Wild Berries restore hunger and a little thirst. A freshwater spring restores thirst.
- Tool durability: 45 axe hits, 60 pickaxe hits. Durability appears in the hotbar and inventory. Matching-tool hits spend one point; tools break at zero.
- 24-slot inventory with 99-item material stacks, atomic add/remove, and item details.
- Versioned local save/load for player position, inventory and tool durability, survival meters, campfire fuel, foundations and attached walls.
- Field recipes for Fiber Rope, Stone Axe, Stone Pickaxe, Campfire Kit, Wood Foundation Kit and Wood Wall Kit.
- Grid-aligned wooden foundations, attachable wall panels, pitched roof panels and interactive doors with collision and duplicate-side protection.
- Doors open and close; opening disables their collision so the player can pass through. Roofs and doors are restored with saved structures.
- Placeable low-poly campfires with a glowing flame, animated firelight, four-minute starting fuel, and wood feeding (+90 seconds per Wood).
- Crafting validates ingredient costs and output space before consuming materials.
- Touch joystick, camera drag, jump, use, inventory and crafting.
- GLES2-compatible 3D materials and mesh primitives.

More building upgrades, additional enemy species, advanced combat animations, more biomes, quests and a broader soundscape remain future milestones. The project includes a saveable island chapter sequence covering gathering, tool crafting, campfire placement, shelter construction and predator hunts. It remains an early-access playable prototype, not a finished commercial game. The current SFX are original synthesized game effects, not recorded real-world Foley.

## Engine setup

Install **Godot 3.6.3 Standard**, not the .NET edition. Do not open and save this project using Godot 4: the scene and project files use Godot 3 format.

Official download: https://godotengine.org/download/archive/3.6.3-stable/

GLES2 is configured in `project.godot`. This is still a 3D game with real meshes, a 3D camera, lighting and physics.

## Controls

| Action | Control |
|---|---|
| Move | W, A, S, D |
| Look | Mouse |
| Jump | Space |
| Sprint | Shift |
| Gather | E |
| Hotbar | 1–6 |
| Inventory | Tab |
| Crafting | C |
| Release/capture mouse | Escape |

Press F5 to save and F9 to load the local save. The inventory screen also includes Save and Load buttons. Saves are stored locally in the user's Godot data directory. Equip the Stone Axe for extra wood or the Stone Pickaxe for extra stone. Craft a Campfire Kit, select it, and aim at open terrain to place a campfire. Look at the campfire and press E with Wood in your inventory to add fuel. Craft a Wood Foundation Kit to place a 3-metre platform on terrain, then craft a Wood Wall Kit and aim at a free side of that foundation to attach a wall.

## Downloads

### Windows

- **Windows x86 (32-bit):** `ProjectOutlands-Windows-x86.zip`
- **Windows x86-64 (64-bit):** `ProjectOutlands-Windows-x86_64.zip`

Each portable ZIP contains the matching `ProjectOutlands.exe`, its `.pck` game-data file, any companion runtime DLLs produced by Godot, and an installation note. Extract the portable ZIP completely, keep all files together, and launch `ProjectOutlands.exe`.

[Download the Windows build artifact (contains both portable ZIPs and the loose EXEs)](https://github.com/omar-egyptdev/project-outlands/actions/runs/51200861222/artifacts/17608032018)

### Android

The Android workflow is currently building the packages. After a successful run, its Artifacts section will contain:

| File | Device architecture |
|---|---|
| `ProjectOutlands-ARMv7.apk` | ARM 32-bit |
| `ProjectOutlands-ARM64.apk` | ARM 64-bit |
| `ProjectOutlands-x86.apk` | Intel x86 32-bit |
| `ProjectOutlands-x86_64.apk` | Intel x86-64 64-bit |
| `ProjectOutlands-Universal.apk` | ARM and Intel, all four ABIs |
| `ProjectOutlands-Universal.xapk` | XAPK bundle containing the Universal APK and manifest |

[Open the current Android build run](https://github.com/omar-egyptdev/project-outlands/actions/runs/51353346051). When it finishes successfully, download `Project-Outlands-Android-APKs-and-XAPK` from the **Artifacts** section at the bottom of that page. Extract the downloaded artifact ZIP to access the APK and XAPK files. An APK installs directly; the XAPK requires an XAPK-compatible installer.

All workflow artifacts are temporary downloads retained for 30 days. They are not stored in the Git repository itself.

## Automated Windows, Android and XAPK builds

Run a build directly: [Windows EXE + ZIP workflow](https://github.com/omar-egyptdev/project-outlands/actions/workflows/build-windows.yml), [Android APK + XAPK workflow](https://github.com/omar-egyptdev/project-outlands/actions/workflows/build-android.yml), or [Build all platforms](https://github.com/omar-egyptdev/project-outlands/actions/workflows/build-all.yml). Open the selected workflow and press **Run workflow** on the `main` branch.

The Windows workflow creates:
- A 32-bit Windows ZIP containing the exported EXE, PCK and any companion runtime files generated by Godot.
- A 64-bit Windows ZIP with the same complete portable folder.
- The EXE files are also uploaded separately for quick access.

Extract the entire ZIP before launching the EXE. Keep the EXE, PCK and any DLLs in the same folder.

The Android workflow compiles Godot 3.6.3 Android templates for ARMv7, ARM64, x86 and x86-64, then exports four architecture-specific APKs and one universal APK. It packages the universal APK into an XAPK archive containing the APK and manifest.json. The APK can be installed directly; the XAPK is a ZIP-based installer bundle and needs an XAPK-compatible installer. The generated key is a temporary debug key for testing, not a Play Store release key.

The combined workflow runs both platform builds when a version tag such as `v0.1.0` is pushed. The two platform workflows can also be run separately from the Actions tab. Build outputs are uploaded as downloadable workflow artifacts. To download them, open the completed workflow run, scroll to the **Artifacts** section at the bottom, and click the artifact ZIP. For a combined build, the Windows artifact is named `Project-Outlands-Windows-x86-and-x64`; the Android artifact is named `Project-Outlands-Android-APKs-and-XAPK`. Extract the downloaded artifact ZIP first. The Windows artifact contains the two portable ZIP packages and loose EXEs; extract the portable ZIP for the complete game folder. The Android artifact contains the architecture-specific APKs, Universal APK and XAPK. Artifacts are retained for 30 days and are not committed to the repository or published as GitHub Releases. On the runner, Windows exports are first written under `build/windows-x86/` and `build/windows-x86_64/`, with the portable ZIPs under `dist/`. Android exports are written under `build/android/` (the five APKs and the Universal XAPK). GitHub Actions uploads those files into the run's Artifacts section; the runner's `build/` and `dist/` folders themselves are temporary and are not browsable in the repository.

## Exporting Windows builds

Open **Project → Export** in Godot 3.6.3. The project includes:
- `Windows x86_64`
- `Windows x86`

Install Godot 3.6.3 export templates in **Editor → Manage Export Templates**. On Linux, both Windows architectures can be exported using those templates. Windows exports produce an executable and a separate PCK file; keep both in the same directory.

## Exporting Android APKs

The Android build workflow compiles custom Godot 3.6.3 templates from source so the generated packages can include ARMv7, ARM64, x86 and x86-64.

Requirements:
- JDK 17
- Android SDK
- Android NDK r23c, version 23.2.8568313
- Python 3 and SCons
- Git and Gradle (Gradle wrapper is included in the Godot source)

Example on Linux/Codespaces:

```bash
export ANDROID_SDK_ROOT="$HOME/Android/Sdk"
./scripts/build_android_templates.sh
```

The script builds release and debug templates for ARMv7, ARM64, x86 and x86-64, then packages the four ABIs into Godot Android templates at `build/android/android_release.apk` and `build/android/android_debug.apk`.

The available APK presets are:
- `Android ARMv7 32-bit`
- `Android ARM64 64-bit`
- `Android x86 32-bit`
- `Android x86_64 64-bit`
- `Android Universal (ARM and Intel)`

Export with the presets in **Project → Export**. You can also export the two Windows builds and all Android presets using:

```bash
./scripts/export_all.sh
```

The automated workflow installs the Android SDK/NDK, configures Godot, and generates a temporary debug key for installable test builds. Do not commit private release keystores or passwords. A Play Store release needs a private, persistent release keystore.

## Automated validation

GitHub Actions installs Godot 3.6.3 and runs:
1. Project import and script parsing.
2. Inventory, crafting, gathering and durability regression tests.
3. A headless boot of the 3D island scene.

This verifies code and startup, not visual appearance, GPU compatibility on every device, actual performance, or store signing. Interactive testing is still required on a Windows PC and Android devices.

## Development with Codespaces

Codespaces can run the Godot headless validation and compile Android templates when the required SDK/NDK packages are installed. It does not provide a normal desktop window for interactive 3D play. For visual testing, use the Godot 3.6.3 desktop editor on a target computer.

## Project structure

```
project-outlands/
├── project.godot
├── export_presets.cfg
├── scenes/
│   ├── main.tscn
│   └── player.tscn
├── scripts/
│   ├── build_android_templates.sh
│   ├── building_placer.gd
│   ├── export_all.sh
│   ├── first_person_tool_view.gd
│   ├── crafting_manager.gd
│   ├── harvestable.gd
│   ├── hud.gd
│   ├── inventory_manager.gd
│   ├── item_database.gd
│   ├── main.gd
│   ├── mobile_controls.gd
│   ├── player_controller.gd
│   └── recipe_database.gd
└── tests/
    ├── inventory_test.tscn
    ├── test_actor.gd
    └── test_inventory_manager.gd
```


## Audio asset generation

Project Outlands uses original, locally generated game audio rather than external sound downloads. The layered effects and looping shoreline ambience can be regenerated with Python 3 (standard library only):

```bash
python3 scripts/generate_audio_assets.py
```

The Windows and Android release workflows generate these assets automatically before importing and exporting the project.
