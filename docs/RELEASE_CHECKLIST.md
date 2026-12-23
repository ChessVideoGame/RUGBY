# RUGBY RAGE v1.0.0 — Mac release checklist

Internal draft. Do **not** publish, submit, or deploy until the owner explicitly OKs the upload.

This page is the copy-paste path from a Mac: pull, open Godot, export, then upload yourself.

Use **Godot 4.8** so Gradle targets API 36 (Google Play requirement for new apps as of 31 August 2026). iOS export needs macOS + Xcode.

Orientation is **landscape** (`project.godot` → `window/handheld/orientation=4`, viewport 1280×720).

---

## 1. Pull `main` and open in Godot 4

```bash
cd /path/to/RUGBY
git checkout main
git pull origin main
```

1. Install Godot 4.8+.
2. In Godot: **Editor → Manage Export Templates** and install the matching templates.
3. **Import** or open `project.godot`.
4. Optional smoke test:

```bash
godot --headless --path . --script tests/run_tests.gd
```

---

## 2. Swap in an edited icon (optional)

Master file (edit this one):

```
assets/store/ios_app_store_icon_1024.png
```

Rules for the master:

- 1024×1024
- RGB PNG
- **No alpha / transparency** (App Store rejects alpha on the 1024 icon)
- Full-bleed square; Apple applies the rounded mask

Regenerate every iOS size, Android launcher / adaptive / Play icon, and `assets/ui/icon.png`:

```bash
python3 -m pip install pillow
python3 tools/generate_icons.py
```

That command reads the current 1024 master. It does **not** redraw the original art unless you pass `--redraw-master`.

To keep a hand-edited feature graphic:

```bash
python3 tools/generate_icons.py --keep-feature
```

Feature graphic path:

```
assets/store/google_play_feature_graphic_1024x500.png
```

Project icon wiring: `project.godot` → `config/icon="res://assets/ui/icon.png"`.

---

## 3. iOS: export Xcode project → Team ID → Archive

### One-time Apple setup

1. Enroll at [developer.apple.com](https://developer.apple.com).
2. Copy the 10-character **Team ID** (Membership details).
3. In Xcode: **Settings → Accounts** and sign in.
4. Create the App ID `com.rugbyrage.game` if Xcode does not create it automatically.
5. In App Store Connect, create the app **RUGBY RAGE** with that bundle ID.

### Plug in the Team ID

`export_presets.cfg` leaves this blank on purpose:

```
application/app_store_team_id=""
```

In Godot: **Project → Export → iOS → Application → App Store Team ID**. Paste the 10-character ID. Do not paste the team name.

Godot refuses to export iOS while Team ID is empty.

### Export

1. **Project → Export → iOS**.
2. Confirm Bundle Identifier `com.rugbyrage.game`.
3. Confirm Short Version `1.0.0` and Version/Build `1` (Godot **Version** maps to Xcode **Build** / `CFBundleVersion`; **Short Version** maps to Xcode **Version**).
4. Export to `build/ios/RugbyRage.xcodeproj` (Export Project).
5. Open `build/ios/RugbyRage.xcodeproj` in Xcode.
6. Select the RUGBY RAGE target → **Signing & Capabilities**.
7. Check **Automatically manage signing** and pick your Team.
8. Destination: **Any iOS Device (arm64)**.
9. **Product → Archive**.
10. Organizer → **Distribute App** → **App Store Connect** → Upload.

No camera, microphone, location, tracking, ads, or IAP entitlements are enabled in the preset.

---

## 4. Android: release keystore → signed `.aab` → Play Console

Never commit the keystore or passwords. `export_presets.cfg` leaves these blank:

```
keystore/release=""
keystore/release_user=""
keystore/release_password=""
```

### Create the keystore once (Terminal on the Mac)

```bash
mkdir -p "$HOME/keystores"
keytool -genkeypair -v \
  -keystore "$HOME/keystores/rugbyrage-upload.jks" \
  -alias rugbyrage \
  -keyalg RSA -keysize 2048 -validity 10000
```

Store the keystore and passwords in a password manager. Losing them blocks updates.

### Godot Android setup

1. Install Android Studio, SDK Platform 36, Build-Tools, and a JDK 17.
2. Godot **Editor → Editor Settings → Export → Android**: set SDK path, debug keystore (Godot can create one), and `jarsigner` / `adb` if asked.
3. **Project → Install Android Build Template** (required because the preset uses Gradle + AAB).
4. **Project → Export → Android**:
   - Unique Name: `com.rugbyrage.game`
   - Export Format: Android App Bundle
   - Use Gradle Build: On
   - Version Code `1`, Version Name `1.0.0`
   - Min SDK `24`, Target SDK `36`
   - Keystore Release: `$HOME/keystores/rugbyrage-upload.jks`
   - User: `rugbyrage`
   - Password: the password you chose
5. Export `build/android/RugbyRage.aab`.

You can also pass secrets without writing them into the repo:

```bash
export GODOT_ANDROID_KEYSTORE_RELEASE_PATH="$HOME/keystores/rugbyrage-upload.jks"
export GODOT_ANDROID_KEYSTORE_RELEASE_USER="rugbyrage"
export GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD="YOUR_PASSWORD"
```

### Play Console

1. Create the app **RUGBY RAGE**.
2. Package name is provisionally `com.rugbyrage.game`. Swap it in one step with `branding/app_id.txt` and `python3 tools/apply_app_id.py` when the final Bundle ID arrives.
3. Upload `RugbyRage.aab` to Internal testing first.
4. Paste listing copy from `docs/STORE_LISTING_APPLE_AND_GOOGLE.md`.
5. Upload `assets/store/android_play_icon_512.png` and `assets/store/google_play_feature_graphic_1024x500.png`.
6. Data safety: **Data Not Collected**.
7. Privacy policy URL: see step 5.

---

## 5. Host the privacy policy

1. Replace `[SUPPORT_EMAIL]` in:
   - `docs/privacy-policy.html`
   - `docs/PRIVACY_POLICY.md`
2. Commit and push that edit to `main` only after owner OK.
3. GitHub → repo **Settings → Pages**:
   - Source: Deploy from a branch
   - Branch: `main`
   - Folder: `/docs`
4. After Pages publishes, open:

```
https://chessvideogame.github.io/RUGBY/privacy-policy.html
```

5. Paste that URL into App Store Connect and Google Play Console.

If you do not want GitHub Pages, host `docs/privacy-policy.html` on any public HTTPS URL and paste that URL instead.

---

## Store listing files

- Copy: `docs/STORE_LISTING_APPLE_AND_GOOGLE.md`
- Policy: `docs/PRIVACY_POLICY.md` and `docs/privacy-policy.html`
- Icons: `assets/store/`

Paste only the public listing fields. Keep publisher account names and prices out of consumer-facing description and keyword boxes.
