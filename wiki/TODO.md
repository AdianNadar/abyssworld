# Wiki to-do (batched for later)

Wiki updates are saved up here and done all together later. Add a line whenever a change needs one.

(Everything up to the chest revamp, the new accessories, the environment and the blood setting was done on 2026-12-23.)

- Crab Axe is now a sure drop from King Crabnaut (boss drops page / crab guide); beating him posts "The caverns sparkle...".
- Royal Narwhal Calf (Narwhal King summon) spawns before the Goliath too: 1 in 8 Arctic pods, 1 in 4 after. Update the progression guide ("fight them in either order" text) and the Narwhal King boss guide.
- Turtle Launcher needs no ammo (weapons Ammo text already fixed).
- Brain coral rubble, the sea grass layer (Kelp thick above + below ground, Reef patches), bleached coral + surface bones in the Wrecks, treasure glints (ores, julium, crystals, chests, shown in the dark): add to the world / look & feel pages.
- Coral layer is live in Reef / Rocky / Arctic: check in-game look, tune density (wiki: coral types page)

- Surface fish batch (2026-12-24): art/creatures/surface_fish.py (19 fish: Rocky sheephead/lingcod/parrotfish/eagle ray/cuttlefish/goatfish + tetra/sergeant major/jack schools; Reef anthias/butterflyfish/moorish idol; Kelp sardine/senorita/opaleye; Arctic capelin/herring/snailfish). Check biome pages list them; passive_cap now 48.
- Starfish redo (2026-12-24): old sea stars replaced by granulosa / reticulated / mosaic / blue starfish (+ glows); check Rocky biome text in content.json and the Starfish Arm source.
- Fish batch 2 (2026-12-24): new reef/arctic schools, croaker, bream, humpback perch, lead grey shark, mantis shrimp, thornsnake starfish, 3 puffer species, seahorse redo.
- Sharks redrawn (sharks.py): check Fishapedia shark entries / encyclopedia images; bull shark scar skins.
- Dolphin redo: bottlenose / spinner / beluga + calves (dolphins.py); walrus removed. Seahorses: 4 new species (seahorses.py), old seahorse_* gone.
- New hunters (midshipman, mangrove snapper, fangtooth) + sea bass snap: add to wiki once placed.
- Triggerfish batch (6) replaced spikefin + midnight snapper in spawns.
- Arctic squid x3 (+babies) + toothfish: wiki once placed.
- Blue-ringed octopus + scorpionfish in Rocky caves.
- Hatchetfish schools in the Wrecks.
- Jellies batch: crystal / comb / flower hat / box / crown jellies, lion's mane medium + small (broods); lanternjaw is now "Lanternfish" (cave + night surface); cuttlefish redrawn; moon jellies no longer in the Arctic.
- Sunfish redo: ocean + bumphead sunfish, 3 sizes, bitten looks, blazing true forms with sun rays.
- Clark's anemonefish (rare Rocky school).
- Morays: green moray + honeycomb moray, now hidden ambushers (snout peeking out).
- Turtles: green sea turtle redrawn, new leatherback turtle, babies for both (follow an adult). Creature pages / Fishapedia notes.
- Manta ray now fights back when hit (disposition passive, 30 dmg); creature niches / threat classes (hostile / defensive / passive) could show on creature pages.
- Fishapedia 'Eats' row is live (manifest eats + graze): show it on creature pages too.
- Blue water (pelagic.json): sailfish (new; zips across, 45 dmg), marlins + swordfish now zip across instead of hunting; mahi-mahi / threshers attack when close (stay in their layer), makos follow you; mackerel, skipjack tuna, flying fish, juvenile mahi-mahi schools; yellowfin tuna, mahi-mahi, mako + thresher sharks, blue + black marlin (marlin 60 / 70 dmg); sargassum rafts. Creature pages + a blue water section on the biome pages.
- Living Ocean behaviours (hunting, ambushes, grazing, stings, scavengers, scuffles, dolphins at play): a 'Living Ocean' guide page.

- World is 10 rows taller (new worlds): world / biome pages mentioning depths. Dolphin pods 1 / 3 / 5, bigger pods in the blue water by day.
- Arctic Living Ocean: new broken ice sheet + icebergs, krill_school (Fishapedia group krill) and who eats it, squids (flying / armhook / bobtail), toothfish, sea spiders in caves sipping anemones, harder nights. Arctic biome summary in content.json needs the new ice description.
- Rocky Living Ocean: surface cave complexes (stacked levels, shaft down to the tunnels), new background, blacktip reef shark, urchin / crab food chain, more ambushers, cave life (morays, lingcod, blennies, schools). Rocky biome summary in content.json. Rocky caves are crowded with crustaceans + urchin colonies, Port Jacksons on the tunnel floors.
- Kelp Living Ocean: calm forest, fish eat smaller fish, turtles near the top, no urchins, Kelp Garden trio (midshipman / mangrove snapper / giant sea bass) placed surface + caves, harder nights. Kelp biome summary in content.json.
- Creature pathing (nav.gd): creatures route round rock and spread out (systems page).
- Kelp life: new creatures garibaldi, swell shark, horn shark, giant kelpfish, pink maomao, butterfly perch (Fishapedia text from descs); busier Kelp caves.
- Wrecks blue water: tiger shark (new), small grey schools, shark fights; pelagic rafts removed.
- Dark Caverns: Abyssal starfish (glowing cyan) + comb jellies uncommon.
