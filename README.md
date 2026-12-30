# Fourfold · Vermilion Pass

A 2D stick-figure martial arts game built in Godot 4.8 stable for Android and Windows x86-64. The two original fighters share one combat system with six techniques per element.

## Play

[Download Fourfold 1.2.0 for Windows and Android](https://github.com/theaipro/Fourfold/releases/tag/v1.2.0).

**Android** · Transfer **build/Fourfold.apk** to the phone, open it in Files and approve installation for that file source if prompted. Launch Fourfold in landscape. Choose **Training** for an idle rival or **Fight** for a CPU opponent. The [touch guide](docs/TOUCH.md) covers movement, all 24 techniques, defense and the lab controls.

**Try the pursuit** · Hold toward the opponent. Slide **Dash** onto **Light** and keep holding through the aerial cross. On desktop, press Shift while moving forward, then hold left mouse. On a PlayStation pad, dash with Circle and hold Square. The full five-hit sequence costs 30 chi. Release after the launch to stop, press Heavy after the cross to slam early, or weave an element into the opening. At close range hold Light for a seven-hit route.

**Watch Duel** · An eight-second match plays from ordinary game inputs. Tap anywhere in the fight on Android or press a combat input on desktop to take over as Ink with health, positions and the combo intact.

Open **build/Fourfold.exe** in a development build. In the Windows ZIP, extract the folder first and open **Fourfold.exe**. Keep **Fourfold.pck** beside the executable.

Use the mouse, arrow keys and Enter, or a controller D-pad and the bottom face button. Choose the format before starting a CPU fight or hosting a match. Escape opens the pause menu. Online simulation continues while the menu is open.

Open **Style Book** from the main menu or pause menu. Use left and right arrows to navigate. Click on the left quarter of the page to go back or the rest to advance. Escape returns to the menu. The same 17 illustrated sheets are in [the PDF](docs/Fourfold-Style-Book.pdf). The [combat study](docs/FIGHTING_IN_2D.md) explains the research, player decisions, numbers and drills.

## Watch the fighters

[Watch the pursuit](docs/Pursuit.mp4) or [see the gameplay HUD](docs/Pursuit-Gameplay.mp4). Run `Fourfold.exe -- --reel` to play the exchange or add `--cinema` to hide the interface. See [the motion study](docs/MOTION_STUDY.md) and sheet 17 of the style book for the timing.

In Training, **J** switches between normal, half and quarter speed. **K** holds the current frame or resumes. **L** advances one tick and holds. Queue a strike while held and tap L to step through it. A white marker follows the active move across the gold startup, red active and green recovery intervals. The training shortcuts can be rebound on the keyboard. T returns to a fresh full-speed round.

## Default inputs

| Action | Keyboard and mouse | PlayStation layout |
|---|---|---|
| Move and crouch | A / D, S | Left stick |
| Light string and heavy launcher | Left and right mouse | Square and Triangle |
| Low strike and sweep | Hold S with light or heavy | Down plus light or heavy |
| Feint and close throw | Hold W with light or heavy | Up plus light or heavy |
| Jump and dodge | Space and Shift | Cross and Circle |
| Parry, then guard | Tap or hold Ctrl | Tap or hold L2 |
| Escape from hitstun | C with 45 chi or a free Break | R1 |
| Toggle facing lock and cycle target | Tab and middle mouse | R3 and L3 |
| Primary Fire, Water, Air, Earth | Q, E, R, F | R2 with Square, Cross, Circle, Triangle |
| Secondary Fire, Water, Air, Earth | 1, 2, 3, 4 | L1 with Square, Cross, Circle, Triangle |

Use a neutral direction, hold S or hold W with the eight arts to reach all 24. On a gamepad, set the stick and hold the trigger or shoulder modifier before pressing the face button. Hold and release neutral 1 or 4 for a charged shot. The Controls menu stores keyboard, mouse and gamepad settings in three local profiles.

**First drill.** Open Training. Move close with D. Press light twice, then F, R, Q on successive contacts. The unguarded sequence launches the opponent, follows into the air and finishes with a fire kick. From the starting distance, E pulls the dummy into range. G changes dummy behavior, H shows approximate collision regions, T resets, I toggles infinite chi, V starts or ends recording and B toggles playback.

## Learn the movement

Choose **Training** and press **Y**, tap **Drills**, or select **Guided Drills** from the pause menu. The four tasks use live inputs. Try a quick hop, hold Jump and press down near the peak to fast-fall, stop a rushing opponent, then land Earth and cancel into Air. A successful change of element during a connected string restores 18 guard. Turn the drills off to return to free practice.

At midrange, a short hop and a full jump start alike. Release Jump early to land in front of a whiff, or hold and steer across. Save your single air dash to change the landing. A missed Heavy leaves a punish window. On defense, tap Guard once on the tell, hold it for cover or use Break when the free window appears. Landing the same opening repeatedly gives the opponent better answers. See the [measured changes and match results](docs/PLAYTEST.md).

## Playing with friends

Both players need **Fourfold 1.2.0**. Choose **Play with Friends**.

1. Pick a format and choose **Create Room**. Tap **Copy Code** and send the six characters to your friend.
2. Your friend types or pastes the code and selects **Join Room**. You can change sides in the lobby.
3. Guests tap **Ready Up**. The host chooses **Start Fight**. Open slots are filled by CPU fighters.
4. After a round, everyone votes **Rematch** to keep the score and start again.

**Internet rooms** use the hosted Fourfold service by default. The first request after an idle period can take up to 90 seconds. Wait for the code or use **Nearby Only** to host on the same Wi-Fi. Guests enter either kind of code on the same screen. **Quick Match** looks for another player who chose the same team size. A service interruption or exhausted free allowance can temporarily prevent online play. Nearby matches remain available.

![Play with Friends](docs/Friend-Menu.png)

Lobby codes expire after ten minutes of waiting. If a code fails, check that it came from a current room and both players are on the same release. During a fight a disconnected player's seat is held for up to 20 seconds. A server restart ends its rooms. Keep your code private. Anyone with it can request an open seat.

[Release checks and screenshots](docs/QA-1.2.md) · [Movement and combat study](docs/PLAYTEST.md)

### For server operators

The optional **Advanced** section supports a custom room service and direct connections. The default flow needs only the code. The secure web service proxies HTTPS and binary WebSockets to the same headless Godot simulation. A single instance hosts up to eight rooms in memory. Its internal ports stay on loopback. Run `python -B ops/verify_web.py <path-to-godot-console>` from the source root with the Python dependency listed in `ops/requirements.txt` to test the bridge locally. The Windows export also supports a private loopback ENet hub with `Fourfold.exe --headless -- --hub --local --port=35240`. Direct player-hosted rooms end when their host leaves.

## Development

Import project.godot with Godot 4.8 stable and install matching export templates. The renderer uses Compatibility.

- `touch.gd` tracks individual touch contacts and converts them to the shared combat inputs. `rush_fx.gd` draws speed lines and impact effects.
- `sim.gd` owns the 60 Hz side-view simulation, attack data, defense, projectiles and terrain.
- `motion.gd` defines the starting pose, contact and recovery for each move. It tracks stride, landing, hitstop and transitions between attacks.
- `rig.gd` draws the silhouettes and `world.gd` handles the camera, reflections, terrain and effects. The arena uses the original generated painting `ash_lake.png`. The earlier `valley.gd` is an unused landscape study.
- `reel.gd` feeds both fighters scripted inputs for the demo. `motion_tests.gd` checks the drawing geometry and animation against the combat data.
- `book.gd` draws the 17 sheets using the same rig and effects. `hud.gd` owns the menus and match display.
- `main.gd`, `controls.gd`, `audio.gd` and `net.gd` handle match flow, input profiles, sound synthesis and networking.

Run from the workspace in PowerShell.

```powershell
$g = '.\.tools\godot\Godot_v4.8-stable_win64_console.exe'
& $g --headless --path . --import
& $g --headless --script tests.gd
& $g --headless --script motion_tests.gd
& $g --headless --fixed-fps 60 --script lab_tests.gd
& $g --headless --script pursuit_tests.gd
& $g --headless --script balance_tests.gd
& $g --headless --script pace_tests.gd
& $g --headless --script sparring_tests.gd
& $g --headless --script sync_tests.gd
& $g --headless --script friends_tests.gd
& $g --headless --script latency_tests.gd
& $g --headless --script room_tests.gd
& $g --headless --script hub_tests.gd
& $g --headless --fixed-fps 60 --script touch_tests.gd -- --touch
& $g --fixed-fps 60 --resolution 1200x540 --script touch_playtest.gd -- --touch --notch
New-Item -ItemType Directory -Force -Path build | Out-Null
& $g --headless --path . --export-release 'Windows Desktop' 'build/Fourfold.exe'
& $g --path . --resolution 1920x1080 -- --atlas
python docs/package_atlas.py
```

The atlas exporter uses a graphical window and writes into docs/sheets. Actual capture dimensions depend on the available screen. The packaging script uses PyMuPDF to add bookmarks and source links to the illustrated PDF and to package individual sheets. The PDF pages are rendered images. The editable drawings, text and motion poses live in the GDScript sources.

The old 3D study and build prompt are historical references. The [2D study](docs/FIGHTING_IN_2D.md) and [style book](docs/Fourfold-Style-Book.pdf) supersede their camera, modeling and control proposals.
