# Delivery Roadmap

The approved target is the complete proposed MVP. Delivery is staged so every phase produces a testable result.

## Phase 0 — Foundation
- [x] Confirm project scope and constraints.
- [x] Inspect repository and preserve the original `main` branch.
- [x] Create isolated development branch.
- [x] Record game design, architecture, engine decision, and roadmap.
- [x] Add Godot project and automated headless validation.

**Evidence:** Godot 4.7.2 import/script parse, a 120-frame headless scene boot, and local ENet RPC round-trip pass in GitHub Actions.

## Phase 1 — Playable movement slice
- [x] Godot project boots cleanly in headless CI.
- [x] Procedural 3D blockouts for Rush Central, Rush Arena, Velocity Coast, and Champions Park.
- [x] Character movement, jump, sprint, and team-relative facing.
- [x] Initial Android touch-control UI implementation and landscape orientation.
- [x] HUD, timed checkpoint course, and local profile persistence.
- [ ] Real Android device input, layout, and performance validation.

**Exit gate:** controls and core activity loops are usable on a real Android device. Code and headless boot are in place; device validation remains outstanding.

## Phase 2 — Multiplayer foundation
- [x] LAN host/join flow using ENet.
- [x] Player spawning through MultiplayerSpawner.
- [x] Server-side player movement simulation and input sender validation.
- [x] Client-side prediction and authoritative state correction for players.
- [x] Multiplayer hover-pod spawning, input validation, and state replication.
- [x] Goal Rush server-side kick proximity validation, ball simulation, score replication, and match end conditions (implementation only).
- [x] Automated local ENet client/server connection and reliable RPC round-trip.
- [x] Two-process LAN integration smoke for Arena, hover-pod race, and Goal Rush state replication.
- [ ] Repeatable two-physical-device LAN movement and gameplay test.
- [ ] 2/4/8/12-client load tests.
- [ ] Disconnect/rejoin and session recovery validation.

**Exit gate:** session behavior and limits are measured, not assumed. The networking path is implemented but not yet validated across separate devices.

## Phase 3 — Three complete MVP activities
- [x] Rush Arena checkpoint-course prototype and server-authoritative LAN scoring implementation.
- [x] Rush Racing fictional hover-pod circuit with LAN gate-scoring logic.
- [x] Rush Sports Blue-versus-Red Goal Rush prototype with server-authoritative ball/scoring logic.
- [x] Server-authoritative Rush Arena match scoring implementation.
- [ ] Multi-device hover-pod race and Goal Rush validation, reconnect handling, and gameplay tuning.
- [ ] Unified match start/end/results, rematch, and return-to-hub flow.

**Exit gate:** all three activities are playable end-to-end, tested with real clients, and produce server-validated results.

## Phase 4 — Hub, profile, and progression
- [x] Rush Central plaza blockout and return-to-hub flow.
- [x] Interactive activity gates for Rush Arena, Rush Racing, and Goal Rush.
- [ ] Production matchmaking/session UI.
- [x] Local player profile foundation.
- [x] Local XP and achievement persistence for solo activities.
- [x] Free local outfit selection and XP-based unlocks.
- [ ] Server-validated cross-device progression.
- [ ] Cosmetic inventory synchronization.

**Exit gate:** a player can move between hub and activities and see securely persisted progress.

## Phase 5 — Mobile quality and safety
- [x] Android debug APK export checks in GitHub Actions.
- [ ] Touch UI and multiple aspect-ratio checks.
- [ ] Lower-end Android performance profile.
- [ ] Accessibility and readability pass.
- [ ] Privacy, report, block, and moderation design.
- [ ] Original sound and further visual polish.
- [x] Rush Central plaza dressing pass with low-cost gardens, lamps, portal pads, and approach markings.
- [x] Subtle player idle-breathing animation and hover-pod suspension/steering animation.

**Exit gate:** device-tested MVP candidate with known limitations documented.

## Phase 6 — Long-term expansion
- Rush Adventures.
- Rush Creator and moderated map sharing.
- Rush Social and crews.
- Additional Rush Racing, Rush Arena, and Rush Sports modes.
- More districts and seasonal community events.

## Release controls

- No paid spending or paid credits without separate approval.
- No public deployment, public game server, store submission, or external publishing without separate approval.
- No destructive repository operations.
- Keep `main` untouched until the user reviews and approves a merge.
- Report status using CONFIRMED / PROPOSED / UNKNOWN / BLOCKED / COMPLETED.
