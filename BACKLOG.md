---
backlog_version: 1
status: ACTIVE
current_milestone: P3_VERTICAL_SLICE
updated: 2026-12-03
---

# Backlog

The backlog contains approved work that is not currently active. Only one item may be copied into `ACTIVE_TASK.md` at a time.

## Rules

- Every task has a stable ID.
- A task describes one verifiable outcome.
- Dependencies must be completed first.
- New work enters here before becoming active.
- A task may not silently expand while active.
- Unapproved ideas go to Icebox, not the active task.

## Ready queue

| ID | Phase | Outcome | Dependencies | Status |
|---|---:|---|---|---|
| P1-001 | 1 | Boar and hunt domain model with headless tests in CI | DISC-001 | DONE |
| P1-002 | 1 | Boar perception, panic and escape-zone choice in domain with tests | P1-001 | DONE |

## Planned

| ID | Phase | Outcome | Dependencies | Status |
|---|---:|---|---|---|
| P2-001 | 2 | First-person hunter movement and stamina on a grey test map (M001) | P1-002 | DONE |
| P2-002 | 2 | Boar agent in scene with flee/panic steering (M002) | P2-001 | DONE |
| P2-003 | 2 | Spear and net (M003, M004) | P2-002 | DONE |
| P2-004 | 2 | Collision knockback (M005) | P2-002 | DONE |
| P2-005 | 2 | Hunt flow: start button, goal, return, results (M007) | P2-003 | DONE |
| P3-001 | 3 | Hunter health, boar attack and CHARGE ram, hunt ends at zero health (M002, M005) | P2-005 | DONE |
| P3-002 | 3 | Five boar types as .tres data, spawn by rarity, rewards by type | P3-001 | DONE |
| P3-003 | 3 | Save tusks and caught animals (versioned JSON in user://, backup) | P2-005 | DONE |
| P3-004 | 3 | First-person camp hub: menu, camp, start hunt, results back to camp | P3-003 | DONE |
| P3-005 | 3 | Weapon shop; club, sling, bow (M013, D022) | P3-004 | DONE |
| P3-006 | 3 | Shout and bait (M014, M011) | P3-004 | DONE |
| P3-007 | 3 | Traps: pit, snare, tripwire, cage, fence; hunting hut (M015) | P3-005 | DONE |
| P3-008 | 3 | Herds and groups, fear spreads to neighbours (M009) | P3-002 | DONE |
| P3-009 | 3 | Campfire food and water bag (M012) | P3-004 | DONE |
| P3-010 | 3 | Rooster driver and turkey scout (M016, M017) | P3-008 | DONE |
| P3-011 | 3 | Helpers: porter and trap setter (M013) | P3-007 | DONE |
| P3-012 | 3 | Mounts from caught boars (D021) | P3-004 | DONE |
| P3-013 | 3 | Green Valley map: hills, river, bushes, 5–10 escape zones | P3-008 | DONE |
| P3-014 | 3 | Pause, settings (FOV, camera shake), first-hunt hints | P3-004 | DONE |
| P3-015 | 3 | Sound and visual feedback: stomps, squeals, knockback camera roll | P3-001 | DONE |
| P3-016 | 3 | Hunt map relief: hills, ledges, cliffs, clearings; climb up to spot boars (D039) | P3-013 | DONE |
| P3-017 | 3 | Smooth height-map terrain instead of primitives (D039) | P3-016 | DONE |
| P3-018 | 3 | Low-poly models instead of placeholders: boars, nature, hands and weapons, camp (section 17) | P3-017 | DONE |
| P3-019 | 3 | Owner's nature pack: rocky cliffs, varied rocks and trees, palms in the jungle, stumps, logs, tall grass, leafy bushes | P3-018 | DONE |
| P3-021 | 3 | Playtest fixes: solid rocky cliffs, no grass through stumps, cover in tall grass, winding river with flow, sand and log bridge, more trees | P3-019 | DONE |
| P3-022 | 3 | Ferns, more tree kinds and fallen trees; one bark and leaf palette for all trees | P3-021 | DONE |
| P3-020 | 3 | Max throw range per ranged weapon: net < spear < sling < bow | P3-019 | DONE |
| P3-023 | 3 | Hunt HUD redesign: bait/trap ring menus, water under stamina, tusks under minimap, +N popups, stats in Esc; trap ghosts built with E or by the trap setter | P3-022 | DONE |
| P3-024 | 3 | Owner's caveman models rigged and animated (walk, run, sneak, ride, attack, strong attack, bow shot); animation viewer from the start screen | P3-018 | DONE |
| P3-025 | 3 | Owner's 13 boar models rigged and animated (idle, walk, run, attack, death) for the five types and eight rare variants; boars in the animation viewer | P3-024 | DONE |
| P3-026 | 3 | Toy rooster and turkey models (fat and thin, own colours) rigged with idle, walk, run, peck; in the hunt (6 of each), camp cages, rooster helper and the animation viewer | P3-025 | DONE |
| P3-027 | 3 | Camp edges and decor: rock wall up (W, SW), drop-off with vista (E, SE: river, hills, woods, haze, toy clouds, birds), log palisade with ajar gate (N), owner's tents and well; water at the well | P3-026 | DONE |
| P3-028 | 3 | Camp polish: rocks meet the ground and spill into camp, wobbly grass border, colourful ground trodden at the fire, doors and paths; compact camp (34 m), huts and tents +30%, every entrance faces the centre, cages right of the pen; hunter's shadow body; blue gradient sky with a sun; pebbles, ferns and bushes | P3-027 | DONE |
| P3-029 | 3 | Hireable helper: owner's tribesman rigged (walk, run, sneak, crouch, hammer, sit) with the stone hammer; sits at the tavern table, follows the hunter on the hunt unseen by boars, squats and hammers at trap ghosts; hunter wears the owner's backpack on the hunt | P3-028 | DONE |
| P3-030 | 3 | Owner's sounds: WAV → OGG with short names; impacts heard where they land, boar cries/panic/steps/voices, hunter steps by surface, bushes, roar, weapon draws, shots and blows, birds, crossfaded fire loop at the campfire and tavern hearth | P3-029 | DONE |
| P3-031 | 3 | Ambience: jungle always on (hunt and camp), river near the water, wind at the camp drop-off, overlapping takes blended; effects volume slider; synthesized sounds removed | P3-030 | DONE |
| P3-032 | 3 | Owner's new tribal characters rigged and animated: hunter as the player's shadow body with his own arm in first person; skinny and heavy replaced; old caveman models and the primitive hand removed | P3-031 | DONE |
| P3-033 | 3 | Bait fruit models in the hunt and atlas icons (no name, price only) in the hunting hut shop | P3-032 | DONE |
| P3-034 | 3 | Owner's rigged net: hangs from the fist, opens in flight, drapes over the caught boar's shape and rides its forward fall | P3-033 | DONE |
| P3-035 | 3 | Hunt map: mesa and river cliffs widened into steep rocky slopes (no flat walls); normal grass 50% lower, tall patches unchanged | P3-034 | DONE |
| P3-036 | 3 | Camp fixes: stalls/tavern back to size (tents only +30%), greenery and tavern sand blob out of models, solid buildings/pens/rim rocks, rock wall grounded and sinking to the drop-off, hunt-size bushes and ferns, cage birds turned 180° with both feet down, helper's hammer grip | P3-032 | DONE |
| P3-037 | 3 | Camp UI: station outline + pulsing E key above stamina, name-only building labels, bait shop icons 3x smaller, shop and pause menus scroll to fit any resolution | P3-036 | DONE |

## Icebox

Unapproved ideas and possible future features belong here.

| ID | Idea | Why deferred | Reconsider when |
|---|---|---|---|
| ICE-001 | Coop for 2–4 players with DOWNED | Not in MVP (D005) | After MVP |
| ICE-002 | Spike and log traps, boar types Charger..Giant, biomes, settlement buildings | Post-MVP scope (section 21) | After MVP |
| ICE-003 | Обучение через опыт без текста: сцены на карте (кабаны у приманки, кабан в ловушке), пробник на старте (2 приманки, 1 силок), в итогах бивни за живого и убитого; убрать советы первой охоты | Владелец одобрил идею, но отложил (2026-10-27) | Когда владелец скажет |

## Completed

| ID | Outcome | Evidence |
|---|---|---|
| SETUP-001 | Repository architecture and AI workflow created | Git history and CI |
| DISC-001 | Game discovery completed and approved | GAME_SPEC.md READY, decision D009 |
| P2-001..P2-003 | First-person hunt prototype: hunter, grey-box map, boars, spear, net | Hunter and smoke tests in CI |
| P2-004..P2-005 | Knockback, hunt flow with results, health bar, minimap | Hunt and smoke tests in CI |
| P3-038 | 3 | StoneTrail font as the default UI and 3D label font (project theme, Label3D nodes) | P3-036 | DONE |
| P3-039 | 3 | Hunt map surroundings: grey wall gone (invisible collision), woods, grass, rocks and far mountains past the walls; escape zones on the map edge with natural gates of tall grass and rotten stumps | P3-038 | DONE |
| P3-040 | 3 | Camp FPS: batch scenery meshes, camp shadow range 40 m, valley trees culled by cell | P3-039 | DONE |
| P3-041 | 3 | Owner's trap models with trigger animations and new trap rules (D040): snare rescue and E-take, leaf pit in the ground, two-peg tripwire with stun stars, half-inside cage, fence; build times and carry caps | P3-040 | DONE |
| P3-042 | 3 | Bait shop icons: removed stray fragments of neighbouring atlas icons from 6 PNGs (`assets/icon/bait/`) | P3-041 | DONE |
| P3-043 | 3 | Sneaking hunter inside tall grass or a bush is unseen by boars, even by boars standing in the same patch (hearing unchanged) | P3-042 | DONE |
| P3-044 | 3 | Bait is eaten up after 10 s at the bait, then gone; calm boars graze or stand most of the time, walk over to stand by a herd mate, and roam only sometimes | P3-043 | DONE |
| P3-045 | 3 | A thrown net that misses lies on the ground instead of hanging above it | P3-044 | DONE |
| P3-046 | 3 | Net throw distance capped at 15 m (`NET_MAX_SPEED` in hunter.gd) | P3-045 | DONE |
| P3-047 | 3 | Trap placement mode: T shows a ghost preview (green where free, red over trees, stumps, rocks), Q/R turn it, LMB puts it down; the helper builds from any side | P3-046 | DONE |
| P3-048 | 3 | A fleeing boar may hide in tall grass, stand there without a fear mark, then calm down and walk out; boars scattered by an attack walk back to their herd once they find it | P3-047 | DONE |
| P3-049 | 3 | Trees (and stumps, logs) on slopes sink to the lowest ground under their footprint so they never float | P3-048 | DONE |
| P3-050 | 3 | Spear/net slot leaves the hotbar when out, knife auto-equipped; bow/sling with no ammo play a cancel sound (`assets/sfx/no_ammo/`, placeholder) | P3-049 | DONE |
| P3-051 | 3 | Hunt FPS: half the grass clumps (wider), 2 sun shadow cascades in hunt and camp, boar health bar/label/dust drawn within 40 m only | P3-050 | DONE |
| P3-052 | 3 | Baked shadows: static trees, rocks, bushes and buildings cast no live shadow; their shadows are rendered once into a ground texture (`core.baked_shadow`) | P3-051 | DONE |
| P3-053 | 3 | Saddle scaled to boar size (length/height ratio) so it sits on the back of small and big boars | P3-052 | DONE |
| P3-054 | 3 | Riding: any ramming boar throws the rider off and the mount stays put; mount hoof sounds and idle `boar_voice` while riding | P3-053 | DONE |
| P3-055 | 3 | Trees whose lowest vertex is above the model origin (OakTree3, DeadOak3) sink by that gap too; wider ground probe ring | P3-054 | DONE |
| P3-056 | 3 | No ?/! alert mark over a dead or caught boar (label and health bar stay) | P3-055 | DONE |
| P3-057 | 3 | Clouds on the hunt map (shared core.clouds, same as camp vista) | P3-056 | DONE |
| P3-058 | 3 | Missed arrows/spears stick into the ground; corpse stays until its projectiles are taken | P3-057 | DONE |
| P3-059 | 3 | Rocks, cliffs and grass in a PEAK-like style: procedural faceted boulders, layered cliff chunks, horizon peaks, swaying bright grass (`tools/bake_peak_rocks.gd`) | P3-058 | DONE |
| P3-061 | 3 | Trees and bushes in a PEAK-like style to match P3-059: puffy faceted broadleaves, jagged pines, dead trees, palms, bushes, low leafy undergrowth instead of ferns (`tools/bake_peak_trees.gd`) | P3-059 | DONE |
| P3-062 | 3 | Dead boars make no sound: no idle voice, panic squeals or steps after death (`boar_sounds.gd` `silent`) | P3-061 | DONE |
| P3-063 | 3 | Denser short grass with noise height variation, soft range fade, grass-style hunt ground with a normal map for turf and sand (`peak_ground.gdshader`) | P3-059 | DONE |
| P3-064 | 3 | Cliffs as solid stepped walls facing downhill instead of a chaotic boulder pile (`tools/bake_peak_rocks.gd`, `terrain.gd` `_place_cliff_rocks`) | P3-059 | DONE |
| P3-065 | 3 | Camp buildings in a simplified PEAK-like style: procedural stalls, tavern, tents, pens, cages, campfire, well and signpost with the same footprints and anchor points; brighter faceted palisade (`tools/bake_peak_buildings.gd`) | P3-061 | DONE |
| P3-066 | 3 | Weapons in a simplified PEAK-like style: procedural spear, arrow, club, knife, sling, bow and sling stone (`tools/bake_peak_weapons.gd`), flat rope material on the net | P3-059 | DONE |
| P3-067 | 3 | Stumps and logs in a simplified PEAK-like style (`tools/bake_peak_stumps.gd`: `PeakStump1`, `PeakLog1-4`) | P3-061 | DONE |
| P3-068 | 3 | Traps and bait in a simplified PEAK-like style: procedural pit, snare, tripwire, cage, fence and nine fruits (`tools/bake_peak_traps.gd`), bait icons re-rendered | P3-059 | DONE |
| P3-069 | 3 | Camp shops show the game's real weapon and bait models; decorative traps around the hunting hut; black armory emblem with a cave-painting bow (`game/presentation/camp/props/shop_display.gd`) | P3-068 | DONE |
| P3-070 | 3 | Bone and wooden spears: kinds in Loadout, models, armory stock and rack | Done |
| P3-071 | 3 | Saddle, backpack and helper hammer in a simplified PEAK-like style (`tools/bake_peak_gear.gd`) | P3-066 | DONE |
| P3-072 | 3 | Cliffs not boxy: tilted, bevelled layer tops; camp rim and drop-off rocks fewer and larger (`tools/bake_peak_rocks.gd`, `scenery.gd`) | P3-064 | DONE |
| P3-073 | 3 | Helper builds traps from any side (`trap_setter.gd`, `build_site.gd`) | P3-072 | DONE |
| P3-074 | 3 | Arrows/spears embed at the exact hit point on boars and rocks (`landing.gd`, `missile.gd`, `spear.gd`) | P3-073 | DONE |
| P3-075 | 3 | Camp: no overlapping bushes, rocks, traps and buildings; clearance test (`dressing.gd`, `scenery.gd`, `shop_display.gd`) | P3-074 | DONE |
| P3-076 | 3 | Boars dodge the chaser by approach side; cornered may ram (by size), cunning types charge head-on (`boar_dodge.gd`) | P3-075 | DONE |
| P3-077 | 3 | PEAK models solid and smooth: shared normal smoothing and soft light, one-piece saddle and well, quiver arrows inside (`tools/peak_smooth.gd`) | P3-076 | DONE |
| P3-078 | 3 | Forest boar remodelled after the owner's reference: blocky brown body, square snout, cream tusks, dark hooves (`tools/build_blocky_boar.py` + `rig_boars.py`) | P3-077 | DONE |
| P3-079 | 3 | Hunter (bearded, plump, lanky) and helper models after the owner's references; character choice in the pause menu settings (`tools/build_peak_cavemen.py`, `hunter_looks.gd`) | P3-078 | DONE |
| P3-080 | 3 | Fix ripple (shadow acne) on ground and walls: ground meshes stop casting live shadows (`baked_shadow.gd`) | P3-079 | DONE |
| P3-081 | 3 | Audio buses Music/SFX/Ambience/UI, per-bus volume sliders saved in settings, non-positional `Sfx.play_ui` (`docs/AUDIO_AUDIT.md` §3) | P3-031 | DONE |
| P3-082 | 3 | Combat sounds: ram thud and hunter hurt cry, projectile hit on flesh, boar death squeal and fall, knife swing/hit, club swing (`docs/AUDIO_AUDIT.md`) | P3-081 | DONE |
| P3-083 | 3 | Trap and net sounds: trigger sound per trap kind, netted boar struggling, building hammer/dig, trap ready, held boar taken | P3-081 | DONE |
| P3-084 | 3 | Boar sounds: receding hooves on escape (M006), charge wind-up roar and pawing, rare boar sting, voice pitch by boar type, eating bait | P3-081 | DONE |
| P3-085 | 3 | Riding sounds: mount, dismount, thrown off, ramming while riding | P3-081 | DONE |
| P3-086 | 3 | Hunter body sounds: downed, low-health heartbeat, low-stamina breathing, jump/land, lunge, drink, pick-up | P3-081 | DONE |
| P3-087 | 3 | Camp sounds: purchase, not enough tusks/sold out, shop open/close per shop, start-hunt horn | P3-081 | DONE |
| P3-088 | 3 | UI sounds: +tusks chime, hunt goal met, results tally, menu hover/click/slider, ring menus | P3-081 | DONE |
| P3-089 | 3 | Music: calm camp theme, layered hunt theme (search/tension), rare boar sting, results jingles; ducked under hooves and ram (section 17) | P3-081 | DONE |
| P3-090 | 3 | Ambience: wind on hunt-map heights and cliffs, point birds, insects in tall grass, leaf rustle | P3-081 | DONE |
| P3-091 | 3 | Owner's new recordings (2026-11-05): all WAV converted to OGG and removed; wire hit/death/trap/bump/hunter body/riding/shop/ring-menu/pickup sounds, hunt music loops and results tune; baited cage, bump shake, held boars panic, birds louder in pause (covers parts of P3-082..P3-089) | P3-080 | DONE |
| P3-093 | 3 | Trapped/netted boars squeal only first 5-10 s; tavern hearth gets the shader flame (owner, 2026-11-07) | P3-092 | DONE |
| P3-094 | 3 | Hunt bugs (2026-11-07): arrow sticks into boar body, no repeat death on corpse hit, no health bar on dead boar | P3-093 | DONE |
| P3-095 | 3 | Hunter's shout wave runs over trees, stumps, rocks and other objects, not grass (overlay pass) | P3-094 | DONE |
| P3-096 | 3 | Hunt FPS (owner 2026-11-07: ~8 FPS): forest boar one surface (1 draw call, not 6), grass in 10 m chunks with half density where it sinks, stone piles drawn within 45 m, outline skips unchanged items, far calm boars think every 4th tick and standing ones skip the slide; landing.gd parse fix | P3-095 | DONE |
| P3-097 | 3 | Cliffs minimal: one solid rock per cliff, fewer and larger rim/drop-off rocks | P3-096 | DONE |
| P3-098 | 3 | Owner's new rooster and turkey models (2026-11-07): painted, baked colour and feather normal maps, rigged with idle/walk/run/peck; cage birds at hunt size | P3-097 | DONE |
| P3-099 | 3 | Cyborg (terminator) boars: armour then health, slow pursuit, ±90° turret (cannon shot / machinegun burst, 4-5 s cooldown), search where the hunter hid; owner's models and sounds | P3-098 | DONE |
| P3-100 | 3 | Terminator invasion (issue 8): from the 11th hunt, killing the herd leader or 30-40 boars calls 2-30 terminators in teleport eggs; red dusk sky, all boars flee the map; catching the leader calls it off; terminators drop metal tusks, plates, components | P3-098 | DONE |
| P3-101 | 3 | Planning mode stage 1 (issue #29): start screen opens the hunt map or camp under a free camera; pick, drag, raise, turn, scale, copy, delete authored objects, add props and nature models from a palette, teleport to centre; layout saved per level and applied in play | P3-098 | DONE |
| P3-102 | 3 | Planning mode: terrain brush (raise, lower, flatten) saved with the layout; ground and grass follow | P3-101 | DONE |
| P3-103 | 3 | Planning mode: paint ground (grass, sand, mud, rock) | P3-102 | DONE |
| P3-104 | 3 | Planning mode: procedural objects editable (terrain-scattered trees, stumps, logs, ferns, cliffs, tall-grass patches; camp dressing) | P3-101 | DONE |
| P3-105 | 3 | Planning mode: scatter loot by group with a count (stones now; sticks and berries need items first) | P3-101 | DONE |
| P3-106 | 3 | Planning mode: redraw the river course | P3-102 | DONE |
| P3-107 | 3 | Gathering level (third level from issue #29): separate 160 m map with hills rising into crags, dense woods, scattered finds, entry from the signpost, nature sounds | P3-123 | DONE |
| P3-143 | 3 | Camp small fixes batch: clan tent label, furniture size, brazier, oven, hut shelf, hidden enchant, object texts (#113 #117 #118 #126 #90 #132 #140); chests #127-#131 open | P3-107 | DONE |
| P3-108 | 3 | Inventory icons from the three owner atlases (hotbar, bait slot, rings, camp HUD, results) | P3-101 | DONE |
| P3-109 | 3 | Forest gatherables on the hunt map (issues #21, #26): grass, daisies, berries, mushrooms, poisonous berries, feathers, sticks scattered at random; hopping frogs, crawling grubs. Collecting them is not done | — | DONE |
| P3-110 | 3 | Owner's new camp building models (issues #11-#28): all stations, six huts for sale with a kept variant, longhouse to walk into, forge building site with gifts, quest board (random pool, 12 h), unified Sell resources window; clan tents only in the planning palette | P3-101 | DONE |
| P3-111 | 3 | Camp features behind the new buildings, part 1: forge site bar and givers, forge recipes (issue #11), clans with the totem (#27), clan tent (#23) | P3-110 | DONE |
| P3-112 | 3 | Invasion fixes (owner 2026-11-22): redder sky and red haze; cyborg notices before attacking; marks over cyborgs: magnifier + dots searching, ? + dots unsure or lost, eye attacking | P3-100 | DONE |
| P3-113 | 3 | Camp widened from 34 to 50 m a side so all buildings fit at full size; rocks, palisade, forest and ground follow Dressing.HALF | P3-110 | DONE |
| P3-114 | 3 | Owner's new boar models (9 of 13 types, scaled in import to the old sizes, clips renamed) and rigged hunters (clips built in code: idle, walk, run, sneak, ride, sit, attack, strong_attack, bow_shot) as the Bearded and Plump characters and seated at the tavern table | P3-110 | DONE |
| P3-115 | 3 | Owner's new weapon models (weapon_new): spears, arrow, club, dagger; no arms in first person; procedural bowstring (arrow nocked on the slack string, drawn back) and slingshot bands (pouch hangs, stone tossed in from below, pulled back); net hangs, unfolds and spins when thrown; stray rope cut from the net | P3-110 | DONE |
| P3-120 | 3 | Tavern hires warriors (issue #12): trap setter, warrior or healer, one per hunt; team line at the bottom of the tavern; the warrior strikes running boars near the hunter, the healer heals when the hunter stands by him | P3-110 | DONE |
| P3-116 | 3 | Effects of the forge recipes (issue #11): stun sling, spear thrower and its spears at the armory, booster, jumper, war cry, ram shield; shock armor stops ram knockback | P3-111 | DONE |
| P3-117 | 3 | Trophies from hunts (#19), shaman ritual circle and blessing (#20), beauty hut palette painting the hut and riding boar (#18) | P3-111 | DONE |
| P3-118 | 3 | Issues #16, #17, #13, #15: pick the ridden boar in the pens; sell caught birds at the cages and baits at the hunting hut; hunting hut tabs (baits, traps, other); gear box at the chest: pack vs box, 2 weapon kinds + club + knife, 3 baits / 1 trap (6 / 2 with a helper), 1 armor, 1 tool (forge upgrade) | P3-110 | DONE |
| P3-121 | 3 | Huts can be walked into (#22): mesh-exact hut walls, doorway open (`station.gd` `walk_in`) | P3-110 | DONE |
| P3-122 | 3 | Hut interior decor (#22, #76): bed, weapon rack, burdock leaf, tusk pads (plain shapes) | P3-121 | DONE |
| P3-123 | 3 | Gather forest finds with E (issues #21, #25, #26): pocket limits per hunt, finds go to camp materials for selling and quests, icons on results and camp HUD | P3-109 | DONE |
| P3-124 | 3 | Camp issue #9 leftovers: campfire meals raise max health as well as max stamina for the hunt (stew +10, roast +20, feast +30) | P3-110 | DONE |
| P3-128 | 3 | Planning mode: palette tabs, Clear level (cliffs and woods included), path / trampled trail / bare patch ground brushes | P3-101 | DONE |
| P3-126 | 3 | Signpost and group hunts (issue #24): hunt or gather first, then location with preview, public / clan / private tabs, 10-60 s countdown, circle around the signpost; team pass 2000 for private hunts; lobby rules pick entrants and split a crowd into even hunts (one player until co-op) | P3-110 | DONE |
| P3-125 | 3 | Clan tent leftovers (#23): stew +10% damage (hits are whole 1–3 now), beds and weapon stand, clan trophies on the walls (needs #19); top 6 clan tents and their overlap wait for co-op; DONE 2026-12-03: stew damage, wall trophies, disband (#95); beds not done (no model) | P3-111 | DONE (rest waits for co-op) |
| P3-128 | 3 | Animals: rooster/turkey no longer sink into the floor while pecking (model lifted 0.06 m); boar idle head play (turns, dips, lifts, sniffs) | P3-114 | DONE |
| P3-129 | 3 | Tavern: helper on young_hunter, far guest moved onto bench, seated arms raised with elbows on table; riding boar wears boar_saddle.glb | P3-127 | DONE |
| P3-130 | 3 | Weapon grips and attack clips: one palm attach point per hand for every weapon; bow arm forward with the arrow in line with the drawing arm; club swing and held heavy swing; spear/knife low thrust; charged spear swing gripped at the middle; every weapon and the net in the animation viewer | P3-127 | DONE |
| P3-132 | 3 | Wave 1 leftovers (#53, #51): palisade section in the planning palette for camp, hunt and gather; clan tent models by tier (Uncommon to Legendary) with tier prices in the catalog (purchase flow not built). Signpost #24, chest #15 and totem #27 were already done (P3-126, P3-118, P3-111) | P3-126 | DONE |
| P3-131 | 3 | Beauty and trophy leftovers (#18, #19): paint gear (the hunter's parts and the 3D preview are done), decoration icons, trophies on the clan tent and hut walls, lime/berry/flower dyes; which birds can be trained (owner: only bought ones; needs a rule for buying birds); DONE 2026-12-03: three dyes, wall trophies; 2026-12-04 (#143): gear (saddle), mount and hut painted part by part in a 3D view; decoration icons, bird rule still open | P3-117 | PARTLY |
| P3-133 | 3 | Wave 2 level editor (#29 rest, #37, #47, #52): scatter button, brush wheel/RMB, escape zone palette entry, hut and clan tent placement slots, clan deeds editable | P3-101 | DONE |
| P3-135 | 3 | Wave 2 weapons (#30-#34): shadow holds the weapon, spear re-arm delay, knife point forward, bow right/up of the crosshair, arrow arc by draw strength | P3-130 | DONE |
| P3-136 | 3 | Hit and hand animations (#44, visuals of #31/#32): untwisted arm poses, strikes toward the centre, bow turned, net/sling/jump/re-arm clips | P3-135 | DONE |
| P3-137 | 3 | Quest board and gathering woods leftovers (issues #25, #26, #77-#79): leader, calm and one-weapon hunt quests, hunt quests redrawn after each hunt, stray boars on the gathering map | P3-110 | DONE |
| P3-138 | 3 | Clan tent furniture (#23, #50): quiver, stone basket, weapon stands, trophy shelves; leftovers: trophy models, hut shelf, beds, top-6 tents | P3-136 | DONE |
| P3-139 | 3 | Huts and economy (#74-#76, #57, #21 rest): 2 of 6 huts for sale and glowing, others occupied; lounger opens the clan tent upgrade; daily bait on the hut leaf; sure-question before selling caught birds. #19, #20, rest of #21 were done in P3-117/P3-123 | P3-122 | DONE |
| P3-140 | 3 | Trophies on shelves in the clan tent and hut (#19, #50): 1-3 per board by size, skeleton/zombie boar figures, caged rare birds hook | P3-139 | DONE |
| P3-141 | 3 | Rare birds (#81-#86): golden rooster/turkey, kiwi (loot collector, quest), crow, falcon, golden birds 10%, trophies only | P3-140 | DONE |
| P3-142 | 3 | Camp rearranged (#80): totem/chest centre, buildings round the cliff side, clan hill with a tent of each clan model, trodden ground | P3-141 | DONE |
| P3-143 | 3 | Herd leader with a crown on every hunt; killing it calls terminators in big white eggs with lightning (#87) | P3-142 | DONE |
| P3-144 | 3 | Huts: all six for sale; restore prices; start balance 50M (#22) | P3-143 | DONE |
| P3-145 | 3 | Death on a hunt: half of the loot and tusks gained on that hunt are lost, trophies kept; shown on the results screen | P3-144 | DONE |
| P3-146 | 3 | Shops and tavern batch: bird buying, tavern icons, crew pick, bait info, hunter upgrades (#119 #120 #121 #141 #142) | P3-143 | DONE |
| P3-147 | 3 | Tutorial mode: pause-menu checkbox, per-mode walkthrough, station and loot hints (#110 #144 #145) | P3-146 | DONE |
