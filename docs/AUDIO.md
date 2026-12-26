# Audio

All WAVs in `sounds/` are original locally generated procedural PCM audio. Regenerate them with:

```powershell
python tools/generate_sounds.py
```

`AudioManager` owns independent SFX and Music buses, an eight-voice effects pool, an impact cooldown, volume/pitch variation, master mute, and settings persistence in `user://carrom_settings.cfg`.

| Cue | Trigger |
| --- | --- |
| shot | Human or computer striker release; gain follows shot power |
| coin_hit | Striker/coin or coin/coin impact; gain and pitch follow impact |
| rail | Striker or coin rail rebound; gain follows impact |
| pocket | Normal coin pocket |
| queen | Queen pocket |
| pull | Throttled while the player drags to aim |
| button | Main menu and board controls |
| turn | Settled shot changes the active player |
| foul | Settled striker foul |
| win / lose | Match result |
| background | Quiet looping menu/game ambience |

`tests/test_audio.gd` verifies all twelve WAVs load and all eleven one-shot cues can be queued. The headless environment has no audible output, so listening quality still needs manual desktop review.
