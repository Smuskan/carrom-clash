# Carrom

A digital take on the tabletop classic, built with Godot 4.8. Set the striker, judge the angle and power, and play a quick match against the computer or a friend at the same screen.

## Inside the game

![Carrom home screen, computer setup, gameplay board and audio settings](docs/images/inside-the-game.png)

## Why I built it

I'm Muskan, and I built Carrom to bring a familiar board game to a digital table while exploring striker control, piece collisions and game-state logic in Godot.

## Features

- Play against the computer on Easy, Medium or Hard, or take turns in local two-player mode.
- Place and aim the striker, control shot power, and watch coins collide, bounce, slow down and drop into pockets.
- Track turns and scores with queen-cover and striker-foul handling.
- Adjust music and effects independently; audio preferences are saved locally.
- Use pause, restart and menu controls during a match.

The game uses a simplified singles ruleset. It has not been validated as a complete official Carrom rules implementation. Online multiplayer and a packaged Windows installer are not included.

## Run the game

1. Install Godot 4.8 Standard for your operating system.
2. In the Godot Project Manager, import this folder by selecting `project.godot`.
3. Open the project and press **F5** to run the configured main scene.

The project has no external runtime packages. WAV sound files are included. The optional sound generator uses Python's standard library:

```powershell
python tools/generate_sounds.py
```

## Controls

- Drag the striker along your baseline to position it.
- Click and hold the striker, pull back from the direction you want to shoot, then release. A longer pull adds power.
- Press **Escape** to pause or resume.
- Use the in-game icons to restart or return to the menu; both actions ask for confirmation.

## Technology and project layout

Godot 4.8, GDScript, custom 2D piece simulation, SVG UI icons and generated PCM WAV audio. No third-party runtime libraries are required.

```text
assets/icons/   Local SVG interface icons
docs/           Project notes and gameplay preview
scenes/         Main menu and game scene roots
scripts/        Menus, board simulation and audio manager
sounds/         Included WAV sound effects and music
tests/          Godot SceneTree regression checks
tools/          Local sound-generation script
```

Run a focused check from the project folder with Godot's command-line executable:

```powershell
godot --headless --path . --script res://tests/test_turns.gd
```

## Possible next steps

Online rooms with an authoritative server, broader rules coverage, additional board presentation, and a tested Windows export/installer are future work.

## License

The project license is all rights reserved; see [LICENSE](LICENSE) before reuse or redistribution. The bundled Material Symbols are covered separately as described in [THIRD_PARTY_LICENSES.md](THIRD_PARTY_LICENSES.md).
