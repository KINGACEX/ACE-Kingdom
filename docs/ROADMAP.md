# Delivery Roadmap

The approved target is the complete proposed MVP. Delivery is staged so every phase produces a testable result.

## Phase 0 — Foundation
- [x] Confirm project scope and constraints.
- [x] Inspect repository and preserve the original `main` branch.
- [x] Create isolated development branch.
- [x] Record game design, architecture, engine decision, and roadmap.
- [ ] Add engine project and automated validation.

## Phase 1 — Playable movement slice
- [ ] Godot project boots cleanly.
- [ ] Stylized 3D test arena.
- [ ] Responsive character movement and camera.
- [ ] Android touch controls.
- [ ] Basic HUD and activity selection.

**Exit gate:** a player can enter, move, jump, navigate, and complete a simple timed course.

## Phase 2 — Multiplayer foundation
- [ ] Host/join session flow.
- [ ] Player spawning and identity.
- [ ] Server-authoritative movement/activity state.
- [ ] Disconnect/rejoin handling.
- [ ] Repeatable 2/4/8/12-client tests.

**Exit gate:** session behavior and limits are measured, not assumed.

## Phase 3 — Three complete MVP activities
- [ ] Rush Racing: one complete short circuit/time-trial activity.
- [ ] Rush Arena: one complete checkpoint obstacle course.
- [ ] Rush Sports: one complete team ball activity.
- [ ] Match start/end/results and rematch/return flow.

**Exit gate:** each activity can be played from start to finish and produces validated results.

## Phase 4 — Hub, profile, and progression
- [ ] Rush Central hub.
- [ ] Activity portals and matchmaking/session UI.
- [ ] Player profile foundation.
- [ ] XP and achievements.
- [ ] Cosmetic selection and persistence interface.

**Exit gate:** a player can move between hub and activities and see their progress.

## Phase 5 — Mobile quality and safety
- [ ] Android build/export checks.
- [ ] Touch UI and multiple aspect-ratio checks.
- [ ] Lower-end Android performance profile.
- [ ] Accessibility and readability pass.
- [ ] Privacy, report, block, and moderation design.
- [ ] Original sound and visual polish.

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
