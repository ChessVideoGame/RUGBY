# RUGBY RAGE (v1.0.0)

Internal draft. Godot 4 (GDScript) mobile-first rugby match game with desktop playtest controls.

- Original fictional clubs and players (Women's, Men's, and Mixed squads)
- 3–5 minute match vs a computer opponent, set pieces, scoring, HUD
- Local Club Builder (`user://rugby_rage_save.json`) — no accounts, ads, or IAP
- Offline paid game
- Application id: `com.rugbyrage.lol.rugbyrage`
- Website: `https://rugbyrage.lol/`
- Privacy policy: `https://rugbyrage.lol/privacy-policy`

## Run

Open the project in Godot 4.8+ or:

```bash
godot --path .
```

## Headless tests

```bash
godot --headless --path . --script tests/run_tests.gd
```

## Swap the application id

Both stores use `com.rugbyrage.lol.rugbyrage`. Change it in one step if needed:

```bash
echo com.example.finalid > branding/app_id.txt
python3 tools/apply_app_id.py
```

## Store packaging (internal)

Export presets, icons, privacy policy, listing copy, and upload steps:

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

See `AGENTS.md` and `docs/GDD_RUGBY_RAGE.md`.
