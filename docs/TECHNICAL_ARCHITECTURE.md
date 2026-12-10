# Technical Architecture

## High-level shape

ACE RUSHVERSE is designed as a client game plus an authoritative session host. The initial prototype uses a listen-server workflow for development; competitive/public sessions should move to dedicated authoritative servers before public release.

```text
Android / PC Client
  ├── Presentation: UI, camera, audio, input
  ├── Gameplay: player and fictional hover-pod movement
  ├── Network client: LAN session join, input/state messages
  └── Local cache: settings and non-sensitive preferences
              |
              v
Authoritative Match Session
  ├── Player/session state
  ├── Server-side player and hover-pod movement simulation
  ├── Goal Rush ball simulation and kick-distance validation
  ├── Race gate order, scoring, and match-end state
  └── Future: authoritative arena rules and anti-cheat validation
              |
              v
Persistence boundary (later)
  ├── Player profile and progression
  ├── Cosmetic inventory
  └── Match history and moderation records
```

## Initial networking implementation

- Godot high-level multiplayer API with ENet.
- LAN host/client workflow on UDP port 24560.
- Maximum of 11 remote clients configured, allowing a host plus up to 11 remote players (12 total session target).
- MultiplayerSpawner creates player and hover-pod instances across peers.
- The server simulates player movement.
- Clients submit movement/jump/sprint input; the server checks the RPC sender against the player's peer ID.
- The local client predicts its own movement and applies corrections from authoritative server snapshots; remote players interpolate toward snapshots.
- The server sends player position/velocity snapshots at approximately 20 updates per second.
- Hover-pod clients predict their own movement, submit input, and receive server position/rotation/speed corrections.
- The server validates hover-pod input sender IDs and tracks ordered energy-gate progress per peer.
- Goal Rush assigns teams by peer ID parity, validates kick requests against server-side player positions, simulates the ball on the server, and replicates score and ball state.
- Rush Arena checkpoint scoring remains local-only.
- The current implementation has passed Godot headless import and main-scene boot checks. Separate-device LAN verification is still outstanding.

## Session target

- MVP design target: 8–12 players per instance.
- Initial tests should begin with 2 clients, then 4, then 8, then 12.
- Measure latency, packet loss, server frame time, and disconnect recovery.
- Do not advertise 12-player stability until it is reproduced in tests.

## Game modules

- **Core:** bootstrap, scene transitions, settings, input abstraction.
- **Player:** movement, camera, animation hooks, cosmetics.
- **World:** hub, activity portals, district loading.
- **Activities:** hover-pod circuit, arena obstacle course, team sports.
- **Multiplayer:** sessions, player registry, authority, replication.
- **Progression:** XP, achievements, profile.
- **UI:** main menu, party/lobby, HUD, results, profile.
- **Safety:** privacy defaults, report/block workflow, moderation interfaces.

## Data principles

- Never store passwords or authentication secrets in the game repository.
- Keep profile persistence behind an interface; prototype local data is not a production account system.
- Validate all score, XP, achievement, and match-result writes on the authoritative side.
- Avoid collecting unnecessary personal information.
- Keep player-generated content private/unpublished until moderation and reporting controls exist.

## Infrastructure strategy

Free/open-source-first:
1. Local development and LAN sessions.
2. Self-hosted dedicated-server proof of concept.
3. Evaluate open-source server orchestration and persistence only after the core loop is proven.
4. Document the actual hosting requirements before considering a public service.

A free engine does not mean online hosting is automatically free. Any external hosting, domain, database, or paid service requires a separate cost review and approval.

## Performance budgets (initial hypotheses)

These are targets to measure, not achieved results:
- 30 FPS floor on the lower-end Android test device; 60 FPS target on stronger devices.
- Keep activity instances small and geometry readable.
- Use scalable quality settings, LODs, baked/static lighting where appropriate, and restrained transparent effects.
- Avoid loading every district at once.
- Profile on device; editor performance is not a substitute for Android profiling.

## Testing

- Headless project import and script parse checks.
- Scene boot smoke test.
- Input and movement tests.
- Activity rule and scoring tests.
- Multiplayer tests with 2/4/8/12 clients as infrastructure permits.
- Android export validation.
- Real-device touch-control and performance checks.
