# Wiki to-do (batched for later)

Wiki updates are saved up here and done all together later. Add a line whenever a change needs one.

## Mining rework (2026-12-22)
- [ ] Rebuild the wiki (`py catalog.py`) so item pages pick up the new tool stats (`power` is now damage per
      swing, new `use_time`). Already done: `use_time` label in content.json `stat_labels`, Tool table column in app.js.
- [ ] Write a Mining guide page (content.json guides): block HP = hardness x 100, tiers (a tool mines its tier
      and below), break time = swings (HP / power, rounded up) x use time, shovels' soft-ground bonus, walls
      take half, mining speed bonuses shorten use time, the crack overlay.
- [ ] Tiles page: show each block's HP and tier (world.gd HARDNESS x 100 / TIER).
- [ ] Julium: cluster HP 250 (Crab Axe 2 swings, Julium / Titanium Pickaxe 3).

## Dash effect (2026-12-22)
- [ ] Mention the dash speed lines + afterimages on the controls / movement page (optional).

## Block break chips (2026-12-22)
- [ ] Optional: mention the break particles in the Mining guide.

## Item resprite batch (2026-12-22)
- [ ] Rebuild (`py catalog.py`) so the wiki shows the new tool / armour / material / accessory icons.
- [ ] Shark Fin Charm: item page (2% from every shark, +15% dash recharge); add to the accessories guide.
- [ ] Brown kelp + glowing kelp: Kelp Forest / farming guide (glowing kelp is rare, lights the dark, drops Glowing Kelp Seed;
      seed recipe 20 biog + 1 kelp seed at the Coral Platform).
- [ ] Kelp now sprouts by itself on bare Reef / Kelp Forest sand now and then (same mix, so glowing kelp can appear naturally).

## Potion standardisation
- New recipes: Cooked Mussel (5 mussels), Green Juice (10 algae + bottle), Glow Juice (20 biog + Green Juice), Fin Potion (3 shark fins + Fish Juice, 5 min), Frenzying Potion (2 Fish Juice + Fish Soul), Tide Regen Potion (Green Juice + 3 Shining Pearls + Starfish Arm, makes 1).
- Raw Urchin Flesh no longer edible; Cooked Urchin Flesh (Furnace): heals 20, Seasick 30 s.
- New Starfish Arm (35% from starfish) and Regeneration Potion (+0.7 life/s, 5 min); add the Regenerating buff to the effects page.
- Potion guide: bottle shape per potion, stopper colour = cork healing / gold buff / red wax debuff.

## Wall-mounted lights
- Building guide: torches / lanterns mount on floor, side blocks (sconce), ceilings / ropes or background walls; they re-mount or pop off when their block goes.

## Biog Balls
- Biog Ball (5 biog + 5 kelp rope -> 3, Loom) and Sticky Biog Ball (20 balls + 1 gloop -> 20, Loom): thrown lights, 1 min; sticky glows pink and sticks to blocks.
