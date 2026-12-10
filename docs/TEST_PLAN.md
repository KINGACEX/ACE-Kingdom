# ACE RUSHVERSE — Test Plan

## Automated checks

The GitHub Actions workflow downloads the pinned Godot 4.7.2 stable binary and runs:

1. Project import and GDScript parse check.
2. Main-scene boot for 120 frames.
3. Two-process local ENet connection test.
4. Reliable RPC ping/pong round trip between the test client and server.

A passing CI run confirms these automated checks only. It does not prove the full game works on Android or across separate devices.

## Solo activity checks

### Rush Arena
- Start Solo, then select Arena Run.
- Confirm movement in all four directions.
- Confirm jump and sprint.
- Pass all five checkpoints in order.
- Confirm out-of-order checkpoints do not advance progress.
- Complete the course and verify the local XP/achievement update.
- Reset and repeat.

### Rush Racing
- Select Rush Race.
- Confirm forward/reverse acceleration, steering, and braking.
- Pass the four route gates in order.
- Return to the start gate to finish the circuit.
- Confirm the timer and local progression update.
- Reset and repeat.

### Rush Sports — Goal Rush
- Start Goal Rush in Solo mode.
- Confirm the player appears on the Blue side and the ball starts at midfield.
- Move close enough to the ball and use KICK.
- Confirm a goal is counted only when the ball enters the scoring area.
- Score five goals or let the two-minute session expire.
- Confirm reset behavior.

## LAN multiplayer checks

Use two devices on the same trusted local network. The current development session uses UDP port **24560**.

1. Start the game on Device A and select **HOST LAN**.
2. Start the game on Device B, enter Device A's LAN IP, and select **JOIN LAN**.
3. Confirm both players appear and have different team colors.
4. On both devices, test movement and confirm remote player positions update.
5. Start **GOAL RUSH** from either device.
6. Confirm the host starts the match for both clients.
7. Confirm Blue and Red team placement.
8. Test kick requests from both clients; the host must reject a kick if the player is too far from the ball.
9. Score at both ends and confirm the same score appears on both devices.
10. Test a player joining after a match has started.
11. Disconnect one client and confirm the remaining session continues.
12. Repeat with more clients only after the two-device test passes.

Do not expose the host to the public internet. This is a LAN development test, not public matchmaking.

## Android device validation

- Install only a locally built test package after export configuration is complete.
- Confirm landscape orientation and UI safe areas.
- Check touch controls on multiple screen sizes.
- Check that movement and action buttons do not overlap menus.
- Test repeated activity transitions and app pause/resume.
- Record average FPS, frame-time spikes, memory use, and thermal behavior.
- Verify the game remains responsive on a lower-end Android device before increasing visual complexity.

## Results log

| Test | Status | Evidence |
|---|---|---|
| Godot 4.7.2 project import and script parse | PASS | GitHub Actions |
| Main scene 120-frame headless boot | PASS | GitHub Actions |
| Local ENet connection and RPC ping/pong | PASS | GitHub Actions |
| Solo movement and activity completion | NOT TESTED | Requires interactive play |
| Two-device LAN player replication | NOT TESTED | Requires two devices |
| Goal Rush multiplayer scoring | NOT TESTED | Requires two devices |
| 8–12 player load test | NOT TESTED | Requires controlled test clients |
| Android export and installation | NOT TESTED | Export setup pending |
| Real-device performance | NOT TESTED | Requires target Android device |

Never change a NOT TESTED result to PASS without recorded evidence.
