# Feature notes and playtest checklists

This page keeps the detailed feature notes and manual **F5/F6** checklists that support the [README](../README.md). Each section records what a human tester should look at, and which results the user has already accepted. Automated coverage is described in [VALIDATION.md](VALIDATION.md); headless checks cannot confirm visual quality, audio mix or GPU performance.

## M1 review session

One F5 session of about 40 minutes decides four roadmap tasks: **M1.04**
(no regressions in the consolidated build), **M2.03** (B-03 sample room art),
**M2.04** (modular library and station finish) and **M3.05** (health, damage,
death and restart). It replaces the consolidated playtest below as the gate
for the stable build. That checklist's audio, EX-07 listening and display
cadence items move to M4.06, M5.06 and M2.07.

### 1. Start the build

1. Close every Godot window.
2. In a terminal:

   ```bash
   cd ~/Workspace/ARCA
   git branch --show-current     # expect: s2/consolidation
   git diff --stat 52ac997 -- arca player enemies menu effects_shared addons project.godot
                                 # expect: no output (game identical to 52ac997)
   bash scripts/editor.sh --nvidia
   ```

3. Wait for the editor's import bar to finish, then press **F5**. The title
   reads *ARCA / CONTINUITY STATION*.
4. Play at 1920 × 1080 with sound on. Leave the frame limit uncapped (**F4**
   cycles uncapped, 120 and 60). Press **F3** to read FPS when something
   feels slow. A black *PREPARING STATION* cover of about 1 s is
   expected (up to 12 s on a cold first launch).

### 2. Part A: New Game, Sector B (about 25 minutes)

Choose **New Game**. The tag in brackets says which task each step decides.

1. **B-01 maintenance, spawn.** Turn the camera slowly through a full circle.
   Look at the walls, floor, ceiling and the repair props: manifold, pumps,
   tool chest, cart, switchboard, spares racks, lockers. *[M2.04, M1.04]*
2. **Fuse corridor.** Enter the yellow *SERVICE / FUSE ACCESS* corridor, find
   the fuse behind the far screen and take it with **E**. Watch for a freeze
   on the first turn into the corridor. *[M1.04]*
3. **Power and hatch.** Install the fuse at the panel with **E**. Watch for a
   freeze when power returns. When the raptor comes out of the hatch, **let it
   bite you once**: the health bar must drop, the screen flash red and Regina
   react. Then fight (right mouse to aim, left to fire) or evade. Watch whether
   the raptor, Regina or the camera catch on props. *[M3.05, M1.04]*
4. **B-02 security.** Go through the powered door. Do not linger near the
   sleeping raptor. Check that *SECURITY CONTROL* and the boards are readable
   from the normal camera. *[M2.04]*
5. **B-03 control office (sample room).** Stop at the door for ten seconds,
   then walk around the room once. Judge it as the quality bar for every
   other room: does it read as a working station control office, are the
   materials, furniture, lighting and wet floor credible at TPS distance, is
   anything floating, flickering or out of scale? *[M2.03]*
6. **Office items.** Take the keycard from the back workstation. If you are
   hurt, take the medkit and check that health rises. Save at the checkpoint
   terminal with **E** and read the confirmation. *[M3.05]*
7. **Die on purpose.** Head towards the exit lift and stand still when a
   raptor attacks until Regina dies. Check: she plays a death reaction (no
   frozen pose), the raptor stops, nothing keeps moving or playing, and the
   panel shows the run summary. *[M3.05]*
8. **Retry.** Choose **RETRY FROM CHECKPOINT**. Check: you are back in the
   office with the keycard, the same health and ammunition as when you saved,
   the medkit you used is gone and the hatch stays settled. *[M3.05]*
9. **B-04 logistics and lift.** Look at the weigh station, forklift bay,
   staging bays and floor markings. The lane to the lift and the raptor's run
   from the west doorway must stay open. Use the keycard on the far door and
   step onto the green marker in the cabin: *DEMO COMPLETE*. *[M1.04, M2.04]*
10. **Restart.** On the *DEMO COMPLETE* panel press **Backspace**. Check that
    the mission starts from the beginning with the fuse back in place, full
    starting ammunition and a closed hatch. Then press **F8** in the editor to
    stop the game and **F5** to start it again. *[M3.05]*

### 3. Part B: Full Station (about 15 minutes)

1. Choose **New Game / Full Station**. Repeat Sector B quickly: fuse, power,
   keycard, the B-02 reader, then enter the B-04 hall. The HUD then says
   *SECURITY CLEARED / Return to the D1 habitation reader in B-02*.
2. Open D1 and walk through **three wing rooms** (for example ward,
   quarters and washrooms). For each, ask: does the furniture tell you what
   the room is for, and does it match the Sector B family? Note props that
   block a door or a camera turn. *[M2.04, M1.04]*
3. Go back to B-04, take lift **L1** up to the terrace and back down once.
   Watch for a freeze or slow frames in the lift and on the terrace. *[M1.04]*

### 4. Defects to report

Report anything below with the room, what you saw and how to repeat it.
A screenshot (Print Screen) helps.

- Crash, soft-lock, or an objective or door that will not respond.
- Camera passing through walls or props, or a prop hiding Regina.
- Regina or a raptor stuck on a prop; a prop blocking a door or lane.
- A visible freeze (half a second or more), or F3 staying below 120 FPS in a warm run (the target is 120 FPS at 1080p).
- Floating, sunken, flickering or wrongly sized props; missing or pink textures.
- Signs or labels unreadable from the normal camera.
- Death: frozen pose, damage after death, sound or movement continuing.
- Retry or restart restoring the wrong health, ammunition, items or doors.
- Anything in B-03 or the wing rooms that you would not accept as final art.

### 5. Blocking or art?

Only **blocking** defects are fixed before the stable build (M1.06). **Art**
imperfections are recorded and handled in M2.

| Blocking: fixed in M1 | Art: recorded for M2 |
| --- | --- |
| Crash, soft-lock, objective, door or interaction that fails | Material, colour, wear or lighting you dislike |
| Regina, a raptor or the camera stuck; a prop blocking a door or the route | Props that look sparse, repetitive, generic or out of place but do not block play |
| Camera that hides Regina or the threat during play | Minor intersections or small floating props away from the path |
| Freeze of half a second or more, or a warm run below 120 FPS | Signs that read poorly but do not hide where to go |
| Health, damage, death, retry or restart giving the wrong result; anything moving after death | Death or hit animation quality (M3) when the result is correct |
| Something that worked on `main` and no longer works | B-03 or library not approved as final art (M2.03 and M2.04 return to M2 with your notes) |

When unsure, mark it **B** and add a note; I will classify it and tell you.

### 6. Checklist

Copy this into your reply and fill it in while you play. Mark each line
**OK**, **B** (blocking) or **A** (art, for M2) and add a short note.

```text
M1 REVIEW SESSION   date: ______   build: s2/consolidation @ 52ac997
OK / B = blocking / A = art for M2   + note

[M1.04] B-01 camera turn: no clipping through service runs ......... __
[M1.04] Fuse corridor first turn: no freeze ......................... __
[M1.04] Power restore: no freeze .................................... __
[M1.04] Ambush: nobody snags on props, lanes clear .................. __
[M1.04] B-04: lane to lift and raptor run open ...................... __
[M1.04] L1 and terrace: no freeze or slow frames .................... __
[M2.03] B-03 approved as the sample room (yes / no + why) ........... __
[M2.04] Sector B finish and props read as one family ................ __
[M2.04] Three wing rooms read their purpose, same family ............ __
[M2.04] Library approved (yes / no + why) ........................... __
[M3.05] Bite: health drops, red flash, Regina reacts ................ __
[M3.05] Medkit raises health ........................................ __
[M3.05] Checkpoint saves at the office terminal ..................... __
[M3.05] Death reaction, nothing moves after death ................... __
[M3.05] Retry restores office, keycard, health, ammo ................ __
[M3.05] Restart resets the whole mission ............................ __
Lowest FPS seen (warm run) and where: ______
Other defects: ______
```

## Consolidated playtest for `s2/consolidation`

Superseded as the stable-build gate by the [M1 review session](#m1-review-session). Kept for reference.

One pass covers every human check still open on the integration branch. Use
the real game with **F5** on the RTX 3050 setup at 1080p. Note each result
and timestamp. Automated results are recorded in
[S2-CONSOLIDATION](tasks/S2-CONSOLIDATION.md).

**Before starting:** for one cold run, clear the shader caches
(`~/.local/share/godot/app_userdata/ARCA/shader_cache` and
`~/.cache/nvidia/GLCache`). Then play a second, warm run.

1. **Loading (PERF-01).** Choose **New Game**. Time the black *PREPARING
   STATION* cover. Expect about 0.7 s warm and up to 12 s cold. Then confirm
   the first turn into the fuse corridor and the power restoration have no
   visible hitch.
2. **B-01 maintenance.** From spawn, read the room as a pump hall with a
   repair in progress: manifold over the pumps, tool chest, diagnostic cart,
   switchboard and spares racks on the south wall, lockers and permits board
   by the airlock. Check that the centre stays clear for the hatch ambush, and
   that the camera does not clip through the service runs along the walls.
3. **Fuse corridor.** Check the auxiliary switchboard, stores and cylinder
   cage on the west wall. The walked lane should feel unobstructed.
4. **Ambush and pack.** Restore power, survive or evade the hatch raptor and
   judge combat readability around the new perimeter props. Note any raptor
   that snags on a prop (the navigation was rebaked).
5. **B-02 security.** From the recess, check that *SECURITY CONTROL*, the
   camera index, the live monitor feeds, the archive and the key press read
   at TPS distance. Check the corridor procedure boards and the checkpoint
   header. Aim tight against a wall (the upstream arm offset can clip).
6. **B-03 office.** Confirm the reference room still reads as before, and
   that the keycard sightline is intact.
7. **B-04 logistics.** Check the weigh station, forklift charging bay, staging
   bays A1–A4, roll cages and floor markings. The lane to the lift and the
   freight raptor's run from the west doorway must stay open. Confirm the
   evacuation lift stays legible during pursuit.
8. **EX-07 and Troodon cues.** Trigger V1, V2 and V3. Judge direction and
   balance from both sides of the lift gate (S2-14, S2-14-AUDIO).
9. **Full station.** Choose **New Game / Full Station** and follow the S2-FULL
   manual path ([S2-FULL](tasks/S2-FULL.md#manual-review-path)). In each
   wing room, judge whether the furniture programme reads (ward, quarters,
   washrooms, laboratory, air handling, plant, freight, pens, stairs). Note
   empty central floors and any prop that blocks a door or a camera turn.
10. **Display cadence.** At 144 Hz, toggle **F4** between uncapped, 120 and
    60 FPS. Note tearing, judder or uneven pacing (S2-12, EXT-02, S2-15).
11. **Audio mix.** Listen for the switchboard and terminal hum, the monitor
    hum at the security post and the station loops against combat and the
    alarm.
12. **Lifecycle.** Pause, die, restart and retry from the checkpoint during
    an EX-07 cue and during the ambush. Nothing should play or move after
    death or completion.

Known open items: N1 bedding and the lower EX-07 physical handoff (S2-FULL),
the laboratory art acceptance (VIS-01), narrative approvals (LORE-01) and a
surface sign that renders through the Q-01 lid.

## Mission playtests

### Earlier maintenance-sector playtest

The user accepted the combined F5 playtest on 2026-11-24.

1. Start a fresh mission with **F5**. Step left and right with and without aim, then sweep the camera up and down while sidestepping. Watch Regina's feet, wrist and pistol as you start and stop.
2. Fire several rounds. Press **R** to reload and **Escape** during the reload. Check that reload completes after you resume. Find the ammo box in the marked service corridor. Take damage, then use the medkit in the maintenance room. An empty gun with reserve should reload on the next fire attempt.
3. Restore power and escape without killing the raptor. Check the victory panel's time, shots, damage and **EVADED** result. Restart with **Backspace** and let the raptor kill Regina on another run. Check the defeat panel and verify that Backspace restores both pickups, 100 HP and 12 / 12 ammo. A run that kills the raptor should show **KILLED**.

### Route and camera playtest

This blockout increment is a route-and-camera experiment, not a new camera controller. From the starting area, the service entrance should be recognizable while the fuse itself remains concealed. The corridor uses a screened alcove, a return sign and the existing third-person spring arm; one inherited crate is repositioned in the mission only to reveal the entrance.

The user accepted the service corridor in an F5 playtest on **2026-10-17**: "The service corridor works in my F5 playtest." The target remains **roughly 10–20 seconds of ordinary walking from fuse to panel**; the automated root-motion route measured **19.6 simulated seconds**, including brief waypoint settling. No human timing measurement was reported.

### Service hatch F5 checklist

1. Restore power and look toward the marked hatch beside the green exit. Check the red warning, visible sliding hatch and raptor walking through the opening, with enough time to react. Movement and camera control remain yours.
2. Evade through the green exit without shooting. Restart and separately check that shooting the emerging/active raptor still works.
3. Pause/resume during opening and walk-out, then restart during the sequence. Check that motion freezes/resumes and restart restores the closed hatch and hidden predator; death/completion must prevent later entrance movement.

The sequence gives a 1.4-second warning, a one-second hatch opening and about 2.3 seconds of collision-aware walk-out before the existing alert/combat flow. The user confirmed that the service hatch passed this F5 checklist on **2026-10-17**, accepting hatch readability and reaction comfort. The task was closed through documentation only; no gameplay fixes were needed. This acceptance is not a GPU performance measurement.

## Gameplay raptor

The mission and predator test room now use **Ferocious Industries' PBR Velociraptor**, licensed under CC BY 4.0. It replaces the previous visible raptor; it does not add another enemy. The existing AI, collision, health, 20-HP bite, navigation and hatch lifecycle remain unchanged. Its visual wrapper selects Idle_02, Walk, Jog, Bite_02 and Death_01; the source rig and clips remain intact. See [the source/adaptation notes](../arca/assets/raptor/ferocious/README.md) and [credits](../ATTRIBUTIONS.md).

Press **F5**, restore power and inspect the new raptor emerging from the service hatch. Check its facing, walking/chasing, bite, death, pause and restart. Source contact/material limitations remain visible; this replacement does not resolve Regina's existing quality-gate failures.

### Hit reaction and alert roar

The raptor now **roars when it becomes alert** (`Roar_03`, fitted to the unchanged 0.7 s alert) and **flinches when shot** (`Hurt_01`, a 0.5 s stagger). A hit during the bite windup cancels that bite. Sustained fire can't stun-lock it: a new stagger needs 1.5 s since the previous one. A committed bite, an emerging raptor and a dormant raptor are never staggered. Damage, health, speeds and all other timings are unchanged.

F5 checklist:

1. Restore power and watch the raptor clear the hatch: it should roar with its jaw wide open, then start chasing.
2. Aim and shoot it while it closes in: it should visibly flinch and pause, then resume. Keep firing; it shouldn't flinch again until about 1.5 s later.
3. Let it start a bite (the orange `!` marker), then shoot it: the bite should be cancelled and you shouldn't lose health.
4. Pause during a flinch and resume: the flinch continues from where it froze. Kill it during a flinch: the death plays once.

## Pack Training drill

From the title choose **Pack Training** to enter the maintenance test bay with three Velociraptors. An exposed player can be seen from across the bay. Gunfire brings the pack towards the last audible shot. Break sight behind a barrier to test searching and flanking. Watch the lead animal give ground after an attack while a nearby partner approaches. The calls and short replies are spatialized.

Approach the short side of the desk, workbench or platform. Hold movement towards the top and tap **Space** near the approach to jump onto it. The desk ramp also reaches the top. Step to one side to leave room for a pursuing raptor's landing.

Use **Q + A/D** to sidestep a windup, **Q** to break free after a pounce, **1 / 2** to select a sidearm, **R** to reload, **Backspace** to reset the drill and **Esc → Return to Title** to leave. The drill has its own room and roster and does not advance mission progress.

## Regina character

Press **F5** and choose **New Game** or **Pack Training** to play as Regina. Her dark field uniform, red panels, S.O.R.T. patch and fitted pack are integrated into the shared ARCA player with the animation bake and prototype handgun; the existing TPS controller, camera and collision drive the new pistol trace from camera aim to muzzle impact. The base `player/player.tscn` remains the unchanged visible-robot reference. For the separate idle/walk/run experiment, open **`arca/character_locomotion_test.tscn`** and press **F6**; it still inherits the static `arca/character_test.tscn` and its inspection lighting, ruler and visual corrections.

**Current F5 locomotion status:** facing and low-hop physics have been corrected. Regina now keeps a camera-forward heading outside aim too, using W forward, S backward and A/D side steps. Her open-floor hop measures about **0.447 m / 0.60 s**. At a marked approach, movement input and **Space** can launch a longer hop onto a clear work surface. The two Quaternius UAL2 lateral walks pass the skinned sole-contact tests. The final F5 sweep covers gait and aim during side steps. The original robot keeps its old turn-to-travel policy and 5 m/s jump.

**Current weapon status:** Regina's vertical aim uses Quaternius pistol poses rebased against the human neutral pose. Sampled tests confirm the barrel pitches in the expected direction and remains forward at both camera limits. Both hands clear the slide and barrel in the sampled endpoint poses. The user accepted the vertical aim F5 result on 2026-11-22.

### Vertical aim F5 checklist

1. Press **F5**, stand away from cover, and hold right mouse. Sweep slowly from the upper camera limit to the lower limit and back. Check that Regina's pistol rises and falls with the view and stays forward at the ends.
2. Repeat while stepping left and right. Watch the right wrist and both hands for snaps or visible intersections with the slide or barrel.
3. Fire at high and low targets, then repeat near cover. Check that shots still follow the crosshair and that cover still blocks obstructed shots.

**F6 controls:** `1` idle, `2` walk, `3` run; `M` switches centered/root-travel playback and resets the lane; `Space` pauses/resumes; `R` restores centered idle; `V` cycles overview/front/side/back. The camera follows travel; the 12 m lane pauses at its end rather than teleporting.

Short **F6 checklist**:

1. Select all three clips. Check human scale against the ruler, -Z facing, and smooth loops/transitions.
2. Cycle views with `V`: inspect planted feet, knee bends, shoulders/hands and attached costume/holster. Some shoulder/costume clipping remains visible during the run; this is not a final character-art acceptance.
3. Press `M` and watch travel against the floor references; check no doubled motion or loop snap. Pause/resume, then reset with `R` while paused.

The source model remains 69 bones, nine materials, 17 textures, approximately 1.799 m tall in reference pose, and **zero authored clips**. The supplied original FBX also has no animation objects/takes. The F6 proof continues to use separately retargeted **Quaternius CC0** idle/walk/run clips and its own derived root-motion proxy. The F5 player uses a separate gameplay library combining those locomotion poses with Quaternius vertical pistol aim and lateral footwork, plus licensed TPS combat and jump poses. See [the Regina report](REGINA.md) for sources, mapping, validation and the remaining prototype/visual limits.

## Final demo playtest

The automated route verifies the connections and victory using ordinary movement. For first-run timing, camera readability, audio and FPS, follow the [full-route checklist](tasks/S1-12.md).
