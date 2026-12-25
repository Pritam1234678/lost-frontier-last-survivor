# Lost Frontier: The Last Survivor

An offline 3D third-person survival adventure game for Android built with **Godot 4.4** (GL Compatibility / OpenGL ES 3.0).

## Features
- **100% Offline** — No internet connection, no login, no ads, no tracking.
- **5 Connected Island Zones**:
  1. **Crash Landing Forest** — Wrecked helicopter, abandoned campsite, river bridge, starter supplies.
  2. **Abandoned Village** — Ruined houses, truck wreck, radio tower, Hunting Bow & Axe.
  3. **Military Outpost** — Perimeter walls, guard towers, shipping containers, Pistol & Rifle, intel terminal.
  4. **Dark Forest** — Dense foggy pines, glowing crystals, Research Cores, hidden cave passage.
  5. **Secret Research Facility** — Concrete bunker, glowing cryo pods, lab log, **Subject 09 Boss**, and Escape Beacon.
- **Survival System** — Health, Hunger, Stamina, dynamic Day/Night cycle, warm deployable Campfires.
- **Combat & Weapons** — Knife, Crafted Axe, Heavy Sledgehammer, Hunting Bow, Tactical Pistol, Assault Rifle.
- **Enemy AI** — Infected Walker, Fast Mutant, Armored Guard (ranged), and Subject 09 Boss (multi-pattern attacks).
- **Crafting & Inventory** — Collect Wood, Stone, Scrap, Cloth, Herbs, Food, Berries, and Research Cores; craft Bandages, Health Kits, Arrows, Campfire Kits, Axe, Bow, Sledgehammer, and Ammo.
- **10 Main Story Missions + 3 Side Quests** with XP, leveling, and live objective sky-beam beacon.
- **Local Save/Load** — Auto-saves on mission completion and every 45 seconds, plus manual Save in the Pause menu.

## Controls (Android Landscape Touch)
- **Left Thumb**: Virtual Movement Joystick
- **Right Screen Drag**: Camera Look / Orbit
- **ATK**: Melee Swing / Fire Weapon
- **JUMP**: Jump
- **RLD**: Reload Ranged Weapon
- **WPN**: Switch Owned Weapon
- **RUN / DUCK**: Toggle Sprint / Crouch
- **Quick Slots (Bottom)**: Use Ration Pack, Bandage, Health Kit, or Place Campfire
- **USE Prompt**: Pick up items or interact with terminals, campfires, radio tower, cave, and escape beacon
- **Top Right**: Pause (`II`), Backpack (`BAG`), Crafting (`CRAFT`), Live Mini-map & Mission Tracker

*(Desktop testing fallback: `WASD` move, `Space` jump, `Shift` sprint, `C` crouch, `F` attack, `R` reload, `Q` switch weapon, `E` interact, `Esc` pause.)*

## Build & Installation
1. Copy `build/LostFrontier.apk` to your ARM64 Android smartphone.
2. Open the APK file on your phone and allow installation from unknown sources if prompted.
3. Launch **Lost Frontier** and tap **NEW GAME**.

## Rebuilding from Source
```bash
godot --headless --path /home/antigravity/lost_frontier --import
godot --headless --path /home/antigravity/lost_frontier --export-debug "Android" build/LostFrontier.apk
```
