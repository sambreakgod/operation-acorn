# Production art and sound brief

The current game is self-contained. All game-specific geometry, markings, animation and audio are generated in the project. Godot supplies the default UI typeface. Keep source files, license terms and export settings for future assets.

## Handoff conventions

Use metres with Y up, forward along negative Z and feet at the origin. Keep gameplay collision on actor roots, outside visual assets. A squirrel stands about 1.8 metres in simulation scale, plus its ears. Export glTF binary with material slots and at least two reduced-detail versions. Wrap the model in the existing scene and preserve the script calls below. Avoid changing save IDs for art revisions.

| Replace | Current entry point | Production needs |
|---|---|---|
| Operator and rivals | `scenes/squirrel.tscn` | Five coats, face and eye rig, flexible ears, segmented tail, interchangeable field gear, backpack, straps, helmet and vest. Keep build, equip, pose, kick and sting. |
| Weapons | `scripts/art/squirrel.gd` equip | Twelve distinct first-party woodland weapons including a thorn crossbow, sling cords, bowstring, moving bolts, magazines, alternate sights, grip and muzzle markers. |
| Insects | `scenes/insect.tscn` | Six species plus armoured Queen, articulated legs and jaws, wing membranes, damage states, web and attack anticipation. Keep build, pose, kick and sting. |
| Bird | `scenes/bird.tscn` | Feather groups, banking, landing legs, gripping talons, extraction harness, carry socket and takeoff. Preserve flap and the local root. |
| Forest and base | `scripts/art/woodland.gd`, `facilities.gd`, `scripts/world/oakwood.gd` | Modular oaks and roots, readable branch edges, moss, reeds, lilies, mushroom caps, burrow entrances, layered leaf litter, hollow log, debris, beacon, merchant stalls and modular rooms. Align collision with walkable surfaces. |
| Interface | `assets/badge.svg`, `scripts/ui` | Item-specific silhouettes, rarity frames, accessible condition symbols, touch glyphs, scalable nine-patch panels and a licensed display typeface. |

## Animation library

Produce idle and alert cycles, directional walk/run/sprint, crouch, dodge, takeoff, glide, airborne, landing, trunk climb, lateral cling, release and mantle. Add separate upper-body aim, fire and reload for each grip, melee, healing, stagger, death and rescue poses. Blend recoil and tail physics independently. Give insects distinct attacks, recovery, stagger, flight, death and Queen summoning. Match bird pickup time to the raid clock.

## Materials and effects

Author tileable bark, wood grain, moss, worn canvas, brushed brass, painted scrap, fur clumps, chitin and translucent wing maps. Include mobile texture sets, foliage cards, baked ambient occlusion and collision proxies. Replace simple particles with muzzle flashes, hit debris by surface, dust, drifting autumn leaves, web strands, venom feedback and night fireflies.

## Sound

Replace synthesised pulses in `scripts/game/sound.gd` with original or licensed recordings. Supply day, dusk, night, water and tunnel loops, surface footsteps and climbing scrapes, fabric, species-specific movement and attacks, Queen warning and impact, distinct weapon reports, feeds, reloads, hits, pickups, bird calls, wingbeats and menu responses. Add spatial mixing, dynamics controls and subtitles for gameplay cues.

### Wildlife, settlements and rescue

- Replace the procedural rabbit, robin, frog and hedgehog meshes with rigged models with idle, alert, flee, follow and flight or hopping loops. Preserve their small silhouettes and shared home-deck scale.
- Add painted bark, roof shingles and fabric to the village kit. Give cellar doors, timber supports and lockboxes distinct alarm lights and warning decals.
- Capture climbing hand placements, wall-run transitions, knee slides and landing rolls for the operator rig. Add a rescue harness and coordinated claw and shoulder animation for the lift.
- Record rain under leaves, rain over timber, village ambience, species-specific calls and a lockbox siren.

## Woodland Survival

Replace the procedural fox, viper and owl with rigged models including windup, attack, recovery and hit reactions. Keep their warning timing and scale. Replace synthesised growls, hisses, hoots, wing beats and movement with original field recordings or licensed samples. Regenerate the current compressed sound bank with `godot --headless -s tools/bake_audio.gd` when changing the synthesiser.

Replace the shared parcel previews with distinct ammunition, medical and crafting models. Produce rigged delivery animations for deck couriers and a detailed lock and key sequence for village doors.
