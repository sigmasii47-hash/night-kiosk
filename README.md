# Ночной Ларёк 24/7 (Night Kiosk 24/7)

## Game concept

**Ночной Ларёк 24/7** is a first-person 3D document-inspection simulation in the spirit of *Papers, Please*, built in Godot 4 with procedural 3D geometry, textures, and audio. Sitting behind a night kiosk counter, the player inspects customers' passports, banknotes, and physical appearance against escalating shift rules to earn money across three nights without getting fired.

## Current progress

- [x] Procedural 3D kiosk interior and rainy night exterior (`scripts/environment_builder.gd`)
- [x] First-person camera with mouse parallax and layer-2 3D raycast interaction (`scripts/game_manager.gd`)
- [x] 3D passport, banknote, rules board, and blacklist inspection using `SubViewport` textures (`scripts/document_3d.gd`)
- [x] 15 procedural 3D visitors across 3 nights with visual accessories and approach/departure animations (`scripts/visitor_builder.gd`, `scripts/visitor_data.gd`)
- [x] Rule evaluation engine (`VisitorData.evaluate`), bribe/inspector risk system, HUD, violation receipts, shift summaries, and Game Over/Victory screens (`scripts/ui_overlay.gd`, `scripts/game_manager.gd`)
- [x] Procedural sound effects via `AudioStreamGenerator` (bell, paper rustle, cash register, buzzer, lamp hum) (`scripts/sfx_manager.gd`)
- [x] Automated headless verification mode (`--autotest`)
- [ ] Physical 3D product handoff animations (items like cans, coffee cups, and noodles are currently shown in the dialogue prompt rather than placed on the tray)
- [ ] Save/load system for persisting progress between nights
- [ ] Settings menu (audio volume, mouse parallax sensitivity, and graphics toggles)
- [ ] Endless night shift mode with procedurally randomized customers after Night 3

## Prototype screenshots

![Kiosk counter and customer at the window](screenshots/screenshot_1.png)
*First-person view from behind the night kiosk counter showing a customer at the window, their order dialogue, tray documents, and the Approve/Deny buttons.*

![Inspecting a passport up close](screenshots/screenshot_2.png)
*Document inspection mode where clicking a passport smoothly brings its `SubViewport`-rendered Cyrillic details in front of the camera for verification.*

## How one feature works

**Feature:** Customer Decision & Rule Evaluation  
**Files:** `scripts/game_manager.gd` (`_handle_body_click`, `process_decision`) and `scripts/visitor_data.gd` (`VisitorData.evaluate`)

- **Trigger:** When a customer is at the window (`State.SERVING`), left-clicking the green `ПРОДАТЬ` (`action = "sell"`) or red `ОТКАЗАТЬ` (`action = "deny"`) `StaticBody3D` button on the counter triggers a raycast hit in `_unhandled_input`, which calls `_handle_body_click(body)` and invokes `process_decision(true)` or `process_decision(false)`.
- **How it works:** `process_decision(approved)` passes `current_visitor_info` and `current_night` into `VisitorData.evaluate(v, night)`. `evaluate()` checks six prioritized rules without hardcoded outcomes: age under 18 for energy drinks/cigarettes, expired passport, fake currency or invalid series (`Night >= 2`), hooded customer at or after `02:00` (`Night >= 2`), mismatch between 3D facial accessories and passport marks (`Night >= 3`), and blacklisted surnames (`Night >= 3`). It returns `{ok: bool, reason: String}`. Matching the verdict awards `+150₽`; a mismatch deducts `100₽` (`200₽` for the secret inspector) and adds `1` strike (`2` for the inspector). Reaching `3` strikes triggers `_trigger_game_over()`; otherwise `_finish_current_visitor()` runs to animate the customer leaving.
- **What the player sees:** On a correct decision, the screen and cash register indicator flash green and a cash register chime plays. On a mistake, the screen and register flash red, a buzzer sounds, HUD strikes increase, and a 4-second violation receipt displays the exact `reason` string from `evaluate()` before the visitor walks away.
- **Predicted effect of one change:** Changing `if strikes >= 3:` to `if strikes >= 5:` in `process_decision()` (`scripts/game_manager.gd`) would allow the player to make up to four mistakes instead of two before firing (`_trigger_game_over()`), making the three-night shift significantly more forgiving while still penalizing each mistake with fines and losing the `50₽` no-strike night bonus.

## Semester 2 roadmap

| Feature | Description | Priority |
| --- | --- | --- |
| Physical 3D item handoff | Spawn procedural 3D props (coffee cup, energy drink can, cigarette pack, noodle cup) when approving an order so the counter feels tactile. | High |
| Endless procedural shift mode | Add an endless mode unlocked after Night 3 that generates random combinations of names, dates, accessories, and banknotes for replayability. | High |
| Settings & audio controls | Add an in-game pause/settings menu with master/SFX volume sliders, parallax toggle, and fullscreen option. | Medium |
| Save/load progress | Persist unlocked nights, best earnings, and shift ratings to `user://save.json` between sessions. | Medium |
| Ambient street life & weather | Add occasional passing car headlights outside the kiosk and toggleable thunder/rain intensity for stronger atmosphere. | Low |
