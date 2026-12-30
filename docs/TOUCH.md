# Fourfold on Android

## First fight

Open the signed **Fourfold.apk** in Android Files, approve the installation if prompted, then open **Fourfold** in landscape. Training starts with a stationary rival. In Fight, the other seats are played by the CPU. Format switches between 1v1, 2v2 and 3v3. Watch Duel lets you tap into an exchange already in progress.

1. Hold the left stick toward the opponent. With the other thumb, press **Dash**, slide onto **Light** and hold. Look for the midair switch of sides and the heel slam.
2. Try it again. After the switch, release Light and tap **Fire** to change the ending. **Heavy** at the same point skips the flurry and goes straight to the slam.
3. Tap **Guard** just before impact to parry and press Light immediately for a counter. Holding Guard blocks. Tap **Break** while stunned to spend 45 chi and escape. The number on Break shows its cooldown. When free Break lights up after a repeated opening, a team assist or a fifth hit, tap it immediately. It works even during cooldown.
4. Tap the crosshair to toggle facing in a duel or cycle live opponents in a team fight. Horizontal movement and facing determine aim. Tap Jump for a short hop or hold for height. Pull down near the peak to fast-fall. Your single air dash can change where you land.

The bars show health, gold chi and white guard. A matching zone can reduce the cost of an elemental attack. A colored ring, technique label and short vibration give feedback. Under Touch Guide you can toggle feedback and camera shake. Vibration depends on the device.

![Two-finger pursuit in the Godot touch interface](Touch-Pursuit.png)

## Element selection

Use the stick height when your finger first touches the element. Keep it centered vertically to pick from the first two rows, even while moving horizontally. A tap casts on release. For the other technique, start on the element and slide upward before releasing. The label shows the selected technique. For a charged attack, slide up on neutral Fire or Earth and keep holding until the bar fills. Releasing early fires sooner.

| Stick and gesture | Fire | Water | Air | Earth |
|---|---|---|---|---|
| Level, tap | Furnace kick | River hook | Rising spiral | Fault step |
| Level, slide up | Split flame | Restoring pool | Hollow vortex | Slingstone |
| Down, tap | Jet step | Undertow | Slipstream | Rooted brace |
| Down, slide up | Kiln breath | Ice lance | Shear line | Rampart |
| Up, tap | Cinder palm | Current ride | Pressure palm | Quarry fist |
| Up, slide up | Flash vent | Turning tide | Crosswind | Ridge ride |

Hold down for Low or Sweep with the two attack buttons. Hold up for Feint or Throw. Level Light and Heavy return when the stick moves back to the middle.

## Training and interruptions

Tap **Drills** beside **Lab +** to practice a short hop, fast-fall, defending against a dash and changing Earth into Air on contact. The lesson advances when you succeed. Tap **End** to return to free practice.

Tap **Lab +** to reset the round, change CPU behavior, see hitboxes, toggle infinite chi, record or loop, change speed, hold or step a frame. Use the top-right pause control or Android Back to pause. Offline fights also pause on loss of focus. Resume explicitly to continue. Online matches stay live while the overlay is open. Returning sends neutral controls until you touch again. For friends, open **Play with Friends**. One player taps **Create Room** and **Copy Code**. The other enters those six characters, taps **Join Room**, then **Ready Up**. The host taps **Start Fight**. See [room setup](../README.md#playing-with-friends).

## Layout decisions

The prototypes used a 1280 × 720 logical viewport with a 290 × 225 region for bending. A 6 × 4 grid for 24 techniques left just 48 units between adjacent targets. Eight radial choices at a 90-unit radius gave 69 units of spacing. Reaching 94 units required a radius of about 123 and a drag on every cast. Four direct pads give at least 110 units between centers with a 94-unit button diameter. Each pad has two gestures and three stick positions. A primary cast requires no drag and the alternate uses a 32-unit threshold at normal scale.

The code tracks each contact by ID, so the movement finger can stay down through a dash, strike, guard or charge. A press and slide in the same physics tick preserves the dash. Brief guard taps last through one input sample. The camera reserves space for controls on short screens. The view expands to fill extra width or height and the buttons use the display safe area.

## Rebuilding

Use the Android preset in Godot 4.8 with matching Android templates, JDK 17 and Android SDK build tools. For a release export, supply your own signing credentials using Godot's Android release keystore settings or environment variables. The local signing files are excluded from the archives. The release uses the package ID `com.fourfold.ashlake`. The desktop release also accepts `-- --touch` on a touch display. The graphical input test uses simulated touch events and needs no touchscreen.
