# ACE RUSHVERSE — Game Prototype

## Current slices

The current build contains a Rush Central hub blockout and three activity prototypes:

- **Rush Central:** central plaza, three interactive activity gates, and return-to-hub flow.
- **Rush Arena:** timed five-checkpoint obstacle course.
- **Rush Racing:** solo arcade vehicle circuit.
- **Rush Sports / Goal Rush:** Blue-versus-Red team ball match, designed for LAN sessions.
- **Player profile:** local display name, XP, achievements, and free cosmetic outfits.

These are early gameplay slices, not the complete multiplayer MVP. Walking through a hub gate starts its activity; the menu buttons provide an alternate way to launch activities.

## Requirements

- Godot **4.7.2 stable**.
- Open `project.godot` from this folder.
- Run the main scene.

## Controls

- **WASD / Arrow keys:** move or steer.
- **Space:** jump in Rush Arena; brake in Rush Racing.
- **Shift:** sprint on foot.
- **Touch UI:** directional controls plus a context action button (JUMP / BRAKE / KICK).
- **PLAY SOLO:** enter Rush Central practice.
- **HOST LAN:** host a local network session on UDP port 24560.
- **JOIN LAN:** enter the host device's LAN IP address and connect.
- **ARENA RUN:** start the solo checkpoint course.
- **RUSH RACE:** start the solo vehicle circuit.
- **GOAL RUSH:** start the Blue-versus-Red team match.
- **NEXT OUTFIT:** cycle through outfits unlocked by earning XP in solo activities.
- **HUB:** return to Rush Central without leaving an active LAN session.
- **RESET:** reset the active practice or match (host controls online match reset).

## LAN test notes

1. Put both test devices on the same trusted local network.
2. Run the game on the host device and select **HOST LAN**.
3. On the second device, enter the host device's LAN IP address and select **JOIN LAN**.
4. The current prototype uses ENet over UDP port 24560.
5. The host simulates player movement and the Goal Rush ball; clients predict their own movement, submit input, and receive authoritative corrections and score updates.
6. Blue and Red teams are assigned by player ID parity.

Use only a network you own or have permission to test. This is a local development feature, not a public matchmaking service.

## Current limitations

- Multiplayer code passes Godot headless import and scene-boot checks, plus a separate local ENet RPC round-trip test. Two-device LAN behavior has not yet been independently verified.
- Rush Racing is solo-only; vehicle replication and multiplayer race scoring remain outstanding.
- Rush Arena checkpoint scoring is solo-only and not server-authoritative.
- Goal Rush has server-authoritative ball movement and scoring in code; multi-device match validation remains outstanding.
- XP and cosmetic unlocks are stored locally; cross-device profile synchronization is not implemented.
- The 8–12 player target is not yet load-tested.
- Character visuals are a procedural stylized runner; world props and vehicle geometry are still blockout-quality, with no final animation set or production environment art.
- No cross-device profile service, public matchmaking, dedicated server deployment, or moderation backend.
- Touch layout is an initial implementation and still requires real-device testing.

See [the full test plan](../docs/TEST_PLAN.md) for automated checks, solo activity checks, LAN test procedures, and Android validation requirements.

Do not treat these limitations as MVP completion. Follow the repository roadmap and update this file as verified features are added.
