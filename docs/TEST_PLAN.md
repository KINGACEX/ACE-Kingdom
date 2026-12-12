# ACE RUSHVERSE — Test Plan

## Automated checks

The GitHub Actions workflow downloads the pinned Godot 4.7.2 stable binary and runs:

1. Project import and GDScript parse check.
2. Main-scene boot for 120 frames.
3. Main scene boot for 120 frames.
4. Solo gameplay smoke test covering Rush Central initialization, solo player spawn, five ordered race-gate progression, Goal Rush initialization, score increment, and return-to-hub state.
5. Two-process Arena, hover-pod race, and Goal Rush integration test: client/server startup, replicated activity starts/results, server-side progress/scoring, and score/progress updates.
6. Two-process local ENet connection test.
7. Reliable RPC ping/pong round trip between the test client and server.

The solo gameplay smoke test exercises activity state and scoring methods directly; it does not simulate human touch input or real collision timing. The two-process multiplayer test runs separate host and client processes and verifies state replication, but it still triggers checkpoint/goal callbacks programmatically rather than validating continuous movement, collision timing, or network performance. A passing CI run confirms these automated checks only. It does not prove the full game works on Android or across separate physical devices.

## Hub checks

- Start Solo and confirm the player appears in Rush Central.
- Confirm the plaza and three colored activity gates appear.
- Walk through the Arena gate and confirm the checkpoint course starts.
- Return to Rush Central and walk through the Racing gate.
- Return to Rush Central and walk through the Sports gate.
- Confirm the menu buttons provide the same activity-launch paths.
- Use HUB to return from an activity.
- In a LAN session, confirm HUB returns all connected players to the plaza without closing the session.

## Solo activity checks

### Rush Arena
- Start Solo, then select Arena Run.
- Confirm movement in all four directions.
- Confirm jump and sprint.
- Pass all five checkpoints in order.
- Confirm out-of-order checkpoints do not advance progress.
- Complete the course and verify the local XP/achievement update.
- Confirm the 100 XP threshold unlocks Mint Wave.
- Reset and repeat.

### Rush Racing — fictional hover-pod circuit
- Select Rush Race.
- Confirm the pod floats above the track and responds to directional input.
- Pass the five energy gates in order.
- Confirm out-of-order gates do not advance progress.
- Return through the start beacon to finish the circuit.
- Confirm the timer and local progression update.
- Confirm the 250 XP threshold unlocks Violet Flash.
- Reset and repeat.

### Rush Sports — Goal Rush
- Start Goal Rush in Solo mode or through a LAN host.
- Confirm Blue and Red players spawn on opposite sides.
- Confirm the ball starts at midfield.
- Move close enough to the ball and use KICK.
- Confirm the server rejects kick requests made from too far away.
- Confirm a goal is counted only when the ball enters the correct scoring area.
- Confirm both clients see the same score.
- Score five goals or let the two-minute session expire.
- Confirm reset and return-to-hub behavior.

### Player profile and cosmetics
- Change the local display name and restart the game.
- Confirm the name persists.
- Earn XP and confirm it persists after restart.
- Use NEXT OUTFIT to cycle through unlocked outfits.
- Confirm the equipped outfit remains selected after restart.
- Confirm online team colors override personal outfit colors during Goal Rush.

## LAN multiplayer checks

Use two devices on the same trusted local network. The current development session uses UDP port **24560**.

1. Start the game on Device A and select **HOST LAN**.
2. Start the game on Device B, enter Device A's LAN IP, and select **JOIN LAN**.
3. Confirm both players appear in Rush Central and have different team colors.
4. On both devices, test movement and confirm remote player positions update.
5. Start **RUSH RACE** from either device.
6. Confirm both players receive hover pods and see each other's movement.
7. Pass energy gates in order and confirm the host tracks each peer's progress.
8. Confirm the winner and final time are the same on both devices.
9. Return to Rush Central and start **GOAL RUSH**.
10. Confirm the host starts the match for both clients.
11. Confirm Blue and Red team placement and facing direction.
12. Test kick requests from both clients; the host must reject a kick if the player is too far from the ball.
13. Score at both ends and confirm the same score appears on both devices.
14. Test a player joining after a match has started.
15. Use HUB and confirm both players return to Rush Central while the LAN session remains open.
16. Disconnect one client and confirm the remaining session continues.

Do not expose the host to the public internet. This is a LAN development test, not public matchmaking.

## Android device validation

- [x] Debug APK export completes in GitHub Actions (run 48788149070).
- [ ] Install the exported debug package on the target Android device and confirm first launch.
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
| Solo Rush Central, Arena checkpoints, race progression, Goal Rush scoring, and hub-return logic | PASS | GitHub Actions gameplay smoke test |
| Two-process Arena, hover-pod race, and Goal Rush state replication | PASS | GitHub Actions multiplayer integration test |
| Local ENet connection and RPC ping/pong | PASS | GitHub Actions |
| Solo movement and activity completion | NOT TESTED | Requires interactive play |
| Rush Central hub transitions | NOT TESTED | Requires interactive play |
| Two-physical-device continuous movement and LAN stability | NOT TESTED | Requires two devices on a trusted LAN |
| Multiplayer hover-pod race scoring | NOT TESTED | Requires two devices |
| Goal Rush multiplayer scoring | NOT TESTED | Requires two devices |
| Profile and cosmetic persistence | NOT TESTED | Requires interactive play |
| 8–12 player load test | NOT TESTED | Requires controlled test clients |
| Android debug APK export | PASS | GitHub Actions Android debug build run 48788149070 |
| Android installation and first-launch smoke test | NOT TESTED | Requires target Android device |
| Real-device performance | NOT TESTED | Requires target Android device |

Never change a NOT TESTED result to PASS without recorded evidence.
