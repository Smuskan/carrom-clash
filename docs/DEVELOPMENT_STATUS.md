# Development status

This file records the current implementation and the gaps that remain. A passing unit check is not a claim of full manual or official-rules verification.

## Implemented

- Godot 4 project with menu, computer-difficulty selection, local two-player setup, gameplay, Settings and About screens.
- Striker placement, pull-back aiming and power-scaled shots.
- Custom 2D piece simulation with striker/coin contacts, board rails, friction, adaptive substeps and swept pocket checks.
- Turn resolution after motion settles, normal coin scoring, extra turns, striker foul handling, queen cover and a winner panel.
- Easy, Medium and Hard computer shot-selection behaviours with bounded power.
- Twelve locally generated WAV assets, separate music/effects settings, mute and persisted audio preferences.
- UI and gameplay checks in `tests/`.

## Not implemented or not fully verified

- Online rooms, networking, authoritative server, disconnect recovery and device-to-device play.
- Full official Carrom rule certification and exhaustive rule-edge coverage.
- Strategic AI with simulated bank shots, defence or full-match evaluation.
- Match history, saved-match resume and phone vibration.
- Windows export, installer and clean-machine release validation.
- Full manual matches, subjective audio review and visual QA at multiple window sizes.

## Current physics tuning

- Maximum striker speed: 1800 px/s. Pull distance is scaled by 5 px/s per screen pixel and capped at 360 px.
- Friction retention: 0.989 per 60 Hz tick above 220 px/s; 0.90 below that threshold. Pieces stop below 7 px/s.
- Wall restitution: 0.86. Coin and striker-to-coin restitution: 0.90.
- Adaptive substep target: 0.65 coin radii, with at most 32 substeps per physics tick.

## Environment

- Tested with Godot 4.8 on Windows using OpenGL 3.3 / Intel Iris Xe.
- Godot reports a Windows root-certificate-store warning in this environment. Local offline play does not need certificates; online transport has not been implemented or tested.
