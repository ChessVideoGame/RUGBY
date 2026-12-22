# Rugby Rivals assets

Original 2D transparent sprites, UI, crests, and procedural WAV SFX for v1. The game runs out of the box with these files.

## Nano Banana 3 drop-in

If you later generate transparent 2D sprites or UI with Nano Banana 3, keep the same filenames and approximate canvas sizes so scenes keep working:

| File | Size | Notes |
| --- | --- | --- |
| `sprites/player_female_*.png` | 96×128 | Idle, run, sprint, pass, tackle |
| `sprites/player_male_*.png` | 96×128 | Distinct male silhouette |
| `sprites/player_*_var0-3.png` | 96×128 | Hair / skin variants |
| `sprites/ball.png` | 48×32 | Match ball |
| `sprites/shadow.png` | 64×24 | Soft ground shadow |
| `sprites/posts.png` | 64×96 | Goal posts |
| `ui/icon.png` | 256×256 | App icon (generated from the store master) |
| `store/ios_app_store_icon_1024.png` | 1024×1024 RGB, no alpha | App Store master icon |
| `store/android_play_icon_512.png` | 512×512 | Google Play icon |
| `store/google_play_feature_graphic_1024x500.png` | 1024×500 RGB | Play feature graphic |
| `ui/panel.png` / `ui/button.png` | UI chrome | Optional replacements |
| `crests/crest_*.png` | 128×128 | shield, circle, chevron, star |

Use **transparent PNG**. Kit color is modulated in-engine from Club Builder primaries, so keep jerseys light/neutral.

Regenerate the built-in set with:

```bash
python3 tools/generate_assets.py
```

After editing `assets/store/ios_app_store_icon_1024.png`, regenerate every store size:

```bash
python3 tools/generate_icons.py
```

Do not import real club crests, athlete likenesses, or trademarked marks.
