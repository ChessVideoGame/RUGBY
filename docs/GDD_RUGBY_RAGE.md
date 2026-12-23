# RUGBY RAGE — Game Design Document (v1.0.0)

**Status:** Internal / draft  
**Engine:** Godot 4 (GDScript)  
**Platforms:** Mobile-first (touch) with desktop mouse/keyboard playtest  
**Monetization (v1):** Paid offline game — no accounts, no ads, no IAP

---

## 1. High concept

RUGBY RAGE is a pick-up-and-play 2D rugby match game. You coach and control an original fictional club through a short, punchy 3–5 minute match against a computer opponent. Play calls, phase attack, tackles, rucks, scrums, and lineouts sit on a readable top-down / angled pitch built for phones and for quick desktop playtests.

The fantasy is club rugby with personality: build a kit, pick a Women's, Men's, or Mixed squad of fictional athletes, call the next phase, and finish tries under a ticking clock.

---

## 2. Design pillars

1. **Short matches, real rugby shape.** Kickoff, phases, contact, set pieces, and a scoreboard — compressed into a mobile session.
2. **Readable on a phone.** Bold HUD, large play-call buttons, swipe and tap verbs, and distinct player silhouettes.
3. **Everyone on the pitch.** Female and male fictional players, selectable as Women's, Men's, or Mixed squads.
4. **Original world only.** Fictional clubs, athletes, crests, and tournaments. No real leagues, federations, athletes, or trademarked competition names.
5. **Offline v1.** Local save only. No accounts, ads, or purchases.

---

## 3. Original world

### Tournaments (fictional)

- **Continental Cup** — regional club showpiece.
- **Southern Championship** — invitational circuit for rising clubs.
- **Harbor Shield** — midweek cup used in exhibition blurbs.

### Default clubs (fictional)

| Club | Style |
| --- | --- |
| Rage RFC | Player club (Club Builder default) |
| Harbor Hawks | Wide-running backs |
| Ironwood United | Heavy forward pack |
| Coastal Comets | Kick-and-chase |
| Red Mesa RFC | Direct crash ball |
| Northbridge Athletic | Balanced phase side |

Club Builder lets the player rename the home club and recolor the kit. Opponent names stay fictional.

---

## 4. Players and squads

### Squad modes

- **Women's** — 15 female fictional players.
- **Men's** — 15 male fictional players.
- **Mixed** — a 15-player side with both female and male players across the pack and backline.

Squad mode is chosen in Club Builder and Match Select and stored locally.

### Positions

Forwards (1–8), Scrum-Half, Fly-Half, Centers, Wingers, Fullback.

### Stats

Each player has **Speed**, **Strength**, **Handling**, and **Kicking** (roughly 40–95).

### Signature abilities (examples)

| Ability | Effect |
| --- | --- |
| Finishing | Burst of pace inside the final 20 m |
| Iron Bind | Bonus to ruck contest strength |
| Booming Boot | Extra kick distance on territory kicks, conversions, and drop goals |
| Quick Hands | Wider, safer pass window |
| Low Tackle | Stronger dive-tackle success |
| High Ball | Better lineout take |

### Visual identity

Female and male players use distinct original silhouettes, hairstyles, and kit styling so squad mode is readable at a glance. Sprites are original 2D transparent art. The pipeline accepts drop-in sprite sheets without changing gameplay code.

---

## 5. Club Builder

Local-only customization saved under `user://rugby_rage_save.json`:

- Club name
- Primary / secondary / accent kit colors
- Crest style (shield, circle, chevron, star — original geometric marks)
- Squad mode (Women's / Men's / Mixed)

No login. No cloud profile.

---

## 6. Match loop (3–5 minutes)

Configurable match length: **3, 4, or 5 minutes**, split into **two halves**. Default is 4 minutes.

### 6.1 Kickoff and play selection

After kickoff (and after most phase resets) the attacking side calls one of four tactics:

| Play | Intent |
| --- | --- |
| **Pod Attack** | Tight forward pods, short gain-line carries |
| **Wide Spread** | Ball to the backline, stretch the defense |
| **Kick for Territory** | Fly-half or fullback kicks for field position |
| **Forward Drive** | Pick-and-go, crash ball, recycle quickly |

The computer opponent calls its own plays and adapts: kick when pinned, spread when ahead in space, drive when close to the line.

### 6.2 Phase play

**Attack (player in possession)**

| Verb | Touch | Desktop |
| --- | --- | --- |
| Pass to nearest backline teammate | Swipe Left / Right | A/D, Left/Right, or drag |
| Sprint burst (stamina) | Swipe Up | W or Shift |
| Sidestep / dummy (timing) | Swipe Down | S |
| Charge into contact (bump-off) | Tap | Space or Click |

**Defense**

| Verb | Touch | Desktop |
| --- | --- | --- |
| Switch active defender | Tap defender | Tab or Click |
| Dive tackle | Swipe toward ball carrier | Space or Click |
| Jackal attempt at ruck | Hold + release | E |

On-screen buttons mirror every verb so a first session does not depend on gesture discovery.

### 6.3 Contact and the ruck

A completed tackle (or a held-up carry) forms a **ruck**.

**Dynamic Ruck Mini-Battle**

- A timing meter sweeps.
- Rapid taps / meter hits contest the ball.
- **Sweet spot** → **Clean Strike**: possession plus a speed/momentum bonus on the next phase.
- Solid hit → normal win, recycle.
- Miss or successful jackal → turnover.
- **Over-tapping** → penalty against the offending side.

### 6.4 Scrum

Awarded for a knock-on or similar stoppage. Rhythm swipe/tap indicator: hit the push windows to shove the opposing pack. The computer opponent contests with its own timing.

### 6.5 Lineout

Awarded when the ball goes into touch. The hooker throws; tap when the ball enters the **optimal height window**. Jumpers from both packs contest. A clean take returns the ball to open play.

### 6.6 Scoring

| Score | Points | How |
| --- | --- | --- |
| Try | 5 | Ground the ball in the opponent in-goal |
| Conversion | 2 | After a try: kick aim + timing bar |
| Penalty kick | 3 | Kick at goal after a penalty |
| Drop goal | 3 | Open-play drop kick through the posts |

### 6.7 Restarts and clock

- Kickoff starts each half and follows scores.
- Half-time whistle at the end of half 1; sides change attack direction.
- Full-time whistle at the end of half 2; result screen shows the score.

---

## 7. Computer opponent

The opposing club is a full computer-controlled team. It:

- Calls plays and attacks with passes, sprints, and kicks
- Defends, switches pressure, and dive-tackles
- Contests rucks, scrums, and lineouts
- Adapts across phases (territory when deep, width when space opens, drive near the line)

Difficulty is readable and beatable in a first match, with enough contest that rucks and tackles matter.

---

## 8. HUD and presentation

Sporty, high-contrast HUD:

- Both fictional club names and scores
- Match clock, half indicator
- Possession and phase counter
- Stamina meter
- Active player name, gender, and position badge
- Play-call overlay and set-piece overlays (ruck, scrum, lineout, kick)

Pitch: green field, white markings (try lines, 22 m, halfway), simple posts, ball shadow. Camera follows the ball with a slight angled top-down read.

Landscape layout for phones and tablets. Desktop window is a playtest stand-in.

---

## 9. Audio and haptics

**AudioManager** (autoload):

- Whistle, tackle thud, pass whoosh, crowd swell, try horn, kick thump
- Procedural / synthesized WAV hooks so v1 has sound without licensed audio
- Mute toggle

**HapticsManager** (autoload):

- Wraps `Input.vibrate_handheld(...)` for tackles, tries, ruck sweet spots, and penalties
- No-ops safely on desktop and in headless runs

---

## 10. Controls summary

Mobile: swipes, taps, holds, on-screen buttons.  
Desktop: WASD / arrows, Shift, Space, Tab, E, mouse click and drag.

Pause returns to a simple overlay (resume / quit to menu). Mute is available in menu and match.

---

## 11. Technical outline

- Godot 4, GDScript, Compatibility renderer for mobile reach
- Autoloads: `AudioManager`, `HapticsManager`, `GameState`
- Modular scripts: match engine, player entity, computer opponent, ruck, set pieces, roster, club builder, HUD
- Original transparent PNG/SVG-style assets in `assets/`
- Local save: `user://rugby_rage_save.json`
- Application id: `com.rugbyrage.lol.rugbyrage` (swap with `branding/app_id.txt` and `tools/apply_app_id.py`)
- Website: `https://rugbyrage.lol/`
- Privacy policy: `https://rugbyrage.lol/privacy-policy`
- Headless verification: `godot --headless --path . --script tests/run_tests.gd`

---

## 12. v1 scope fence

**In v1:** one exhibition match vs a computer opponent, Club Builder, three squad modes, set pieces, scoring, HUD, audio/haptics hooks, original roster.

**Out of v1:** online multiplayer, accounts, ads, IAP, licensed kits, real competitions, career meta beyond local club identity, narrative campaign.

**Guardrail:** internal/draft only. Do not publish, submit, or deploy without explicit owner OK.

---

## 13. Success for v1

A new player can build a club, pick Women's / Men's / Mixed, finish a 3–5 minute match against the computer opponent, score or concede tries, hear the whistle, and feel a tackle pulse on a phone — with the headless test script exiting clean.
