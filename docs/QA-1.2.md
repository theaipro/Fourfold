# Fourfold 1.2.0 · Friend rooms

Godot 4.8 stable · Windows x86-64 · Android version 1.2.0, version code 4 · protocol FF4

## Play together

Open **Play with Friends**. The host chooses a format, taps **Create Room** and copies the code. The other player enters those six characters, joins, then chooses **Ready Up**. The host starts the fight. Both players must vote for a rematch.

Both clients default to the same hosted HTTPS/WSS service. For local hosting, tap **Nearby Only**. Direct addresses remain in **Advanced**. The service uses eight in-memory rooms and grants only short-lived connection tickets. Sleeping, quota exhaustion or a service restart can affect availability. A restart clears rooms.

## What changed in a fight

- Vary the first strike. A clean held Light string deals 230 damage. Reopening the same way in the repeat window gave 162 and then only 14 in the scripted test. A third repeated rush stops launching. Holding front guard can counter a predictable third attack. Fresh low strikes and throws still beat a static guard.
- Use the free Break against repeated pressure, after five clean solo contacts or when a second attacker joins a team combo. A team chain ends after four contacts. An ordinary escape still costs 45 chi.
- Catch a fireball with a timed Water hook, turn it back with an Air vortex, or brace with Earth to stop a rush. A linked Earth → Air → Fire route restores 18 guard on each switch while spending 75 chi. Repeated isolated casts earn no bonus.
- Tap jump to land after 29 ticks, hold for 47, or press down during the tested ascent to land after 27. Crossing six units took 43 ticks. A missed heavy could dash again on tick 26. These timings use the shared 60 Hz simulation.

## Evidence

The Windows release hosted nearby on loopback and the Android 9 x86-64 emulator found the room using Android’s host adapter. The two captures show the same code. This checks local discovery and admission on one computer.

[Nearby host](Friend-Nearby.png) · [Nearby guest](Friend-Nearby-Guest.png)

Two actual Godot clients connected through the public Railway HTTPS/WSS endpoint. All 14 live checks passed (host 8/8, guest 6/6): code admission, ready/start, the same remote hit (962 HP on both), shared score, both-vote rematch, disconnect and restored seat/score. Both QA processes ran on the same Windows computer, so this verifies the public transport and shared game state, not an independent-network or physical-phone test. The Windows release client also created a room using the built-in public endpoint. No independent-network or physical handset match has been verified.

## Regression tests

| Suite | Passed | What it exercised |
|---|---:|---|
| Friends, rooms, hub | 20 + 24 + 44 | Code routing, typos, full and expired lobbies, reservation deduplication, old clients, isolated team rooms, rematches |
| Sync and latency | 11 + 19 | Prediction, recovering dropped inputs and seat restoration |
| Python gateway | 12 | Format checks, rate and byte limits, private tickets, relay behavior |
| Godot through local WebSocket gateway | 16 | Shared damage, repeat indicators, result, rematch, round-two reconnect |
| Combat, balance and sparring | 22 + 37 + 54 | CPU fights, defense, repeats, aerial and team pressure, scripted opponents |
| Movement, pursuit and training | 3 + 14 + 5 | Arc control, cancellation, reproducible chase hits, frame stepping |
| Touch | 64 | Simulated touch inputs and training controls |
| Motion | 191,330 | Pose geometry and timing invariants |

The local gateway test also drops the first successful room reply behind an HTTP 503 and rejects three reconnect handshakes with 409. It asserts a single reservation, a rotated seat token and the original score. Those three handshake errors are expected in this fault test. The network impairment test delayed ENet packets by about 53 ms in each direction and dropped 6 of 202 and 5 of 165 packets. These are simulated conditions.

The APK passed Android v2 and v3 signature verification and installed over the prior test build. No physical handset, cellular handoff, hardware haptics or human competitive balance study was verified. The scripted fights document counterplay in specific positions and do not establish that every matchup is balanced.
