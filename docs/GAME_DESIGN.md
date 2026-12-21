# Operation Acorn · Oakwood

BreakGod Studios is building a woodland extraction shooter. This milestone is a solo, locally simulated PvE game. One player and three armed rival scavengers deploy at separated fixed perimeter positions. The player starts in the south. The camera, compass and distance indicators use metres.

## Quick Raid

Both raid lengths use the same stash, difficulty options and 30-second extraction. Full is the initial selection. Quick runs for 600 simulation seconds. Dusk starts at 7:00, the Queen arrives at 7:30, darkness falls at 8:30, the warning sounds at 9:00 and the last call is at 9:30. The sky timeline scales independently of physics, projectile travel, weather and status effects.

Both lengths schedule a supply bird after 14 seconds and a second at 54% elapsed. The bird releases a parachute after five seconds. The parcel lands seven seconds later. Rivals can loot it too. At 23% elapsed, a crowned stag, spider or hornet carrying amber, batteries, acorns and a Quick loader appears. Events wait for open terrain and avoid new spawns during extraction or after dusk.

![Live event markers on the full map](images/quick-map.png)

## Full raid rules

| Elapsed | Remaining | Event |
|---|---|---|
| 00:00 | 30:00 | Day patrols, daylight loot and open beacons |
| 24:00 | 06:00 | Dusk, improved caches, sky and audio transition |
| 25:00 | 05:00 | Queen in the northern hollow |
| 27:00 | 03:00 | Dark, more mosquitoes, greater insect detection range |
| 29:00 | 01:00 | Final warning |
| 29:30 | 00:30 | Last legal call at this instant |
| 30:00 | 00:00 | Settle any on-time pickup, then fail remaining raids |

A single active call lasts 30 seconds. It alerts nearby enemies and can attract one additional ant if the area is empty. Leaving the four-metre ring temporarily is allowed. Death wins a tie with pickup. A missed pickup clears the reservation. When there is time for another flight the beacon becomes available again. Successful recovery requires a living operator inside the ring. Visibility and lighting change over elapsed simulation time. The debug clock scales raid deadlines and bird arrival independently of movement and combat.

## Field guide

![Tactical map of Oakwood](images/map.png)

| Landmark | Opportunity |
|---|---|
| Great Oak | Climb either marked side. There are two cache platforms and an east branch crossing. |
| Ant Colony | Four sloping entrances meet underground. Look for lamps and defend against groups. |
| Abandoned Outpost | Climb barricades and collect weapons, shells and armour. |
| Pond | Search the western shore. Watch for diving dragonflies. |
| Scrap Heap | Salvage batteries, sights, caps and scrap from discarded cells. |
| Mushroom Grove | Stock up on medicine. Spiders web targets at close range. |
| Fallen Log | Use the hollow north–south passage for cover. |
| Queen’s Hollow | Visit at dusk for rare loot or stay for the Queen’s weapons and jelly. |
| Signal Ridge | Head northeast past Merlin for a guarded radio mast with optics and rifle supplies. |
| Field Hospital | Search the southwest tent for a pack, antidote or medical kit. Beware of webs. |

Oakwood starts with 14 insects and three rivals. Every four minutes, up to two patrols can return to unoccupied sites away from the player, up to 19 active opponents. Darkness adds at most three mosquitoes. The Queen summons one ant at a time. Extraction only calls an extra ant when no opponent is within 18 metres. The overall limit is 25 active opponents.

Loot rolls vary by location. Insects patrol, investigate sound, check lines of sight, pursue targets and return to territory. Rivals search cases, fire finite ammunition, seek shelter when hurt, heal and head for beacons. Rival escape uses a local timer. The Queen telegraphs a charge and a ground shockwave and summons ants more often at low health. The shockwave hits grounded targets in range with a clear path.

## Equipment and progression

The default operator has 100 health. A carried helmet and vest absorb part of incoming damage. Bleeding and venom drain health, webs slow movement and exhaustion temporarily blocks sprinting and climbing. Medical treatment takes time. Track carried mass as it increases exertion and reduces pace. Red climbs quickly, Grey carries more, Black is quieter, Flying glides and Fox has stronger melee. Unlock the latter three by extracting and paying earned currency.

Weapons are defined in `data/catalog.gd`. Stone, arrow, pellet and firearm projectiles travel in simulated time. Arrows and acorn caps drop. Caps and energy weapons have area damage with cover checks. The precision rifle has stronger zoom. Ammunition in the magazine counts towards total inventory until fired. Durability is scoped to the raid. Automatic equipment effects are keyed by item type. The pack adds eighteen kilograms of capacity and sights reduce spread.

A new profile has 110 acorns and a pistol, seeds and a medical kit in storage. Choose the items to risk. The free kit cannot be stashed, sold or secured. Each secure slot protects one eligible unit. Old Nut sells permanent slot increases up to six. Three stored scrap craft a sight. Four headquarters improvements consume stored resources and acorns. The medical room adds a dressing, the armoury increases case ammunition, the perch rewards safe returns and the trophy room increases Queen XP.

Each 100 lifetime XP grants one point. Combat, Mobility, Survival and Scavenging each cap at five ranks. Permanent contracts use lifetime counts. Daily and weekly contracts use local UTC windows and store the baseline and paid flag. These are offline rewards with no server validation.

## Code and ownership

- `scripts/main.gd` owns scene transitions, settings, pause and input routing.
- `scripts/game/controls.gd` produces a command dictionary per physics tick. The player motor and camera consume it in `scout.gd`.
- `raid.gd` owns actor lifetimes, pooled projectile visuals, collision sweeps, supply and extraction. `raid_clock.gd` owns timing and result precedence.
- `profile.gd` owns stack transfers, economy and settlement. Deployment commits removal of the kit before spawning. A guard prevents repeated settlement. The v1 JSON file is written to a temporary path and checked before rotation. Load order is primary, temporary, backup.
- `scripts/world`, `scripts/art` and `scenes` construct Oakwood and its inhabitants. Menus and the HUD are in `scripts/ui`. `data` holds weapon, species, item, merchant and enemy tuning.

All authority is local. Presentation and simulation still share the scene tree and physics objects. Online authority, serialization, server validation and reconciliation require further engineering.

## Canopy Run and workshop

The timed route is part of the live raid. Land on all four platforms in order within 45 seconds to set a time. Retry from the flags. The fastest time lasts for the current raid and the 25 XP reward pays once per raid. The case above the Fallen Log holds three scrap, a cap and 20 acorns. It follows ordinary loot and extraction rules.

Workshop recipes use stored resources. Fitting a part moves it to the raid kit. Each part type benefits all carried weapons once, regardless of quantity. Moving the last copy to the pouch or dropping it removes its effect. The preview compares hip-fire stats at the current Combat rank, with damage shown per projectile before range and hit location modifiers.

| Part | Materials | Effect |
|---|---|---|
| Sight | 3 scrap | 30% less spread |
| Grip | 2 scrap and 1 cap | 25% less recoil |
| Quick loader | 1 battery and 2 scrap | 20% shorter reload |
| Moss wrap | 1 bandage and 1 scrap | 35% smaller AI hearing radius for shots |
| Royal resin | 1 royal jelly and 1 amber | 12% more damage |

## Living Oakwood

Goldleaf teaches a branch jump near the south approach. A predicted gravity arc helps the squirrel line up a reachable branch while regular collision sweeps still control movement. Sprinting follows a limb until the player steers away. A wall run lasts up to 0.72 seconds per jump. Sliding needs a downhill slope. A hard landing with movement input triggers a short roll.

Rabbits, hedgehogs, frogs and robins roam locally, flee from nearby shots and do not count towards the hostile population. Choosing a deck companion is cosmetic. The weather cycles through showers and mist with a variable start offset. Cover overhead suppresses rain and muffles its sound. Time-of-day milestones and extraction deadlines continue through all weather.

The red map markers indicate alarmed cellars under Honeybell and Clover End. Each alarm alerts nearby enemies once and sends up to two guards within the AI cap. Rivals can take plans and attempt to escape. They check firing lanes, flank, reload from limited supplies and need thirty uninterrupted seconds at a beacon to escape. The player's pickup uses a separate clock and a short orbiting camera shot after settlement.

| Reusable plan | Source | Materials per weapon |
|---|---|---|
| Briar carbine | Honeybell lockbox | 2 bark plates, 12 seeds, 2 acorn caps |
| Yew longrifle | Clover End lockbox | 3 bark plates, 1 amber |
| Mooncap cannon | Ant Queen | 10 sap cells, 1 royal jelly, 1 amber |

Plans cannot be secured in the pouch. Keep at least one copy in storage for future builds. Each craft consumes materials and adds one weapon to storage.

## Difficulty

Easy is the default, including for older saves. Standard preserves the original raid rules. Both use the same inventory and progression and support either clock. Easy automatically collects ordinary caches within reach, respects pack capacity and leaves alarm lockboxes and bird calls manual. The opening cache equips its shotgun for slingshot users. Markers show direction and distance, without calculating paths around obstacles.

Easy halves direct incoming damage and reduces continuous stamina drain and recoil by 45%. After five seconds without a hit, health returns at six points per second while free of bleeding and venom. Empty guns reload with available ammunition. The wider aim assist cone also supports mouse players and respects Assist set to zero. A bird call draws enemies within 18 metres and spawns no extra attacker.

## Oakwood Alive

Lantern Row occupies the eastern ridge inside the existing perimeter. Three elevated decks link along the north–south axis, with a ramp at the south end and climbable supports. A through tunnel descends to the Glow Vault below ground. The centipede patrols the tunnel and accelerates below 45% health. Its segmented tail receives projectile hits. The opening population remains 14 insects and three rival scouts.

Wasps charge and peel away after stinging. Hornets circle and telegraph a ranged attack. Mantises wind up for a short lunge. Between 46 and 72 seconds the game looks for a clear site for a swarm. After five seconds the insects investigate the last position recorded at the warning. Leaving the area or calling a bird can prevent the encounter. Spawns respect the night population budget.

The second supply delivery contains one random legendary weapon. Golden Nutcracker rounds jump to one other visible enemy within seven metres for 52% of original power. The energy cannon interrupts charges and snares enemies within 5.4 metres for 1.65 seconds, reduced to 0.48 seconds on the Queen. Loot glows purple or gold for epic and legendary weapon previews.

Rain intensifies into gusts, lightning and delayed thunder, then gives way to low drifting mist. Shake controls the lightning flash. Overhead shelter blocks local precipitation. The 30-second extraction check and settlement remain authoritative for the offline simulation. The bird closes its talons around the reinforced sling during the following cinematic.

## Gear Room and woodland equipment

The Gear Room uses the existing stash and raid kit. It stages each transfer, validates the final carry weight, and restores both original lists if saving fails. Store all returns the entire kit in one transaction. Add ammo sums two magazines per weapon type, subtracts matching rounds already packed and respects available stock and weight. The weapon and ammunition identifiers remain compatible with older saves.

A bark plate takes 1.15 seconds to fit and grants 25 temporary armour. The limit is 75 bark armour on top of the helmet and vest. Armour absorbs 60% of incoming damage while available, consuming bark first. Players can fit another plate when at least 25 points are missing. Each raid grants two free acorn grenades. Paid or looted extras in the field pack are spent only after those two. Unused tradeable items follow normal pouch and extraction rules.

## Oakwood levels

The raid owns one timer, inventory and forest. Forest floor, Treetops and Underground are selectable starting points. Each extra level has nine hubs, eleven connections and six return lifts. The graph in `scripts/world/levels.gd` drives both physical routes and the map. The initial supply crate moves to the chosen spawn. Lifts are instant and require deliberate interaction. Bird beacons remain at ground level. The lower tree branches, cellars and ant colony remain part of the original floor map.

New loot stays in the same raid until extraction. Approaching guarded locations activates their defenders once, within the existing population cap. The original floor rivals do not ride lifts.

## Guardian hunt

| Level | Landmark | Guardian | Treasure |
| --- | --- | --- | --- |
| Forest floor | Mushroom Grove apiary | Mantis | Honey pearl |
| Treetops | Crown Market village | Ladybird | Sun plume |
| Underground | Heartstone ant city | Spider | Star crystal |

Each guardian appears once per raid. A star follows the drop until pickup. Rivals leave the prize alone. Extraction pays 180 additional acorns if all three prizes were recovered this raid and remain in the bag or secure pouch. Death preserves secured treasures under normal pouch rules. An imported set from storage earns no bonus.

Only the target under the sights or the most recent visible victim gets a small health bar. Rapid kills within four seconds build a streak indicator. The counter is visual and grants no extra XP.

## Wild hunt

The scheduled hunt uses one existing encounter slot. Ironbark stag stomps, Gilded hornet shoots a three-dart fan and Nightshade spider marks a venom pool strike. The attack locks onto a position for 1.05 seconds. Leave the ring or get behind solid cover. The attack interval shortens below half health. Each carries the Thorncaster and 16 arrows. Its four-shot magazine fires a single rooting bolt per shot. Bosses shake off the root faster.

Ordinary ants, wasps and mosquitoes alert nearby members of their species. One closes directly and others approach from the sides when clear. Injured insects can retreat once. Undamaged spiders wait for close prey before rushing.

Red braces identify destructible cover. A plank wall has 95 health. A crate has 52 and spills one pile of salvage. Permanent guardrails, structural walls and regular supply chests remain intact. The seven swing loops sit on treetop crossings. Starting a swing costs 12 stamina.

## Living Woodland

- At 34 seconds on the floor, the convoy looks for open ground with room for two beetles. The moving gold square follows a cargo carrier. Its escort can break formation to attack. Shell plates absorb 63% of body damage until depleted. Headshots bypass them.
- After 91 seconds under open sky, a storm marks up to ten impact points. Each windfall yields eight acorns. A direct hit deals nine damage before difficulty and protection modifiers.
- A tunnel breach can occur once when the player is underground and the raid clock has passed 26 seconds. It warns for four seconds, then sends up to two ants on Easy or three on Standard within the population budget.
- A quarter of raids schedule an extra golden flight at 65% elapsed if airspace and terrain allow. It carries Royal resin, two bark plates, 105 acorns and a legendary weapon.
- At 17 seconds left in a pickup, the call attracts nearby enemies. A free slot can bring in one defender if there are no nearby enemies. The original 30-second collection and survival rules still apply.
- The treehouse keeps loose storage unlimited. Kit lockers hold actual inventory stacks. Swapping trades the complete kit with a locker and enforces current carry capacity. The deck displays up to two owned guns. Trophy colours track extractions, kills and Queen defeats.

## Woodland Survival

Three predators share the existing encounter budget. A fox patrols west of the Pond and pounces, a viper guards the underground Spore Lab with a short venom strike, and a night reinforcement slot can spawn a diving owl that slows its target. Each gives a sound and on-screen warning before committing to a direction. Break sight or sidestep during the warning. Each carries amber, acorns and medical supplies.

Enemy salvage uses a shared satchel mesh and a beam for higher rarity drops. Search lists rare items first. Taking one stack leaves the rest on the ground and updates the beam. Capacity and extraction rules still apply.

## Wild Frontier

The cord reels toward a visible climbable anchor while the player steers across the line. A body sweep stops at obstacles. Webs, a broken line of sight and moving out of range interrupt the pull. Jump releases early with momentum.

Sixteen red-berry bushes offer concealment while crouched. A close search can uncover the player. Alerted enemies check a larger radius and the Queen ignores concealment. Shooting, throwing a grenade or landing an ordinary axe hit breaks concealment for 2.4 seconds. Only unaware, unarmoured ordinary ground targets are eligible for silent rear strikes. The axe checks reach, facing and cover at contact.

Rain reduces the distance at which foes hear exposed player shots. Mist shortens visual detection above ground. Later fronts vary in strength, duration and wind. Automatic weapons have a repeatable horizontal sweep which resets between bursts. A fitted Sight adds range readout and zoom. The longrifle retains its dedicated magnification.

## Into the Wild

Honeybell and Clover End each have a separate vault behind the alarm chest. Keys use raid-local state and never enter trade or storage. Each lock spends its own key once and creates one vault cache and one village pickup site. Easy pickup leaves vault contents for manual collection. A randomly chosen village offers royal resin and 65 extra acorns if opened before 03:00, extended to 04:30 by the Courier loft. At dusk, a remaining locked village gets a second rush until night, with the Golden Nutcracker added. If both rooms are open, neither restocks.

Foxes and owls patrol between landmarks. Sprinting can draw them to a sound even outside visual range. Village calls may redirect a nearby predator or spawn a responding fox within the population budget. A rotating flare accompanies a second alert. Death, missed birds and extraction follow the standard raid rules. The market route is optional.
