# Fourfold · Reading speed at Ash Lake

[Watch Pursuit](Pursuit.mp4) · [Play with the HUD](Pursuit-Gameplay.mp4) · [See the touch controls](Touch-Pursuit.png)

The recordings use the same 480 ticks of player commands. The opening burst goes through the rival, turns back to hit in the air, then comes down heel first. Later beats show an escape, an elemental exchange and a parry counter. Use Watch Duel to take over mid-flight.

## What the reference shows

A frame-by-frame motion and color pass covered 6,990 frames of the supplied 24 fps *Red vs Black 2023* by MicroMist. I visually stepped through selected bursts, including the approach at 2:47 and aerial reversal at 2:56. The reference footage and soundtrack stay out of the game and the downloads.

| Moment | What carries the action | Choice in Fourfold |
|---|---|---|
| 0:32–0:39 | A small bright gaze precedes a large expanding beam against dark stone. | Eyes narrow and brighten on commitment. Short impact rays follow the direction of travel. |
| 1:25–1:26 | The two silhouettes stay distinct at torso scale. Round heads, two eyes and pale wraps carry most of the identity. | Ink and Ember use solid forms, a different value for the far limbs and one marked ankle. Costumes and streaming fabric are gone. |
| 2:39–2:46 | Tight framing isolates a fist. The cut back to open space reveals the launch distance. | The lens eases closer at short range and backs off to contain a launch. In a playable exchange the defender needs to stay visible. |
| 2:47.46–2:48.28 | The runner leans hard, folds a leg under the body and exits the shot. The long mark on the floor preserves the direction of travel. | Ink uses a forward lean and trailing arms. A short afterimage, spray from the foot and fading lines preserve the dash direction. |

| 2:56.21–2:56.75 | A one-frame change of side, four frames tucked, then three frames of extension. A missing silhouette punctuates the exit. | The crossing uses a very short visible path with a leading edge and an afterimage. The torso turns toward the opponent before the kick straightens. |
| 2:56.96–2:57.38 | The feet pass above the head. The direction changes again on landing. | The finisher lifts the hips into a somersault and drives down. The landing sends a separate shock across the lake. |

## The playable exchange

On the training floor, move toward the rival and dash, then hold Light. The five contacts fall on ticks **7, 20, 29, 35 and 49** at 60 Hz, including hitstop. There is space after the launch to read the switch, then only six ticks between the two flurry hits. The last beat takes fourteen ticks so the rotation reads. A miss or guard ends the route. A defender can also break out for 45 chi. A successful parry gives a short Light counter window.

Each body keeps its last pose during hitstop. The next action blends out of that pose. The same command stream drives training, the watchable duel and live combat. The defender can interrupt the sequence, and the attacker can spend the next cancel on a technique. See `pursuit_tests.gd` for the replay checks.

## Game references and decisions

- **Pose design.** Junya Motomura explains how individually adjusted poses make an animated silhouette more expressive. I used that principle to shape the jab load, cross follow-through and folded kicking leg, with continuous interpolation between them. [Guilty Gear Xrd, GDC presentation, slides 27–29](https://media.gdcvault.com/gdc2015/presentations/Motomura_Junya_GuiltyGearXrd.pdf#page=27)
- **Framing.** Sloclap describes balancing credible martial movement with cinematic framing. Here the zoom follows separation and jump height. Switching off Shake also disables the extra lens movement on big hits. [How Sifu’s kung fu combat works](https://blog.playstation.com/2021/11/18/how-sifus-kung-fu-combat-works/)
- **Readable stick combat.** The fast exchanges in this reference make a useful test of how little costume detail a player needs. Fourfold keeps the distinctive attack shapes and trims floating numbers outside Training. [One Finger Death Punch 2](https://store.steampowered.com/app/980300/One_Finger_Death_Punch_2/)
- **Controlling time.** This game's slow planning and choreography informed the Training controls. Fourfold keeps live matches at 60 simulation ticks per second. [Your Only Move Is HUSTLE](https://store.steampowered.com/app/2212330/Your_Only_Move_Is_HUSTLE/)

## Reproduce the timing check

1. Open Training, leave the dummy idle, and press J twice. The speed reads 1/4×.
2. Hold with K. Tap E, then tap L ten times. On the tenth tick the water pull should connect for 38 damage. The pose holds briefly during hitstop.
3. Advance to move frame 15. Follow the contact with Light. Watch how the hands travel from the pull into the jab.
4. Reset with T. Move while holding guard and watch each foot lift. Toggle facing lock with Tab and reverse direction. The shoulders turn over the feet.

The clips are fixed-rate Godot recordings with game sound effects. Capture speed does not measure live frame rate. Contact is determined by gameplay ranges and timing, so the tip of a drawn limb can differ slightly from the damage region.

