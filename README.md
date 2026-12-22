# Rugby Rivals (v1)

Internal draft. Godot 4 (GDScript) mobile-first rugby match game with desktop playtest controls.

- Original fictional clubs and players (Women's, Men's, and Mixed squads)
- 3–5 minute match vs AI, set pieces, scoring, HUD
- Local Club Builder (`user://`) — no accounts, ads, or IAP
- Publisher metadata: Silver Curve Games (iOS/Amazon) / AiBlockchain (Google Play)

## Run

Open the project in Godot 4.4+ or:

```bash
godot --path .
```

## Headless tests

```bash
godot --headless --path . --script tests/run_tests.gd
```

## Store packaging (internal)

Export presets, icons, privacy policy, listing copy, and Mac upload steps:

- `export_presets.cfg`
- `assets/store/`
- `docs/RELEASE_CHECKLIST.md`
- `docs/STORE_LISTING_APPLE_AND_GOOGLE.md`
- `docs/PRIVACY_POLICY.md`

Regenerate icon sizes after editing the 1024 master:

```bash
python3 tools/generate_icons.py
```

## Guardrail

Internal/draft only. Do not publish, submit, or deploy without explicit owner OK.

See `AGENTS.md` and `docs/GDD_RUGBY_RIVALS.md`.
