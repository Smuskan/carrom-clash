# Architecture

The project is a small Godot 4 application with three runtime scripts:

- `scripts/main.gd` builds the home, setup, Settings and About screens and launches the game scene.
- `scripts/carrom_board.gd` owns board rendering, input, piece simulation, turn/rule resolution, computer shot selection and match overlays.
- `scripts/audio_manager.gd` loads the included sounds, manages audio buses and saves local audio preferences.

`scenes/main.tscn` and `scenes/game.tscn` are lightweight scene roots. The game uses a custom 2D simulation rather than external physics or networking libraries. Tests are standalone Godot `SceneTree` scripts under `tests/`.

There is no networking implementation or configured service. An authoritative online mode would need a separate design and server before it can be described as a project feature.
