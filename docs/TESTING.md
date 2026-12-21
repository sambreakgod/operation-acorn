# Oakwood verification

## Repeatable checks

From the repository root with the standard Godot 4.7.2 executable on PATH, run the following commands sequentially. Substitute the executable path if necessary.

```sh
godot --headless --import
godot --headless --fixed-fps 60 -s tests/living.gd -- --test-profile
godot --headless --fixed-fps 60 -s tests/wild.gd -- --test-profile
godot --headless --fixed-fps 60 -s tests/deep.gd -- --test-profile
godot --headless --fixed-fps 60 -s tests/wardrobe.gd -- --test-profile
godot --headless --fixed-fps 60 -s tests/suite.gd -- --test-profile
godot --headless --fixed-fps 60 -s tests/momentum.gd -- --test-profile
godot --headless --fixed-fps 60 -s tests/woodland.gd -- --test-profile
godot --headless --fixed-fps 60 -s tests/free_climb.gd -- --test-profile
godot --headless --fixed-fps 60 -s tests/routes.gd -- --test-profile
godot --headless --fixed-fps 60 -s tests/layout.gd -- --test-profile
```

The scripts require the test switch and write only to separate test filenames in the Godot user-data directory. They share an automation save. Run one at a time. Read the log for script errors as well as the exit code. A fixed time step makes physics checks reproducible without waiting for wall-clock time.

For real rendering, use a display with OpenGL support.

```sh
godot --audio-driver Dummy --resolution 960x540 --fixed-fps 60 -s tests/render.gd -- --test-profile
```

Add `--touch` after `--test-profile` to inspect the touch layout. Frames are saved under the printed user-data paths. The render harness moves the player and sets the clock for visual inspection. It is separate from gameplay assertions.

## Development run results

| Check | Observed |
|---|---|
| Import and startup | Godot 4.7.2 standard on Linux, clean import and headless launch |
| Rules and integration | 112 checks passed. Includes start page and lobby button navigation, character rotation, packed weapon preview, loadout review, quick play, initial wildlife density, patrol and night wave limits, weight, transfers, issued items, trade, negative amounts, claim guards, daily rollover, construction, settlement, save reload and invalid-primary recovery. |
| Playable scene | Boot and menu callbacks, physics movement, camera deltas, climb and leap, Great Oak automatic landing, inventory, firing all twelve weapons, shotgun reload, enemy detection, bite, projectile kill, treatment and Queen reward. |
| Extraction and repeat play | Normal-speed 30-second pickup with a scripted defender, results, second-raid death with pouch recovery and third-raid timeout. Accelerated run reached 1,800 seconds, with health replenished by the harness. Deadline ties and missed pickups also checked directly. |
| Momentum | Wall run, kick, sustained downslope motion, landing roll and branch steering on a test rig. Climb and jump between the actual Goldleaf trees near spawn. |
| Living woodland | Companion selection, older save defaults, gunfire response, showers and shelter. Enter and leave both cellars, trigger alarms, check rival tactics, extract plans, reload the save, craft all three guns and lose an unsecured plan. Queen plan injected for the crafting test. |
| Travel | With actors removed, movement crossed the hollow log, both tunnel axes and the elevated east branch. Interaction was available at all three beacons. |
| Touch and layout | Checks cover follow camera, aim lock, unwanted mouse events, sprint thresholds and cancelled movement. Four synthetic fingers moved, aimed, looked and fired. Release was independent. Direct menu buttons stayed in bounds on 960×540, 1024×768 and 1280×576 windows. This does not check every nested row or physical device. |
| Rendering | Godot compatibility renderer on Mesa llvmpipe. Inspected title, storage, HUD, field pack, map, bird and night views, with an additional Queen check. The initial scene measured about 2.53 million primitives. After distance detail and shadow changes the representative opening view measured about 0.54 million including extra passes. Counts vary with scene and camera. |

No desktop or mobile FPS target has been verified. The renderer was software-based and the test runner uses a fixed timestep. Sound synthesis ran with dummy playback disabled. No network behavior was tested.

## Before distribution

- Follow [the first patrol](FOR_SAM.md) using physical mouse and keyboard. Repeat the raid after fully restarting the game. Use the store, inspect prices, drag between columns, equip a second weapon, protect loot, die and verify the pouch.
- Play the full 30 minutes at normal speed with an untouched profile. Confirm visibility, dusk rewards, Queen behavior, final warning, death during pickup, escape, beacon failure, agency while healing and the lack of repeated rewards.
- Test several controller layouts and actual multi-touch, including cancelled touches, backgrounding, display cutouts and controller disconnection. Review menu focus and play the smallest supported screens in each orientation permitted by the project.
- Install matching export templates and required SDKs. Review the initial bundle identifiers and configure signing outside source control. Export and exercise Windows, macOS, Android and iOS builds on physical hardware. Collect CPU/GPU frame times, peak memory, battery cost and audio levels.
- Interrupt saves at each write and rename boundary using a disposable profile. Test unavailable storage, bad files, backups, migrations and different system clocks.

## Simultaneous phone movement and camera

Run after the web build, with Node.js and the Godot executable available. Use a writable path for the recording.

```sh
node tools/web/test-touch.cjs > build/thumbs.json
godot --headless --fixed-fps 60 -s tests/two_thumbs.gd -- --test-profile build/thumbs.json
```

The Node harness drives the production pointer adapter with a mock canvas. Godot replays its batches during a raid. Both finger orders must produce locomotion plus horizontal and vertical camera motion, independent release and cleanup after lost capture. On a phone, also check dragging from the right across buttons, moving while holding Fire, opening and closing the map, and switching apps mid-gesture.

## Oakwood expansion

Run `godot --headless -s tests/touch_layout.gd` after import. Seven checks cover finger ownership, overlap rejection, dragging, saving, reloading, anchoring and resetting. This harness uses its own throwaway configuration file. Also repeat the two-thumb recording above. Test the editor in the browser on devices with a notch, then relaunch the game and check the saved positions.

The 900 × 410 touch render on Mesa llvmpipe with shadows off measured 589 draws and 313,805 primitives at spawn before the actor and tree detail changes. The same view after those changes measured 405 draws and 224,165 primitives. Random dressing and actor motion affect the counts. These are single-frame observations within this development pass. The render harness also captures the layout editor and Signal Ridge.

## Treehouse deck

Run `godot --headless --fixed-fps 60 -s tests/deck.gd -- --test-profile` separately from the other tests. The 36 checks include simulated thumb movement, six station destinations, label bounds at three sizes, returning after rebuilding the hub, scoring hits and misses, a 30-second timeout, unchanged inventory and replay. The render harness captures the lobby, deck and practice separately. Physical phones and controllers still need testing.

## Parkour and workshop

Run these separately after import.

```sh
godot --headless --fixed-fps 60 -s tests/parkour.gd -- --test-profile
godot --headless --fixed-fps 60 -s tests/workshop.gd -- --test-profile
```

The eleven traversal checks cover two simulated runs and approach camera clearance using individual jumps and held jump, one XP award, wall kick and web restrictions. They isolate the course from enemies. The 42 workshop checks cover all weapon profiles, material costs, capacity, save rollback, crafting, fitting, death, pouch and extraction settlement, live projectile power, reload time and matching visible parts.

Run `godot --headless --fixed-fps 60 -s tests/combat.gd -- --test-profile` for dive collision, sliding, cover shots, recoil recovery, blast occlusion, friendly damage, snare triggers and grenade timing.

## Wardrobe

The 14 wardrobe checks passed on Godot 4.7.2, covering profile migration, invalid markings, locked outfits, preview cancellation, saving and restoring a look, raid appearance, weapons, armour and death. For manual testing, rotate a fully equipped scout in the wardrobe, change colours and cancel. Repeat with Save look, restart and deploy. Check the same colours appear in Oakwood.

### Simple mobile controls

Run `godot --headless --fixed-fps 60 -s tests/simple_touch.gd -- --test-profile`. This checks the default controls, expanding and collapsing while running, contextual actions, unavailable medicine, tapping the compass, automatic reload, switching modes and retaining custom positions. On a physical phone also check the reach of Fire and Jump, resume after switching apps and reload the browser to confirm the saved mode.

### Oak hatchet

Run `godot --headless --fixed-fps 60 -s tests/hatchet.gd -- --test-profile`. Check target priority, obstruction, the wind-up and hit, single and repeated swings, ammunition and returning to ranged weapons. On a phone, also approach an enemy with a gun equipped and tap Axe, then cycle to the hatchet and drag Chop while moving.

## Easy and Standard

Run `godot --headless --fixed-fps 60 -s tests/easy.gd -- --test-profile`. The test checks migration and the difficulty switch, automatic supplies and shotgun selection, damage and recovery, a manual beacon call, extraction and replay. It advances the clock near pickup. The main integration suite explicitly selects Standard to retain manual looting coverage. The artificial momentum platforms sit above the canopy to avoid overlapping scenery.

### Movement and input

Run `godot --headless --fixed-fps 60 -s tests/flow.gd -- --test-profile`. The 13 checks cover movement, gesture timing, cancellation, swipe speed, reversal, stopping, camera effects and a dive. Regenerate the Node recording before running the two-thumb test. It now includes pointer cancellation followed by a double tap with the stick held. The free-climb fixture uses Standard so its supply crate stays in place. The Easy test checks a jump near the crate and then ordinary collection. On a phone, test gesture comfort, accidental dives, precise aim and performance around the canopy.

### Short raids and events

Run `godot --headless --fixed-fps 60 -s tests/quick.gd -- --test-profile`. The test advances the clock at milestones and checks both deliveries, hunting, the leaf glider, cover blocking automatic fire, magazine state after a switch, sprint mantling, the Queen and extraction credit. It uses a separate test profile. Run the main suite for the original 30-minute schedule. For the manual pass, play ten uninterrupted minutes, watch the drop from different approaches, check marker removal after a rival takes the crate and test optional controls on a phone.

### Field packs

Run `godot --headless --fixed-fps 60 -s tests/backpacks.gd -- --test-profile` after import. All 13 checks passed on Godot 4.7.2. Coverage includes competing crates, a full bag, exact leftovers, a retry after freeing space, deliberate drops, manual recovery, flying enemy loot, extraction persistence and protection against removing a needed pack. The quick raid test also checks that the first bird delivery contains the upgrade.

Inspected the pickup message and worn pack row at 900 × 410 with touch controls enabled on Linux. Physical Android and iOS devices still need testing.

### Aim down sights

Run `godot --headless --fixed-fps 60 -s tests/sights.gd -- --test-profile` after import. All 26 checks passed on Godot 4.7.2. These cover eye position, camera restoration in three views, every ranged weapon, moving and looking with a fitted sight, projectile direction, reload, melee and death. The touch replay passed with both finger orders. Inspected slingshot, bow, rifle, precision scope and fitted sight renders at 900 × 410 on Linux. Physical phones and controllers still need hands-on testing.

### Combat, movement and loot

Run `godot --headless --fixed-fps 60 -s tests/raid_polish.gd -- --test-profile` after import. This Standard raid fixture tests weapon previews, automatic ammo pickup, weight limits, wearable gear, quick swap by touch, recoil and flare lifetime, discarded ammo, sprinting into a slide jump, rival reload cover, interrupted healing, medical consumption and retreat. All 15 checks passed.

On Linux with Godot 4.7.2, 320 checks passed across raid_polish, combat, easy, quick, backpacks, sights, momentum, parkour, free_climb, flow, hatchet, woodland, simple_touch and suite. The web touch replay also passed its three checks. Inspected the starting case, loot prompt, swap control and aimed shotgun shot at 900 × 410. Automated runs use dummy audio. Sound balance, physical devices, gamepads and rival behaviour over long sessions need playtesting.

### Oakwood Alive

Run these after import with a separate test profile.

```sh
godot --headless --fixed-fps 60 -s tests/alive.gd -- --test-profile
godot --headless --fixed-fps 60 -s tests/routes.gd -- --test-profile
```

The 26 Alive checks cover population, centipede body hits, patrol destinations, vault loot, weather transitions, shelter, disabling flashes, warning expiry, swarm size, hornet darts, mantis lunges, both legendary effects, a delivery, the crowned hunt, pickup and persistence. Clock jumps and isolated actors exercise these systems without waiting through a full raid. The route test walks the decks, both bridges, both tunnel portals, the side armoury and four existing paths. It also checks all three beacons.

On Godot 4.7.2 for Linux, 401 checks passed across alive, quick, woodland, hatchet, workshop, wardrobe, suite, combat, easy, raid_polish, parkour, momentum, free_climb, sights, backpacks, flow and simple_touch. The route test had zero failures. The exported web build passed the three touch replay checks. Inspected 900 × 410 renders of the village, tunnel, storm, map and pickup. Physical phones, audio playback, device performance and full-length encounter balance remain unverified.

## Gear Room and woodland arsenal

```sh
godot --headless --fixed-fps 60 -s tests/arsenal.gd -- --test-profile
```

The 25 arsenal checks exercise lobby and results navigation, filtering, item transfers, shared ammo, load-bearing packs, failed writes, restoring storage, merchant prices, raid isolation, touch fitting, armour depletion, free throws, detonation and extraction.

On Linux with Godot 4.7.2, 559 checks passed across arsenal, deck, suite, flow, workshop, quick, combat, sights, raid_polish, wardrobe, woodland, simple_touch, easy, alive, backpacks, hatchet, parkour, momentum, free_climb and touch_layout. The separate route test returned zero failures. The web export completed and all three touch replay checks passed. Inspected 900 × 410 renders of the lobby, deck, Gear Room, weapon previews, blueprints, raid and aiming. Physical phones, controller paddles and mobile performance remain unverified.

## Three levels of Oakwood

```sh
godot --headless --fixed-fps 60 -s tests/levels.gd -- --test-profile
```

All 102 checks passed on Godot 4.7.2 for Linux. Tests include choosing the treetop start via Deploy, starting underground, moving the opening crate, all twelve lift round trips, map selection by touch, a capsule clearance and floor probe every metre along the 22 route centre lines, one-time guardians, treasure access and underground shelter. The probes test geometry independently of movement AI.

The existing suite, alive, quick, flow, parkour, woodland, arsenal, simple_touch and routes runs passed. All three web touch replays passed. Inspected 900 × 410 renders of deployment and all three play areas and maps. Physical phone performance, extended combat balance and travel along every bridge edge are unverified.

Run `godot --headless --fixed-fps 60 -s tests/swipe.gd -- --test-profile` to check menu scrolling. The 11 checks pass synthetic pointer events through the viewport and cover vertical movement, direction lock, momentum, braking, competing touches, cancellation, taps, offset restoration, horizontal transfers, mouse dragging and safe scrolling over trade and drop controls. Physical touch feel remains unverified.

## Camera clearance

Run `godot --headless --fixed-fps 60 -s tests/clear_view.gd -- --test-profile`. The 114 checks cover orbit clearance at the Great Oak, underground rails and Sky Landing, both shoulders, all camera distances, initial overlaps, return from cover, aiming and shot obstruction. The test checks collision and material settings. The paired images below are separate 900 × 410 Godot renders on Linux.

| Position | Before | After |
|---|---|---|
| Great Oak, facing away from the trunk | ![Bark occlusion](images/root-before.png) | ![Cleared forest view](images/root-after.png) |
| Underground, back against the stone | ![Wall occlusion](images/wall-before.png) | ![View across the rails](images/wall-after.png) |

For a phone check, back up against a trunk and rotate through both shoulders. The view should move in and return smoothly as you turn. At very close range the character hides to keep the crosshair clear. Check the ground beneath your feet and aim directly into the trunk to confirm that solid cover remains visible. Repeat beside a tunnel pillar and under a bridge. Device-specific rendering and performance still need verification.

## Guardian hunt regression

The deep suite visits each landmark, damages and defeats each guardian, checks duplicate hits, inspects the drop model and simulates a full bag before pickup. It banks a set including a secured treasure and tries to reuse the saved set. It also checks a protected rail, walking vault, tap climb and sights with auto-fire disabled and with cover.

On a phone, try walking into a low crate with open ground beyond it, then approach a lift railing. Only the crate should trigger an automatic vault. Check slow aim corrections against a guardian, then swipe quickly to turn away. Check that the health bar disappears behind solid cover and that the three map cards remain readable in landscape.

## Wild hunt

The wild suite uses an isolated profile. It tests a swing on the actual Sky Landing bridge, then moves the player to an isolated platform for repeatable combat. It checks 31 conditions including the automatic launch and landing, axe and sling damage, single crate rewards, grenade destruction, flanking, retreat, telegraphs, cover blocking all three miniboss specials, exclusive loot and the Thorncaster's snare.

For a manual pass, approach the treetop loop from both directions and turn the camera mid-swing. Test an early release and a hands-off launch. Try the contextual Slide button while sprinting on a phone. Head to the floor for the hunt, move out of the warning ring, then extract with the weapon and pack it again.

## Living Woodland

The living suite checks 29 conditions with a dedicated profile. Tests cover save migration, invalid locker contents, coin limits, persistence, write failure, gear loss, extra delivery scheduling, convoy movement, armour, windfall warning and damage, the underground wave, extraction defence and mobile cover recovery. The woodland alarm test counts new responders individually because the time jump can also start a convoy.

For manual verification, open the lockers at phone width, swap kits and change trim. Visit the deck and inspect the rack. Run both a floor raid and a tunnel raid. Check the gold flag, shell break, dodge countdown, event sounds and the eagle pickup on a physical phone.

## Woodland Survival

Run after a Godot 4.7.2 import from the project root.

```sh
godot --headless --fixed-fps 60 -s tests/survival.gd -- --test-profile
godot --headless --fixed-fps 60 -s tests/predators.gd -- --test-profile
godot --audio-driver Dummy --resolution 900x410 --fixed-fps 60 -s tests/mobile_sample.gd -- --test-profile --touch
```

The first two scripts cover loot selection and capacity, pickup distances, sound loading, ledge catches, sprint jumps, predator placement, cover, warnings, hits and drops. The third needs a display. It samples the south approach at 70% resolution with shadows off.

One Mesa llvmpipe virtual-display comparison before and after the audio and environment changes, before adding predators, measured main scene creation at 874 / 289 ms, deployment at 882 / 762 ms, draw calls at 435 / 423 and primitives at 335,521 / 305,877. Timings vary with host load. The compressed sound bank adds about 1.2 MB to the web download. Check stereo positioning, touch comfort, battery use and sustained frame rate on physical devices separately.

## Wild Frontier

Run `godot --headless --fixed-fps 60 -s tests/frontier.gd -- --test-profile` after import. The fixture uses a raised platform for deterministic hook, sight, awareness and weather checks. It also covers automatic burst reset and reload animation timing. For a manual check, aim up the Great Oak from its south side and steer sideways during the pull. Check that the rope stays visible and Jump becomes Let go. Test hiding near the south entrance with a red-berry bush. Physical phone touch ergonomics and sustained performance still need device testing.

## Into the Wild

After import, run `godot --headless --fixed-fps 60 -s tests/into.gd -- --test-profile`. The 33 checks cover fox patrol, both key and door pairs, movement through doors, inspection and single transfers, village calls, a missed pickup, saved loot, construction, a second deployment, dusk rewards and a failed raid. The fixture moves to each interaction point and advances the bird clock directly. Verify continuous routes and physical device controls separately.

## Oakwood visuals

Run `godot --headless --fixed-fps 60 -s tests/visuals.gd -- --test-profile` for the visual regression checks. Also inspect the rendered game. Approach the pond, turn to check the reflected treeline, then run into the shallows and stop. Check that the ripples fade. Compare dusk and daylight. Extract near cover with reduced motion both on and off and check that the bird and squirrel remain visible.

On a Linux virtual display using Mesa llvmpipe at 960 × 480 and 70% render scale, the south approach went from 417 draws and 324,588 primitives to 435 draws and 347,336 primitives. These counts describe one view. Phone frame times still need device testing.
