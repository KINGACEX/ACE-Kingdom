# ACE RUSHVERSE — Game Prototype

## Current slice

The current build contains a procedural 3D obstacle-course blockout, playable character movement, touch-control UI, and an initial LAN networking test path. It is not yet the complete multiplayer MVP.

## Requirements

- Godot **4.7.2 stable**.
- Open `project.godot` from this folder.
- Run the main scene.

## Controls

- **WASD / Arrow keys:** move.
- **Space:** jump.
- **Shift:** sprint.
- **Touch UI:** directional controls and JUMP button.
- **PLAY SOLO:** enter local practice.
- **HOST LAN:** host a local network session on UDP port 24560.
- **JOIN LAN:** enter the host device's LAN IP address and connect.
- **START RUN:** begin the local checkpoint timer.
- **RESET:** return to the start.

## LAN test notes

1. Put both test devices on the same trusted local network.
2. Run the game on the host device and select **HOST LAN**.
3. On the second device, enter the host device's LAN IP address and select **JOIN LAN**.
4. The current prototype uses ENet over UDP port 24560.
5. The host simulates player movement; clients submit input and receive position/velocity snapshots.

Use only a network you own or have permission to test. This is a local development feature, not a public matchmaking service.

## Current limitations

- Multiplayer code has passed project import and scene-boot checks, but two-device LAN behavior has not yet been independently verified.
- Checkpoint timer/scoring remains local prototype logic and is not yet server-authoritative.
- No dedicated server deployment or public matchmaking.
- Temporary primitive geometry and capsule character.
- One obstacle course; vehicle racing and team sports are not implemented yet.
- No profile persistence, progression backend, or public social features.
- Touch layout is an initial implementation and still requires real-device testing.

Do not treat these limitations as MVP completion. Follow the repository roadmap and update this file as verified features are added.
