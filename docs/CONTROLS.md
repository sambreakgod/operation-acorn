# Field controls

| Action | Keyboard or mouse | Gamepad |
|---|---|---|
| Move, look | WASD, mouse | Left and right sticks |
| Shoot, aim | Left and right mouse | Right and left triggers |
| Sprint, crouch | Hold Shift, Ctrl | Hold left or right stick button |
| Jump, climb | Space, hold forward + Space at a surface | A, forward + A |
| Leap, release | Jump again, crouch | A, right stick button |
| Dodge | Alt with direction | B |
| Reload | R | Y |
| Loot or call bird | E | X |
| Melee | F | Left shoulder |
| Switch weapon | 1–3 or V to cycle all | Right shoulder |
| Quick weapon swap | X | Third paddle if available |
| Swap shoulder | Q | D-pad right |
| Medical quick use | H | D-pad up |
| Fit bark plate | Z or Pack → Fit | Fourth paddle if available |
| Throw acorn grenade | B | First paddle if available |
| Throw decoy | G with a decoy | D-pad down |
| Pack, map | Tab, M | Back, D-pad left |
| Pause | Esc | Start |
| Debug clock | F8 or T in a debug build | — |

The flying squirrel glides while jump is held on descent. Hold Jump and move into solid scenery to grip. Push up to climb and pull onto a clear ledge, sideways to shimmy or back to descend. Centre the stick to hang. Orbit the camera while holding on. Tap Jump again to leap away or crouch to drop before stamina runs out. Look for mossy limbs with tiny orange mushrooms to cross between trees.

**Simple controls** are the default on phones. Turn your phone sideways. Push the left stick to move and swipe the right side to look. Push past the arrows to sprint. Drag the gold trigger to shoot and steer. Empty weapons reload automatically if you have spare rounds. Push forward to vault low obstacles automatically. Tap Jump as you reach a tree and keep pushing forward to climb and tap Drop to let go.

Tap the minimap for the full map. Tap your weapon to switch. Use appears by beacons and loot that needs manual interaction. Both touch layouts and gamepads slow fine movements while aiming over an enemy. Near misses receive a slight correction towards visible enemies within 48 metres. Fast turns remain unrestricted. Set Assist to 0 to disable both effects. Auto-fire is a separate setting. Directional hit indicators follow your view as you turn. Tap **More** for camera distance, crouch, dive, manual reload and equipment. Tap **Less** to tuck these away. In Pause, tap **Controls • Simple** to switch to Full. Both modes share saved button positions.

![Simple mobile controls in Oakwood](images/simple.png)

**Relaxed solo** is on by default for touch devices. In solo Extraction and Last Team Standing Solo, small thumb movements steer more gently and a shorter push reaches a full run. Fast swipes still turn at full speed. Shots kick less and near misses get more help on visible targets. Set **Assist** to 0 to disable target correction and aim slowdown, or turn off **Settings → Relaxed solo** for the original handling and difficulty on your next match.

**Full touch layout** uses the left stick or a floating movement origin. Push beyond the ring towards the arrows to sprint. The camera turns behind your direction of travel. Aiming, firing or swiping gives manual steering until you release the stick. Swipe open space on the right to look. Tap Aim to look down the sights and tap Exit to return to third person, or hold Aim and release it. Hold the gold trigger to fire and drag it to track targets. Tap NEXT to cycle weapons. Tap SWAP to draw the weapon shown. SIDE changes shoulder. Duck toggles crouch and releases a climb. Jump again to leap from a grip. Tap Use or the interaction prompt to loot or call a bird. Tap + HP to treat injuries. The pause button opens a touch guide. Adjust sensitivity and assistance under Settings. Launch with `godot -- --touch` to inspect the overlay on desktop.

**Settings** control volume, look sensitivity, gamepad and touch aim assistance, roll shake, shadows, 3D resolution and the frame cap. Menus use the platform's default UI navigation. Gamepad focus and physical phone layouts still require device testing.

The map, pack and pause menu suspend the offline simulation. Click or tap to close the map. In the pack, tapping an eligible item moves one unit into an empty secure slot. At home, ammunition moves in bundles, other items one at a time. Drag onto an item in the opposite list as an alternative to tapping.

## Personalise your phone controls

During a raid, tap **Ⅱ → Edit touch layout**. Drag one control at a time. The editor shows even the conditional buttons for a lure and nearby loot. Keep the stick on the left, leave room around the crosshair and avoid overlapping controls. Tap **Save** to keep your changes on this device, then **Resume**. **Reset** previews the default layout. Save to keep it or cancel to discard the edits. A layout that no longer fits a resized screen falls back to the defaults.

Hold the stick to run and swipe with a second thumb to look. Long swipes move the floating stick origin so you can reverse with less thumb travel. Passing through the centre without lifting keeps your manual camera control. Either finger can touch first. Dragging on the trigger also aims while firing. Releasing the movement stick and pushing again restores automatic camera follow.

## Treehouse deck

Use **Walk deck** from the lobby. Move with WASD, the left stick or the touch joystick. Press E or the controller's west face button on a station mat. Tapping or clicking a station sends your squirrel there automatically. Steering cancels the route. Escape or Start returns from a station, leaves practice or closes the deck.

In Practice, click or tap the moving target. A controller uses the left stick to aim and the west face button to shoot. The score counts hits and shots for 30 seconds. The range uses its own targets and unlimited practice ammunition.

## Parkour

Sprint into low cover to vault when there is headroom. On a phone, push past the stick's sprint arrows. Jump towards a wall and tap Jump again while airborne facing it to kick away. You get one wall kick before landing. Holding Jump against a wall still climbs it.

Follow the pink line on the map from the mint flags by the starting supply case towards the Fallen Log. On this route, tap Jump for each platform or hold it after the hurdle to link jumps. You control sideways steering. Release forward to cancel the forward assist.

## Traversal in Oakwood

- Sprint along a branch to steady your line. Steer sharply to leave it. Point at a nearby branch and jump for landing assistance. Pull back, steer sharply sideways or crouch to cancel assistance.
- Sprint parallel to a wall and jump close to it. Keep sprinting to run along its side. Tap Jump again to push away. Holding Jump directly into a wall grips it.
- Move downhill and crouch to slide. On touch, tap Duck again to stand up. Keep moving through a long drop to roll on landing. Airborne movement preserves some takeoff momentum but allows steering; wall kicks cannot be instantly reversed. You stay crouched if part of a branch or roof obstructs standing height.
- Find a red **!** on the map and enter from the south. Opening the lockbox calls guards. Extract the plan in your pack to craft weapons. It cannot go into the pouch.

## Compass and camera

Tap **More → View** in Simple mode, tap **View** in Full mode or press **C** to cycle through Standard, Close and Wide. Controllers with a Misc1 button can use it as well. All three views switch to the same first-person sights when you aim. The camera moves inward near obstacles and returns to your chosen distance in open space. Your selection saves with your profile when the raid ends. In Last Team Standing, the eagle-drop camera also avoids scenery; looking or aiming takes you straight back to your normal view.

The minimap turns with the camera. The arrow points ahead, gold N marks north, green circles show trunks, gold dots mark landmarks and red exclamation marks show alarm lockboxes. Mint diamonds point to extraction beacons, including those beyond the edge of the map. Once a bird is called, only the active beacon remains. Use **MAP** or **M** to see all of Oakwood.

| Close | Wide |
|---|---|
| ![Close view](images/close.png) | ![Wide view](images/wide.png) |

## Combat

- Press Alt or tap Dive to launch in your movement direction. Dive costs 23 stamina and briefly lowers your hitbox. You can still take damage.
- Sprint and crouch (Shift + Ctrl or push the stick past the arrows and tap Duck) to slide. Firing works during the slide. Stand up to reset.
- Crouch against low logs, then aim to peek and steady your weapon. Release aim to duck. Your head is exposed during a peek. Short bursts let the reticle settle.
- B or **More → acorn icon** throws a bouncing acorn grenade. Aim higher for distance. It detonates on enemy contact or after 1.65 seconds. Hard cover shields against blast damage. Stay outside the 5.2 m blast.
- T or Trap places a root snare at your feet. It arms in just over half a second and catches one ground enemy. The Queen breaks free early.
- Quick heal (H or D-pad up) previews the selected item and expected HP gain on the touch button. Antidote takes priority for venom or webs. At 55 or more missing HP, the shortcut prefers a medkit. Otherwise it uses issued dressings before packed bandages. If recovery makes treatment unnecessary before it finishes, you keep the item. Choose a specific item from the bag to override this.
- Tap **Fit** beside health to add a bark plate. Fitting takes 1.15 seconds and adds 25 armour, up to 75.
- Each raid issues two grenades and one snare. You spend issued grenades before packed grenades. These are separate from the tradeable decoy. Controllers with extra paddles can use paddles 1 and 2.

### Oak hatchet

Quick chop with **F**, left shoulder or **Axe**. In Simple mode the button appears with a target in reach and is also available under More. The squirrel switches back after swinging. To wield the hatchet continuously, cycle past the last ranged weapon with **V**, right shoulder or **NEXT**. Hold Fire to chop and turn to track enemies. The closest enemy ahead within 2.4 units takes the hit if there is a clear path when the blade lands. Swings require no ammunition.

![Oak hatchet equipped in Simple mode](images/hatchet.png)

### Sprint, steer and dive

![Sprinting in Oakwood](images/sprint.png)

- Push to the edge of the stick to sprint. The arc shows steering direction and turns mint when sprinting. Pull back to retreat without turning around.
- While moving, double-tap nearby points on open space in the right half of the screen to dive. Release Aim and Fire first. **More → Dive**, **Alt** and gamepad **B** still work.
- Sprint and crouch to slide. Steer gradually during the slide. A dive pressed just before touching down can start on landing.
- Slow thumb swipes give fine control. Quick swipes turn faster. On a controller, ease the right stick away from centre for fine aim.
- Turn **Shake** off to disable sprint field-of-view changes and the small landing dip. Aiming keeps its own zoom.
- The circle around the crosshair tracks healing, reloading and hatchet swings. Easy mode waits for you to land before picking up supplies.

### Quick Raid and combat options

Choose the raid length above Play Oakwood or on the Deploy screen. Sprint into chest-high ledges to mantle when there is space on top. In Quick Raid, hold Jump during a high fall for leaf wings. Flying squirrels can glide in either mode and descend more slowly. Gliding costs stamina.

In Settings, Auto sprint activates on strong forward input. Auto fire requires aiming at the same visible enemy for 0.14 seconds. It checks the muzzle and camera, excludes explosive weapons and uses regular ammunition. Both switches default to off. Switching weapons interrupts a reload without filling the magazine. For precise shots, aim from a standstill and allow the crosshair to settle.

**Quick swap** draws the newly collected ranged weapon or the previous one. With two guns available, tap the left side of the ammo panel or the green **SWAP** label. When the current weapon jams or has no ammunition left, **SWAP** offers a loaded backup first, then a weapon with spare rounds, then the hatchet. After collecting ammo with the hatchet equipped, use **SWAP** to return to a working ranged weapon. **NEXT** on the right always cycles through the full loadout. **SIDE** switches camera shoulder.

**Slide jump** carries your forward speed when jumping during a slide. You need stamina, a clear space overhead and contact with the ground. Release movement on a wall to stop climbing immediately.

### Oakwood levels

Use **E**, **X** on a controller or the touch **Use** button at a lift. Gold goes up, blue goes down and green returns to the forest floor. With the map open, tap the three level tabs or press **1**, **2** or **3**. Changing the displayed map leaves your squirrel in place.

### Gear scrolling

Swipe vertically anywhere in a gear list, even over a button. A flick coasts to a stop. Tap once to stop a moving list, then tap an item to use it. Start a sideways drag to move an item between the two columns in the Gear Room or field pack. Trading requires a tap or click. On desktop, use the wheel, scrollbar or a vertical left drag.

## Swing and slide

Run along a treetop bridge under a golden loop and press Jump once. On touch the button changes to **Swing**. Let the vine launch you automatically or press Jump again for an early release. Keep steering after the launch.

Tap Crouch while sprinting to slide. Simple touch shows **Slide** during a grounded sprint with enough stamina. Steer to bank or jump to exit if the ceiling is clear. When airborne beside a climbable wall, tap Jump to kick sideways without turning the camera.

Approach a red X and use the hatchet, shoot the boards or throw an acorn grenade. Only the smaller marked crates drop loot.

## Take cover

In Simple touch mode, face a low barrier and tap **Cover** when it appears. Aim to rise over the edge and release aim to duck again. Tap **Stand** to leave cover. On desktop hold Ctrl by the barrier and use right click to peek. Stay still while aiming for roughly 0.37 seconds to steady your weapon. Getting hit interrupts the bonus.

## Ledge catches and loot

Sprint before jumping for a longer leap outside the training course. Keep pushing towards a clear climbable lip on descent to catch it automatically. Pull back to brake a slide.

Select **Bag → Search nearby** within 3.2 metres of accessible loot. Tap a row to take as much of that item as fits, or choose **Take all that fits**. Rows show total stack weight and the quantity you can carry. After searching, automatic pickup stays off for that bag until you move away. Easy collects ordinary enemy salvage within 1.6 metres. Backpack upgrades still get priority at full range.

## Wild Frontier

| Action | Keyboard and mouse | Phone | Controller |
| --- | --- | --- | --- |
| Grapple | Aim high with right mouse, press Space | Aim high, tap Hook | Left trigger + A |
| Steer and release | WASD, Space | Left stick, Let go | Left stick, A |
| Hide in red berries | Hold Ctrl | Stop and tap Duck | Hold right stick down |
| Silent strike | F from behind | Tap Silent | Left shoulder |

Aim with a ranged weapon at a clear climbable surface within 24 metres. A gold ring means the hook is ready. Normal jumping still works without the ring. Grappling costs 18 stamina and is disabled during the timed Canopy Run. The seven fixed swing loops still work with Jump alone.

## Village raids

Open the forest floor map with M or tap the minimap. **K** marks a raid-only key. **V** marks the matching door once you hold that key. Use E, the controller's X button or the touch Use button at both. A gold ring highlights the village with bonus loot. Even after the countdown you can still unlock the room.

In **Bag → Search nearby**, quick pickup takes a stack on tap. Choose **Inspect items** to browse without picking anything up. The yellow Take button collects the displayed quantity. Close the bag to leave the rest where it is.


## Mobile performance

Resolution and Shadows set your preferred maximum quality. On phones and web, sustained slow frames lower 3D resolution, density of decorative vegetation, dust, rain and fallen leaves, and the pond reflection budget. The lighter woodland shader retains trails, tree colours and camera clearance. Quality gradually restores after several stable frame windows. Saved settings are unchanged. The FPS setting still chooses 30 or 60, and field physics, combat, AI, pickups, and the HUD remain at their original rate and scale. Temporary reductions reset when entering another match or changing Settings.
