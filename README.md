# ACE RUSHVERSE

**One world. Endless competition. Unlimited possibilities.**

ACE RUSHVERSE is an original, Android-first multiplayer action-sports sandbox. Players meet in a shared social hub, compete in fast activities, explore themed districts, form crews, and eventually create and share their own experiences.

This repository contains the game project, engineering documentation, and verification workflows.

## Current development status

- **Project:** approved for development
- **Target:** Android first; PC later
- **Visual direction:** high-quality stylized 3D
- **Initial engine:** Godot 4.7.2 stable (provisional production baseline; see [engine decision](docs/ENGINE_DECISION.md))
- **Initial networking:** LAN host/join using Godot high-level multiplayer and ENet; client-predicted player movement and Goal Rush ball/score authority are implemented in code but require multi-device validation
- **Initial infrastructure:** free and open-source; self-hosted development/test sessions before any paid service
- **MVP:** Rush Central, 8–12 player target, racing, in-game obstacle competition, team sports, player profile/progression, cosmetics, mobile-first UI
- **Long-term vision:** all six activity categories—Rush Racing, Rush Arena, Rush Sports, Rush Adventures, Rush Creator, and Rush Social.

## Implemented prototype slices

- **Rush Central:** central plaza blockout, three interactive activity gates, activity selection, and return-to-hub flow.
- **Rush Arena:** five ordered checkpoints, timer, jump/sprint movement, and touch-control UI.
- **Rush Racing:** a stylized arcade vehicle and five-gate circuit with a return-to-start finish condition.
- **Rush Sports / Goal Rush:** two teams, two goals, server-validated kick requests, server-simulated ball movement, replicated scores, and match-end conditions.
- **Player foundation:** local display name, XP, achievements, local profile persistence, and three free visual outfits with XP-based unlocks.
- **Multiplayer foundation:** LAN host/join, player spawning, server-side movement simulation, client-side prediction, and periodic state replication.
- **Automated checks:** Godot 4.7.2 project import/script parse, 120-frame main-scene boot, and local ENet RPC round-trip in GitHub Actions.

## Verification still required

- Two-device LAN test of player movement and Goal Rush.
- 2/4/8/12-client load tests and disconnect/rejoin behavior.
- Real Android touch usability, screen-layout, export, and performance validation.
- Vehicle racing is currently solo-only.
- Rush Arena checkpoint scoring is currently solo-only.
- Player profiles and progression are local prototype data, not a secure cross-device account service.
- No dedicated server deployment, public matchmaking, or moderation backend yet.

## Project principles

1. Make the first minute fun: fast entry, clear controls, immediate activity.
2. Mobile-first performance and touch controls are requirements, not later polish.
3. Build original characters, maps, sound, and mechanics; do not copy another game's protected assets or identity.
4. No pay-to-win progression, gambling mechanics, or paid-credit dependency.
5. Keep gameplay-critical state authoritative on the server.
6. Design social features with player privacy, reporting, moderation, and age-appropriate defaults.
7. Never label a feature complete without reproducible verification.

## Repository map

- `docs/GAME_DESIGN.md` — product vision, activities, districts, and MVP definition.
- `docs/TECHNICAL_ARCHITECTURE.md` — runtime, networking, data, and service boundaries.
- `docs/ENGINE_DECISION.md` — Unity/Godot evaluation and current decision.
- `docs/ROADMAP.md` — staged implementation and acceptance criteria.
- `docs/TEST_PLAN.md` — automated and manual test procedures.
- `game/` — Godot project and playable prototype.
- `.github/workflows/` — automated project validation.

## Running the prototype

Open `game/project.godot` in Godot 4.7.2 stable and run the configured main scene. See [game/README.md](game/README.md) for controls and LAN test instructions, and [docs/TEST_PLAN.md](docs/TEST_PLAN.md) for the verification checklist.

## Scope and release policy

Development changes are made on `ace-rushverse/development`. The `main` branch remains untouched during this work. No paid services, paid assets, billing changes, public deployment, or store release are authorised by the development approval.
