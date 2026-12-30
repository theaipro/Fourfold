# Fourfold 1.1.1 · Movement and friend fights

[Play with a friend](../README.md#playing-with-friends) · [Android controls](TOUCH.md) · [Test output](Test-Evidence.txt)

## First minute

Start Training and choose **Drills** on touch, **Y** on keyboard, or **Guided Drills** from Pause. Tap Jump to land early. Hold it and press down near the top to return to the ground quickly. Stop a dash with Guard, then link Earth into Air on contact to recover guard. The prompts advance on real landings, blocks and hits. The fourth task returns you to free practice.

Next, hold toward the rival, slide Dash into Light and watch for the switch of sides. Release to end early, press Heavy to cash out the launch, or use Fire during the air route. If the opponent starts to block, try a low, close throw or feint instead of chasing the same opening.

![Android emulator playing the release against the Windows client](Android-Exchange.png)

## What changed

The original movement test used a three-tick tap, a held jump and a downward input. All three landed on tick 52. Releasing movement in midair stopped horizontal travel immediately. A missed Heavy could evade on tick 19. Together those rules made landing predictable and a large missed attack hard to punish. I kept the timing of the successful pursuit and changed the approach and recovery around it.

One simulation tick is 1/60 second. Timings describe game logic, excluding touch hardware, display and network delay.

| Input or outcome | Before | 1.1.1 |
|---|---:|---:|
| Run speed on ticks 1 and 2, units/s | 6.8, 6.8 | 4.8, 8.5 |
| Cross six units from rest | 53 ticks | 43 ticks |
| Ground travel after release | 0 | 0.04 units |
| Air travel during six ticks after release | 0 | 0.724 units |
| Short hop, apex and landing | 2.56 units, tick 52 | 1.18 units, tick 29 |
| Full jump, apex and landing | 2.56 units, tick 52 | 2.71 units, tick 47 |
| Down near the apex, landing | tick 52 | tick 27 |
| Backdash into buffered jump | tick 13 | tick 8 |
| First dash after missing Heavy | tick 19 | tick 26 |
| Five-hit pursuit | 199 damage by tick 49 | 199 damage by tick 49 |
| Fresh close Light string | 230 damage by tick 74 | 230 damage by tick 74 |

[Same scripted hop before](Before-Hop.png) · [Same scripted hop after](After-Hop.png) · [Updated training lab](After-Lab.png)

Ground reversals clear prior drive. Air steering preserves momentum and gives extra acceleration on a reversal. Knockback stays separate from steering. A nine-tick input buffer catches early presses before landing. A dash costs 15 chi and has a 27-tick reset. One airborne dash gives the defender a choice between changing the approach and escaping a bad landing. Contact frames remain 7, 20, 29, 35 and 49 for a full pursuit, which costs 30 chi.

### A defender gets another decision

- **Range and recovery.** Jab is active on ticks 5–6 and lasts 18 ticks. Heavy is active on 15–18 and lasts 39. Jab can start a fast chain, while Heavy punishes recovery and threatens a crouching guard. The startup ring shows the striking hand or foot. Landing dust, directional impact sounds, short freezes and camera pushes distinguish a setup hit from a slam.
- **Guard timing.** The opening parry covers four ticks. Retapping within 14 ticks still allows guard and cannot reopen parry. A successful parry grants a 14-tick counter opportunity. Standing guard loses to fresh lows, ducking guard loses to Heavy or Fire, and a close throw beats a passive guard.
- **Reading an opener.** A connecting opener establishes a four-second memory. Follow-ups keep that opener. Feints and misses cannot clear it. A different opening that connects, or letting the window expire, restores full strength. Damage scales to 100%, 72%, then 40%. Guard pressure scales to 100%, 60%, then 25%. On the third attempt, holding front guard counters non-throw melee and returns repeated shots. A fully read hit loses its pull, lift and burn, with six stun ticks and eight protected action ticks afterward.
- **Break.** A normal hitstun escape costs 45 chi with a six-second cooldown. Repeated pressure, an assist or the fifth contact opens a 26-tick free opportunity while stunned or down. Press C, R1 or the touch button labeled **Free**. The normal cooldown keeps counting. Solo strings end by seven hits. A second attacker scales damage to 65% and caps a shared string at four. An assist arriving after four contacts cannot add a fifth.

### Element decisions

| Element | Reason to commit | Opponent's answer |
|---|---|---|
| Fire | Dive onto a grounded rival or build burn pressure. Heat only increases pressure on a burning target. | A Water cast can douse burn. A well-timed River Hook intercepts an incoming fireball. |
| Water | Pull a retreating player back into jab range and turn projectiles into steam. | Change height or block the hook. Repeating the pull gives the defender free Break. |
| Air | Extend a launch, push someone out or return a projectile during Vortex frames 5–15. | Delay the shot until the return window closes or punish the recovery up close. |
| Earth | Brace absorbs a rush and staggers the attacker. Pillars interrupt clear projectile lanes. | Throw a bracing player, wait out armor, or break cover with a heavy strike. |

Connecting distinct elemental hits back-to-back in a fresh chain restores 18 guard. Their chi costs remain. The game keeps all six techniques per element and the same input layout. Crossing elements is optional.

## Network and release checks

Direct and hub rooms run the same 60 Hz host simulation. The client predicts horizontal movement in neutral and replays unacknowledged inputs on correction. Buttons and guard changes use reliable messages alongside sequenced movement. The host samples up to six ticks of melee history from measured round-trip time, respects current invulnerability and simulates projectiles in the present. Active rooms send frequent snapshots, dropping to every third tick while idle. This is host authority with limited prediction. Attacks still wait on the host and there is no full rollback.

- **1v1 release clients.** The installed APK created a room on a loopback-only Windows hub. The Windows executable joined via full invite and readied by keyboard. Android started the match. Two injected touch contacts held movement and slid Dash onto Light. Rowan went from 1,000 to 958 and then 867 HP. Keyboard E on Windows pulled Ember to 962 HP. Android conceded to exercise results. One rematch vote held the result. The second restarted at full health with the 0–1 score preserved. [Room](Android-Friends.png) · [Cross](Android-Cross.png) · [Return](Android-Return.png) · [One vote](Android-Vote.png) · [Round two](Android-Rematch.png)
- **2v2 release clients.** A local test request reserved a 2v2 room. Windows took the first seat, Android entered its six-character code from the Server tab and joined as a guest. Switching sides and readying let the two clients fight two CPU rivals. [Android guest](Android-Join.png) · [Allied seats](Android-Team.png) · [Fight](Android-Coop.png)
- **Network regression.** 24 room, 25 hub and 11 synthetic sync checks passed. These cover wrong codes, direct ENet invites, ready gating, shared health, side switches, rematches, reconnect tickets, isolated private and Quick Match rooms, late snapshots, missing motion packets and four-tick correction. The client retained its seat and score after a simulated disconnect. No public listener remains.
- **Combat regression.** All 37 balance and 54 sparring assertions passed. The same held Light opening in controlled exchanges yielded 230, 162, then 14 damage, with 7, 7, then 1 contact. Repeating dash yielded 5, 5, then 1. In 29 scripted fights, none of 16 repeated single-option attempts beat the mixed CPU. The set included edges, jump and dash loops, turtling, zoning, multi-attacker pressure and 3v3. The largest observed chain in that set dealt 253 damage.
- **Element stress test.** 96 extra duels covered all 16 ordered matchups with a melee kit and one element per side. The scripts used two reaction cadences, mirrored the starting offset and tried faster defense and escapes. Fire won 29, Air 27, Earth 21 and Water 19. The two sides won 50 and 46. The longest observed string was seven contacts and the largest recorded damage was 303. These are observations from the scripts. Water versus Fire merits human tests, and these numbers do not establish a global damage ceiling or human win rates.
- **Touch and desktop.** All 64 input checks passed, including every guided task. The three graphical Godot input runs passed 13 checks each at 960×540, 1024×768 and 1200×540 with simulated insets on the last. They exercise two simultaneous touches, pursuit, pause, resume, reset and 3v3 retargeting. The emulator also registered [a short hop](Android-Lesson.png) in the guided lab. The packaged Windows executable produced four in-game captures. [Windows menu](Main-Menu.png) · [Touch pursuit with insets](Touch-Pursuit.png)

![Windows and Android playing on the same side in the emulator view](Android-Coop.png)

## Performance and scope

Godot 4.8 ran in Compatibility mode through ANGLE on an Intel HD 520. Redrawing every circle as fresh geometry consumed much of a frame. A shared four-size alpha atlas now supplies fighter joints, shadows, effects and touch discs. In the idle lab probe, draw calls fell from 241 to 125 and reported primitives from 18,317 to 4,257.

| Windows run, 1152×648 | Median wall time per frame | 95th percentile |
|---|---:|---:|
| Saved movement baseline | 72.7 ms | 121.8 ms |
| Revised movement and renderer | 15.2 ms | 39.1 ms |

The same scripted movement run recorded 100 frame intervals after 15 warm-up frames, including image captures, in a hidden window with VSync disabled and the emulator closed. Godot used a fixed 60 Hz simulation clock. Wall times fluctuate with host load. Slow frames still exceed 16.7 ms. These measurements cannot guarantee 60 FPS or predict phone performance.

The tests used scripted inputs, Windows processes and an Android 9 x86-64 virtual device with software rendering. The APK passed v2 and v3 signature verification and installed over the previous version. It targets Android 7 or later and includes arm64-v8a, armeabi-v7a and x86_64. Physical hardware, controller vibration, human competitive feel, two distinct networks, internet latency and NAT traversal remain unverified. A reachable trusted host is required. Nothing was deployed publicly.

For reproduction see the [test output](Test-Evidence.txt) and the [build and test commands](../README.md#development). Run the supplied movement_playtest.gd graphically at 1152×648 with --disable-vsync --fixed-fps 60. The extra matchup script runs headless with --script docs/matchup_playtest.gd. The earlier PDF sheets and video document the motion design before this balance pass.

