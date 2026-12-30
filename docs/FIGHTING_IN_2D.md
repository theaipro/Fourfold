# How a fight changes in two dimensions

> Earlier design notes. The [1.1.1 playtest](PLAYTEST.md) documents current movement, combat timings and counterplay.

A companion to the [17 illustrated sheets](Fourfold-Style-Book.pdf). This is a game design study. The movement references describe combat sports. The frame counts, costs, bending, damage and defensive rules belong to Fourfold.

## An exchange starts before the first strike

Imagine both players near the broken pillar. One takes half a step forward. The other gives up ground. No hit has landed, yet the second player has lost space to retreat. If the same step draws a parry instead, the first player has learned something about timing. The player who always completes the same three hits gives the opponent a pattern to interrupt.

An effective fighting game lets a player recognize that problem and change their decision. The useful unit of animation is a pair of bodies. Read the approaching fighter, the opponent's answer and the space left between them on the next beat.

A review of combat-sport research found that expert groups generally anticipated more accurately and responded faster than less experienced groups. This supports making preparation readable. It does not establish a universal number of frames for a parry. [Perceptual anticipation review](https://www.frontiersin.org/journals/psychology/articles/10.3389/fpsyg.2022.961960/full)

## Eight ideas from martial arts

| Lens | What to watch in a reference | Translation into a side view | What the player learns |
|---|---|---|---|
| Boxing | Range, lead-hand rhythm and where a defensive movement leaves the torso | A short jab, a deeper cross, a crouch below the high line and a short parry window | A player who commits to the same beat becomes predictable. |
| Karate | The contrast between a still guard, a committed entry and a sharp finish | Hold the start pose long enough to see it. Extend the rear fist on the cross. Leave a visible return. | Entering at the wrong range costs time even when the fist is fast. |
| Taekwondo | How the knee can rise before the lower leg reveals the final line | Draw the chamber separately from extension. Keep space between knee and chest. | The preparation and the moment of contact are two different cues. |
| Muay Thai | Movement of the pelvis and the supporting leg through a kick | Tilt the torso against the reaching foot. Show the hip moving before the end of the limb. | A large movement earns reach and trades away a quick reset. |
| Judo | The partner's center leaves the base before the fall | At close range, the defender tips and falls out of the standing block. A jump leaves throw range. | Staying in guard indefinitely creates a different vulnerability. |
| Tai chi | Receiving force, shifting weight and changing its direction | The lead hand draws an arc as the hips retreat. Water pulls or returns a shot. | Redirecting a commitment can make space more valuable than damage. |
| Baguazhang | Relative angle and circular stepping | The 2D plane removes lateral circling. Air's Slipstream briefly lets a fighter cross the opponent and emerge on the other side. | The corner and the facing direction can change in one decision. |
| Hung Ga | A wide base, a low center and deliberate stops | The legs spread before the arm rises. A seam, wall or slab moves with the plant. | Visible preparation gives the opponent time to decide whether to interrupt or leave. |

These comparisons are selected animation cues. Individual practitioners vary, and no entire discipline is represented by one movement. The standard fighter shares the same move set on both teams. The studies do not represent eight separate characters.

The boxing handbook connects counters to the end position of a defense. The comparative kicking study tracks expert performers in three sports and reports shared mechanics as well as differences. The judo reference is an example of balance breaking and coordinated movement, not a model for every throw. [England Boxing coaching handbook, p. 88](https://www.englandboxing.org/wp-content/uploads/2026/02/EB_Boxing-Coaching-Handbook-Part-1_09_02_26.pdf#page=88) · [Gavagan and Sayers, PLOS ONE](https://doi.org/10.1371/journal.pone.0182645) · [IJF technique reference](https://judo.ijf.org/techniques/Tsuri-goshi)

The four elemental movement influences come from the cited production interviews. The game poses and abilities are original interpretations. [Sifu Kisu interview](https://www.menshealth.com/entertainment/a32689010/avatar-the-last-airbender-martial-arts/) · [Bending production interview](https://www.netflix.com/tudum/articles/what-is-bending-avatar-last-airbender)

## Reading the game

### 1. Measure the gap

In the simulation, distance means horizontal separation between fighter origins. On level ground at a frozen instant, the maximum separation for a throw is 1.18 game units. The jab checks 1.60, the cross 1.85 and the high kick 2.10. Movement during startup changes the distance at contact. These figures do not measure human reach. Jump height, cover, facing, guard and invulnerability can all invalidate a hit. The training overlays are approximate visual aids.

The first approach is a question about the opponent's habits. Do they retreat, hold a line, or start an attack? A light attack can be useful even when the immediate goal is to bring out a defensive response. Overcommitting at long range leaves an opening. A study of taekwondo observed different spacing in competition and training. Test ideas with the live CPU and with other players after practicing against the stationary dummy. [Maloney et al., Frontiers in Psychology](https://www.frontiersin.org/journals/psychology/articles/10.3389/fpsyg.2018.00025/full)

### 2. Change the beat

At 60 simulation ticks per second, the jab first becomes active on frame 5, about 83 ms into the move. An opponent often needs to predict it from range or rhythm. The game offers a feint on W + light. It does no damage and can branch into an attack or guard on frame 5. The heavy first becomes active on frame 15. It asks the defender to wait longer and tests a crouching guard. These are game values, independent of the rendered frame rate.

A nine-tick input buffer helps a follow-up survive a short timing error. Hitstop freezes just the affected combatants and accepts the next command. A contact cancel cuts recovery after a confirmed touch. A miss can still be covered by a paid dash after the active window. That last decision matters because an escape from hitstun needs 45 chi.

### 3. Defend for the next position

| Opponent's choice | First answer to try | What the answer gives up |
|---|---|---|
| Quick high jab or cross | Crouch, or time a parry at the start of contact | A crouching guard loses to a heavy. An early parry becomes a normal guard. |
| Sweep or Undertow | Hold down and guard, or jump | A jump commits you to a landing. A crouching guard remains vulnerable up close. |
| Held standing guard | Enter close throw range, threaten low, or charge a guard break | The throw can miss a retreat. Quarry Fist leaves a long opening if it misses. |
| Repeated projectiles | Raise cover, reflect with Turning Tide, or disperse with Crosswind | Those choices spend chi. Cover can also block your own projectile. |
| A launch into a pursuit | Escape after hitstop if you have 45 chi and the cooldown is clear | The 360-tick cooldown can leave you exposed in the following exchange. |
| Pressure near a wall | Use Slipstream to change sides or break the wall with a heavy | A failed side change may spend the resource needed for escape. |

### 4. Understand where the damage came from

[Sheet 11](sheets/11.png) illustrates an actual regression fixture at 1.4 game units, on level ground and outside the elemental zones. The dummy does not defend. The simulation adds the next input after each connection.

| Tick | Move | Contact damage | Chi left | Decision created |
|---:|---|---:|---:|---|
| 5 | Jab | 35 | 100 | Confirm the opening. |
| 16 | Cross | 36 | 100 | Choose a grounded continuation or a launch. |
| 30 | Fault Step | 52 | 75 | The attacker can chase or keep defensive resources. |
| 44 | Rising Spiral | 31 | 55 | One more attack will reduce the reserve below an escape. |
| 57 | Furnace Kick | 60 | 25 | End the exchange with knockdown. |

The five hits total 214 immediate damage. The burn can add more later. Each prior hit reduces scaling by 10 percentage points down to a floor of 40%, with fractional damage truncated. This is why the same 100-base-damage finisher gives 60 at the end of this route. The strategic fork is at 55 chi. Finishing spends 30 and leaves 25. Stopping preserves an escape if its cooldown is clear.

### 5. Practice with a real choice

1. **Range.** Choose Training and press H. Approach from a distance in short steps. Find the latest spot where a jab connects. Repeat with a throw and with a sweep. Separate the distance traveled during startup from the visible reach of the limb.
2. **Recognition.** Record a jab, a pause, another jab and a sweep with V. Press V again to loop. Alternate high defense with low defense. Vary the pause in a second recording so you have to read the pose.
3. **Commitment.** Set the dummy to Guard with G. Compare the result of three light presses, S + heavy and W + heavy inside throw range. Note the difference between avoiding a hit and losing guard strength.
4. **Economy.** Turn infinite chi off with I. Repeat the five-hit route, then repeat it without the last kick. Compare the remaining chi to the escape cost.
5. **Position.** Set the dummy to Fight. Try winning an exchange near a pillar, then break the pillar and repeat. The same projectile becomes a different threat when the lane is open.

## Reading the animation

In the [recorded duel](Pursuit-Gameplay.mp4), watch the opening launch, the change of side and the two fast air contacts before the diving heel. Pause on contact to see the attacking pose hold while the opponent recoils. On a cancel, the next movement starts from the pose the player just saw. [The timing notes](MOTION_STUDY.md) show which inputs can change that exchange.

Walk backward and then run forward in Training. The distance traveled sets each step, so slowing the fighter also slows the stride. Compare the tucked legs at the apex of a jump with the reaching foot on descent and the bent knees on landing. Follow the white band on the lead ankle. Use J to change speed, K to hold or resume and L to advance a single tick. See the [visual reference study](MOTION_STUDY.md).

## Production limits

Character motion is drawn procedurally from keyed poses and joint geometry. Foot placement, guards, recoil and silhouette are stylizations. The throw uses a short, timed fall. There is no persistent clinch, ground wrestling, motion capture or anatomical injury simulation. Contact resolves through authored range and height checks, so the visible fist does not drive collision. The CPU uses rules and timing patterns. Human playtesting is still needed for balance and readability.


