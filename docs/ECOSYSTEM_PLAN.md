# Living Ocean: niches, fades and a food chain (plan, Dec 25)

Agreed with the user: fish-on-fish kills drop nothing; hostiles always put the player first;
no creature is safe from a bigger one (game-logic exceptions below); I set the numbers; every
environment gets it; crustaceans, starfish and other bottom dwellers get a solid share (starfish
hanging on cave walls and ceilings underground); turtles shell up when anything attacks; schools
scatter from threats; big predators cycle in and out like everything else.

## 1. Niche spawner (replaces the single hostile / passive caps and points)
Every creature gets a **niche** and a **size tier**, tagged automatically when its manifest is
built (rarity.py `tag()`, from ai / temper / body size, with a short override table):

| Niche | Who (examples) |
|---|---|
| `shark` | whitetip, lead grey, lemon, bull, hammerhead, greenland, port jackson, nurse, frilled, lanternshark |
| `hunter` | triggerfish, lionfish, sheephead, scorpionfish, stonefish, rockfish, sculpins, lingcod, barracuda, swordfish, wolffish, toothfish, morays, groupers, anglers, midshipman, mangrove snapper, fangtooth, moss monsters, undead (Wrecks) |
| `fish` | parrotfish, goatfish, opaleye, seabass, bream, perch, snailfish, cuttlefish, squids, eagle ray, bat ray |
| `small` | puffers, seahorses, blenny, lumpsucker, leafy seadragon, highhat, juveniles |
| `shoal` | tang, red snapper, kelp bass, alfonsino, highhat (director-spawned groups) |
| `jelly` | all 9 jellies, sea angels |
| `giant` | turtles, sunfish, manta, rays, belugas, narwhals, dolphins (visitors) |
| `crust` | crabs (all), hermit crabs, mantis shrimp, sea spiders, ghost lice, blue-ringed octopus |
| `bottom` | starfish (all), urchins, sea cucumbers, reef snails, anemones |
| `critter` | sand worms (never count, as now) |

Size tier 1-5 (tiny / small / medium / large / huge) from the drawn frame, used by the food chain.

**spawns.txt**: each zone gets a niche table; spawn lines keep `name max habitat chance [when] [after]`
(points / class become optional and ignored):

```
[reef.niches]      day  night
shark               1    2
hunter              3    4
fish                6    3
small               6    3
shoal               2    1
jelly               1    4
giant               1    1
crust               4    5
bottom              6    6
```

The director counts living creatures per niche within `cap_radius`, picks the niche **furthest
below its target** (deficit / target, weighted), then a species of that niche by its chance
(habitat, time of day and `after` still apply). Rarity keeps working through chance. Crowding
(`density_cap`) and the phone limit (`MAX_LIVE_MOBILE` 45) stay.

Proposed targets (surface day / night; underground has one column):

| Zone | shark | hunter | fish | small | shoal | jelly | giant | crust | bottom |
|---|---|---|---|---|---|---|---|---|---|
| Reef | 1/2 | 3/4 | 6/3 | 6/3 | 2/1 | 1/4 | 1/1 | 4/5 | 6/6 |
| Kelp | 1/2 | 3/4 | 6/3 | 5/3 | 2/1 | 1/3 | 1/0 | 5/6 | 6/6 |
| Rocky | 1/2 | 3/5 | 6/3 | 6/3 | 1/1 | 0/3 | 1/1 | 8/8 | 10/12 |
| Arctic | 1/1 | 3/5 | 3/3 | 3/3 | 1/1 | 3/6 | 1/1 | 3/4 | 4/4 |
| Wrecks | 2/3 | 5/7 | 4/2 | 2/2 | 2/1 | 1/2 | 1/0 | 3/4 | 3/3 |
| Reef caves | 1 | 4 | 5 | 4 | 1 | 1 | 0 | 4 | 6 |
| Kelp caves | 0 | 4 | 4 | 3 | 1 | 0 | 0 | 5 | 6 |
| Rocky caves | 0 | 3 | 2 | 2 | 0 | 0 | 0 | 10 | 8 |
| Arctic caves | 1 | 4 | 2 | 2 | 0 | 1 | 0 | 4 | 7 |
| Wreck caves | 1 | 7 | 2 | 1 | 1 | 0 | 0 | 4 | 3 |
| Dark Caverns | 1 | 6 | 2 | 2 | 2 | 0 | 0 | 3 | 3 |

**More layering in every zone** (existing species only, no new creatures):
- crabs, starfish, urchins, sea cucumbers and snails spread into every biome where they fit
  (e.g. urchins + sheephead in the Kelp Forest, crabs on the Reef, starfish in every cave);
- starfish lines in every underground zone use the cave walls and ceilings (cling already grips
  any direction);
- the Arctic stops joining the `[night]` list and gets its own night targets (no triggerfish);
- the waiting creatures get placed: midshipman + mangrove snapper (Kelp), fangtooth (night,
  every surface but the Arctic, plus the Dark Caverns), flying / armhook / bobtail squid +
  babies and toothfish (Arctic).

## 2. Fading in and out, and leaving
- Every spawn fades in over ~0.8 s; every departure fades out over ~1 s (one `world.fade(c, in)`;
  scripts that already drive their own alpha are handled one by one).
- **Leaving** (swim away from you toward open water or cover, then fade):
  - off-shift (day / night creatures) - now also allowed in view, with the fade;
  - **visit time** per niche: giants 2-4 min, sharks 1.5-3 min, hunters 3-6 min, **fish and
    schools 3-4 min** (user), bottom / crust no limit (they recycle when out of view);
  - niche over its target (the oldest out of view goes first);
  - a predator that has eaten swims off and leaves;
  - too far away (as now: instant, out of sight).
- Never while it is attacking you, during a boss, in a tank or net, or for allies / pets / NPCs.
- Big predators cycle like everything else, so the cast keeps changing: more species per zone
  without crowding.

## 3. The food chain
**Diet tags** per creature (manifest `eats`, defaulted by niche + size): `fish` (smaller fish
and schools), `bottom` (urchins, starfish, snails, cucumbers), `crust` (crabs, shrimp),
`jelly`, `plankton` (swarms thin out, visual). A predator can hunt a prey of a **smaller size
tier** that matches its diet (sharks one tier down or more; a few aggressive hunters also
same-tier). Exempt only for game logic: bosses + their parts, the merfolk boy, tank residents,
netted creatures, allies, pets, and anything you are fighting with.

**Who eats whom (highlights)**
- Reef: reef sharks take tangs, bream, perch, triggerfish and dive into schools; morays lunge at
  fish passing the burrow; triggerfish crack urchins and crabs; lionfish corner small fish.
- Kelp: lemon sharks chase seabass and opaleye; **sheephead eat urchins** (real); rockfish and
  mangrove snappers take crabs and small fish; the giant sea bass snaps up anything that swims
  in front of it; midshipman burst from the sand at passing fish.
- Rocky: **port jackson sharks eat urchins and crabs** (real); blue-ringed octopus hunts crabs;
  stonefish and scorpionfish ambush passing fish; cuttlefish strike small fish; eagle rays dig
  out crabs and snails; nurse sharks hunt crabs and octopus; lingcod take fish.
- Arctic: **wolffish eat urchins, crabs and starfish** (real); **sea spiders feed on anemones**
  (real); **leatherbacks eat lion's manes** (real); penguins and belugas dive into capelin /
  anchovy schools; toothfish and narwhals take squid; the greenland shark eats almost anything.
- Wrecks: bull sharks and hammerheads take barracuda, snapper and rays; barracuda strike snapper
  shoals and hatchetfish; groupers gulp small fish and crabs; the octopus grabs crabs.
- Dark Caverns: lanternsharks take alfonsino and squid; anglers and loosejaws ambush; the
  gulper eel swallows anything small; the frilled shark takes squid.
- Jellies and anemones sting small fish that touch them (the fish dies, the jelly drifts on).

**Behaviour**
- **Target picker** (one slow, staggered tick ~0.5 s, replacing the separate decoy / chum
  pointing): player if noticed > merfolk boy decoy > fish food cloud > prey > none. Hunting is
  just the creature's own AI chasing a different target, so every predator hunts in its own style
  (sharks circle and rush, ambushers wait and strike, morays lunge, crabs pinch).
- **Bites on prey** go through the same redirect the decoy uses: the prey takes the damage; a kill
  = blood / ghost glow puff, the prey dies with no drops, the predator is **fed** (no hunting for
  30-90 s, often leaves).
- **Fleeing**: prey near a predator that is after it bolts away (burst speed, toward cover:
  coral, kelp, burrows, crevices); crabs retreat into crevices; starfish let go and drift;
  seahorses grip and freeze; cuttlefish and squid jet and ink (the ink cloud already exists).
- **Turtles** go into their shell when anything attacks them or a shark closes in.
- **Schools** scatter from any threat (not only you): they split and bunch, a predator charging
  in takes one fish, and they regroup; a school that lost fish slowly regrows them (new fish
  fade in at its edge).
- **Territorial scuffles** (phase 3): rockfish, triggerfish, large rock crabs, port jacksons chase
  rivals of their own niche off with a few nips (never to the death).
- **Scavengers** (phase 3): a kill leaves remains for ~20 s; crabs, hermit crabs, the giant
  hermit, sea spiders, ghost lice and snails gather to pick at them.
- **Fishapedia**: an "Eats" line per creature (from its diet).

## 4. Moving like real fish (phase 4)
A pass per niche on the creatures' own AIs (keeping every script's character): bottom fish rest
on the floor between short moves, reef fish hover near rock and coral and dart into it when
startled, open-water fish cruise with gentle speed changes, anything small startles when something
fast passes, shoals keep tighter spacing, turtles / giants glide in long slow arcs. Dolphins (user, Dec 25): when curious they **play around the player** (loops, swim-bys,
riding alongside), and a pod that meets a sunfish **bats it back and forth between them for
fun** (nudges, no damage; the sunfish drifts on afterwards).

## 5. Performance rules
- Ecology decisions on a staggered ~0.5 s tick over a spatial grid of live creatures (built once
  per tick), only near the view (off-screen creatures are frozen anyway).
- At most 4 hunts at once near you; prey search radius per predator; the fed cooldown.
- No per-frame scans of all creatures; schools handle their own fish.
- Measured with `--perf` (new `eco` scenario): target < 0.5 ms a frame on the PC for the whole
  ecology, and no frame-time rise against today's numbers.

## 6. Testing
- `--eco[=<biome>]` / eco_test.bat: a watch world (creature-tank style, can't be hurt, clock
  speed x1-x5) with an overlay: niche counts vs targets, predator -> prey lines, fed / leaving
  states, fades.
- Smoke test stays green; `py catalog.py` after the manifest changes.

## 7. Phases
1. **Niches + fades + leaving**: niche / size tagging in rarity.py, new director, niche tables
   for all 11 zones, more bottom life everywhere + cave starfish, waiting creatures placed,
   Arctic night list, fade in / out, visit times, eco watch world (counts overlay), perf check.
2. **Food chain core**: target picker (merges decoy / chum), hunt / bite / kill with no drops,
   fed cooldown, flee to cover, turtles shell up, schools scatter / lose / regrow fish, jelly and
   anemone stings, overlay lines, perf check.
3. **Unique feeding**: urchin and starfish eaters, octopus grabs, moray / ambusher strikes on
   fish, eagle rays digging, penguins and belugas in schools, leatherbacks on lion's manes, sea
   spiders on anemones, territorial scuffles, scavengers, Fishapedia "Eats".
4. **Movement pass + tuning**: per-niche movement polish, dolphin behaviour (after discussing),
   number tuning from play, notes (CLAUDE.md, wiki/TODO.md, encyclopedia SYSTEMS).

## 8. Also requested (Dec 25)
- **Urchins 50% smaller** (more realistic): redraw / export at half size (art/creatures urchin
  sheets, every colour, float and mini variants; spine lengths in urchin.gd scale with them).
- **Urchin colonies**: same-colour urchins clump together instead of random colour mixes, so each
  patch reads as a colony of one type (spawn one colour per patch / nearby group in `_make`, and
  pack mini clusters by colour).
- Start Phase 1 next session (user is picking it up tomorrow).
