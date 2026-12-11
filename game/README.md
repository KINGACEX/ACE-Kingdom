# ACE RUSHVERSE — Game Prototype

## Current slices

The current build contains a Rush Central hub blockout and three activity prototypes:

- **Rush Central:** central plaza, three interactive activity gates, and return-to-hub flow.
- **Rush Arena:** timed five-checkpoint in-game obstacle course with server-authoritative LAN checkpoint scoring implemented in code.
- **Rush Racing:** fictional hover-pod circuit with LAN movement and gate-scoring logic.
- **Rush Sports / Goal Rush:** Blue-versus-Red team ball match, designed for LAN sessions.
- **Player profile:** local display name, XP, achievements, and free cosmetic outfits.

These are early gameplay slices, not the complete multiplayer MVP. Walking through a hub gate starts its activity; the menu buttons provide an alternate way to launch activities. The hover-pod course uses intentionally fictional arcade movement, not real-world vehicle handling.

## Requirements

- Godot **4.7.2 stable**.
- Open `project.godot` from this folder.
- Run the main scene.

## Controls

- **WASD / Arrow keys:** move or steer the hover pod.
- **Space:** jump in Rush Arena; activate hover-pod braking in Rush Racing.
- **Shift:** sprint in Rush Arena.
- **Touch UI:** directional controls plus a context action button (JUMP / BRAKE / KICK).
- **PLAY SOLO:** enter Rush Central practice.
- **HOST LAN:** host a local network session on UDP port 24560.
- **JOIN LAN:** enter the host device's LAN IP address and connect.
- **ARENA RUN:** start the solo checkpoint course.
- **RUSH RACE:** start the hover-pod circuit.
- **GOAL RUSH:** start the Blue-versus-Red team match.
- **NEXT OUTFIT:** cycle through outfits unlocked by earning XP in solo activities.
- **HUB:** return to Rush Central without leaving an active LAN session.
- **RESET:** reset the active practice or match (host controls online match reset).

## LAN test notes

1. Put both test devices on the same trusted local network.
2. Run the game on Device A and select **HOST LAN**.
3. On Device B, enter Device A's LAN IP address and select **JOIN LAN**.
4. The current prototype uses ENet over UDP port 24560.
5. The host simulates player and hover-pod movement; clients predict their own movement, submit input, and receive authoritative corrections and score updates.
6. Goal Rush teams are assigned by player ID parity.
7. Rush Racing uses the same LAN session model, with server-side gate progression.

Use only a network you own or have permission to test. This is a local development feature, not a public matchmaking service.

## Current limitations

- Multiplayer code passes Godot headless import/scene-boot checks, a two-process Arena/race/Goal Rush state-replication smoke test, and a separate ENet RPC round-trip test. Continuous movement and two-physical-device LAN behavior still require manual validation.
- Rush Arena checkpoint progression and match scoring are server-authoritative in the LAN code path; multi-device testing remains outstanding.
- Rush Racing has LAN hover-pod input/state and server-side gate progression in code; multi-device match validation remains outstanding.
- Goal Rush has server-authoritative ball movement and scoring in code; multi-device match validation remains outstanding.
- XP and cosmetic unlocks are stored locally; cross-device profile synchronization is not implemented.
- The 8–12 player target is not yet load-tested.
- Character visuals are a procedural stylized runner; the hover pod and world props are still blockout-quality, with no final animation set or production environment art.
- No cross-device profile service, public matchmaking, dedicated server deployment, or moderation backend.
- Touch layout is an initial implementation and still requires real-device testing.

See [the full test plan](../docs/TEST_PLAN.md) for automated checks, solo activity checks, LAN test procedures, and Android validation requirements.

Do not treat these limitations as MVP completion. Follow the repository roadmap and update this file as verified features are added.
