"""Living Ocean niches (docs/ECOSYSTEM_PLAN.md): every creature's niche + size, added to its manifest
entry by rarity.tag() as `niche` and `eco_size`. A creature missing here stops the build.

Niches (what the spawner fills per zone, and who eats whom later):
  shark   big predators               hunter  predatory fish, eels, ambushers, undead
  fish    mid-water fish, squid, rays small   little loners (puffers, seahorses, blennies)
  shoal   director-spawned groups     school  world schools (fish_school.gd: prey, never spawned by niche)
  jelly   jellies                     giant   turtles, sunfish, mantas, dolphins, whales
  crust   crabs, shrimp, sea spiders, lice, blue-ringed octopus
  bottom  starfish, urchins, sea cucumbers, snails, anemones
  plankton swarms                     critter sand worms (never counted)
  young   babies / calves that spawn with a parent (never counted or chosen)
  none    bosses, boss parts, NPCs, nest babies: outside the ecosystem
Size 1 tiny / 2 small / 3 medium / 4 large / 5 huge (from the drawn size; prey must be smaller).
"""

NICHE = {
    # ---- sharks
    "greenland_shark": ("shark", 5), "greenland_shark_young": ("shark", 4), "lemon_shark": ("shark", 5),
    "hammerhead": ("shark", 5), "bull_shark": ("shark", 5), "whitetip": ("shark", 4), "blacktip_reef_shark": ("shark", 4), "lead_grey_shark": ("shark", 4),
    "nurse_shark": ("shark", 4), "port_jackson": ("shark", 4), "dogfish": ("shark", 4), "frilled_shark": ("shark", 4),
    "lanternshark": ("shark", 3),
    # ---- hunters
    "toothfish": ("hunter", 4), "wolffish": ("hunter", 4), "lingcod": ("hunter", 4), "barracuda": ("hunter", 4),
    "swordfish": ("hunter", 4), "ghost_eel": ("hunter", 4), "gulper_eel": ("hunter", 4), "grouper": ("hunter", 4),
    "grouper_young": ("hunter", 3), "lionfish": ("hunter", 3), "spikefin": ("hunter", 3), "pinktail_triggerfish": ("hunter", 3),
    "sargassum_triggerfish": ("hunter", 3), "black_triggerfish": ("hunter", 3), "rough_triggerfish": ("hunter", 3),
    "orangelined_triggerfish": ("hunter", 3), "sheephead": ("hunter", 3), "scorpionfish": ("hunter", 3),
    "moray": ("hunter", 3), "honeycomb_moray": ("hunter", 3), "midshipman": ("hunter", 3), "mangrove_snapper": ("hunter", 3),
    "fangtooth": ("hunter", 3), "moss_monster": ("hunter", 3), "icefish": ("hunter", 3), "loosejaw": ("hunter", 3),
    "deep_angler": ("hunter", 3), "ghostfish": ("hunter", 3), "octopus": ("hunter", 3), "drowned_cutlass": ("hunter", 3),
    "drowned_musket": ("hunter", 3), "dwarf_lionfish": ("hunter", 2), "rockfish": ("hunter", 2), "stonefish": ("hunter", 2),
    "sculpin": ("hunter", 2), "woolly_sculpin": ("hunter", 2), "lanternjaw": ("hunter", 2), "midnight_snapper": ("hunter", 2),
    "cookie_cutter": ("hunter", 2), "bonefish": ("hunter", 2),
    # ---- fish
    "seabass": ("fish", 4), "eagle_ray": ("fish", 4), "penguin": ("fish", 3), "flying_squid": ("fish", 3),
    "armhook_squid": ("fish", 3), "blobfish": ("fish", 3), "strawberry_squid": ("fish", 3), "parrotfish": ("fish", 3),
    "goatfish": ("fish", 3), "cuttlefish": ("fish", 3), "opaleye": ("fish", 2), "snailfish": ("fish", 2),
    "peppered_bream": ("fish", 2), "humpback_perch": ("fish", 2),
    # ---- small
    "puffer": ("small", 2), "lumpsucker": ("small", 2), "blenny": ("small", 2), "leafy_seadragon": ("small", 3),
    "pacific_seahorse": ("small", 2), "bigbelly_seahorse": ("small", 2), "knysna_seahorse": ("small", 2),
    "bartholomews_seahorse": ("small", 2), "bobtail_squid": ("small", 2), "flying_squid_baby": ("small", 2),
    "armhook_squid_baby": ("small", 2), "bobtail_squid_baby": ("small", 1),
    # ---- shoals (director groups)
    "kelp_bass": ("shoal", 3), "tang": ("shoal", 2), "red_snapper": ("shoal", 2), "alfonsino": ("shoal", 2), "highhat": ("shoal", 2),
    # ---- world schools (fish_school.gd)
    "arctic_char": ("school", 2), "cod": ("school", 2), "wrasse": ("school", 2), "damselfish": ("school", 2),
    "kelp_perch": ("school", 2), "greenling": ("school", 2), "flashlight_fish": ("school", 2), "glassy_sweeper": ("school", 2),
    "soldierfish": ("school", 2), "sergeant_major": ("school", 2), "yellowtail_jack": ("school", 2), "anthias": ("school", 2),
    "butterflyfish": ("school", 2), "moorish_idol": ("school", 2), "golden_herodant": ("school", 2), "striped_croaker": ("school", 2),
    "hatchetfish": ("school", 2), "fish_yellow": ("school", 2), "fish_orange": ("school", 2), "fish_blue": ("school", 2),
    "fish_pink": ("school", 2), "clownfish": ("school", 1), "clarks_anemonefish": ("school", 1), "cardinalfish": ("school", 1),
    "chromis": ("school", 1), "fairy_basslet": ("school", 1), "cardinal_tetra": ("school", 1), "sardine": ("school", 1),
    "pink_maomao": ("school", 1), "butterfly_perch": ("school", 1),
    "garibaldi": ("small", 2), "giant_kelpfish": ("small", 2), "swell_shark": ("shark", 3), "horn_shark": ("shark", 3),
    "senorita": ("school", 1), "capelin": ("school", 1), "herring": ("school", 1), "blue_green_damselfish": ("school", 1),
    "anchovy": ("school", 1),
    # ---- jellies
    "lions_mane": ("jelly", 4), "lions_mane_medium": ("jelly", 3), "lions_mane_small": ("jelly", 2), "moon_jelly": ("jelly", 2),
    "crystal_jelly": ("jelly", 2), "comb_jelly": ("jelly", 2), "flower_hat_jelly": ("jelly", 2), "box_jellyfish": ("jelly", 2),
    "crown_jellyfish": ("jelly", 2),
    # ---- giants
    "sea_turtle": ("giant", 5), "leatherback_turtle": ("giant", 5), "sunfish": ("giant", 5), "bumphead_sunfish": ("giant", 5),
    "manta_ray": ("giant", 5), "narwhal": ("giant", 5), "beluga": ("giant", 5), "bottlenose_dolphin": ("giant", 4),
    "spinner_dolphin": ("giant", 4), "bat_ray": ("giant", 4),
    # ---- crustaceans and other floor crawlers
    "giant_hermit": ("crust", 4), "sea_spider": ("crust", 3), "rock_crab_large": ("crust", 3), "mantis_shrimp": ("crust", 3),
    "ghost_louse_large": ("crust", 3), "sea_spider_young": ("crust", 2), "rock_crab": ("crust", 2), "rock_crab_red": ("crust", 2),
    "rock_crab_purple": ("crust", 2), "rock_crab_hermit": ("crust", 2), "blue_ringed_octopus": ("crust", 2),
    "ghost_louse": ("crust", 2), "rock_crab_pebble": ("crust", 1),
    # ---- bottom dwellers
    "thornsnake_star": ("bottom", 3), "granulosa_star": ("bottom", 2), "granulosa_star_glow": ("bottom", 2),
    "reticulated_star": ("bottom", 2), "reticulated_star_glow": ("bottom", 2), "mosaic_star": ("bottom", 2),
    "mosaic_star_glow": ("bottom", 2), "abyssal_star_glow": ("bottom", 2), "blue_star": ("bottom", 2), "blue_star_glow": ("bottom", 2),
    "sea_cucumber": ("bottom", 2), "reef_snail": ("bottom", 2), "arctic_anemone": ("bottom", 2),
    "urchin_mini": ("bottom", 1), "urchin_glow": ("bottom", 1),
    # ---- plankton, critters
    "plankton": ("plankton", 1), "sea_angel": ("plankton", 1), "krill": ("plankton", 1), "sand_worm": ("critter", 2),
    # ---- young (spawn with a parent)
    "sea_turtle_baby": ("young", 3), "leatherback_baby": ("young", 3), "bottlenose_dolphin_calf": ("young", 3),
    "spinner_dolphin_calf": ("young", 3), "beluga_calf": ("young", 4), "royal_narwhal_calf": ("young", 4),
    # ---- outside the ecosystem
    "king_crabnaut": ("none", 5), "crab_knight": ("none", 4), "dark_goliath": ("none", 5), "dark_grouper_baby": ("none", 3),
    "dead_swarm": ("none", 5), "damned_fish": ("none", 3), "wrecked_mini": ("none", 2), "vengeful_snapper": ("none", 3),
    "narwhal_king": ("none", 5), "reef_colossus": ("none", 5), "seap": ("none", 5), "seap_probe": ("none", 2),
    "voltwing": ("none", 5), "merfolk_boy": ("none", 2),
    # blue water (pelagic.py): its own layer, run by pelagic.gd, not by the niche tables
    "mackerel": ("pelagic", 1), "skipjack_tuna": ("pelagic", 2), "flying_fish": ("pelagic", 1), "mahi_juvenile": ("pelagic", 1),
    "yellowfin_tuna": ("pelagic_hunter", 3), "mahi_mahi": ("pelagic_hunter", 3), "mako_shark": ("pelagic_hunter", 4),
    "thresher_shark": ("pelagic_hunter", 4), "blue_marlin": ("pelagic_hunter", 5), "black_marlin": ("pelagic_hunter", 5),
    "sailfish": ("pelagic_hunter", 4), "tiger_shark": ("pelagic_hunter", 5), "krill_school": ("pelagic", 1),
}

# urchins and kelp crabs come in sizes: the size letter at the end of the name sets the size
SIZED = {"urchin": ("bottom", {"s": 1, "m": 1, "l": 2}), "urchin_float": ("bottom", {"s": 1, "m": 1, "l": 2}),
         "crab": ("crust", {"s": 1, "m": 2, "l": 2})}


# Threat: class + points, so every area keeps its difficulty. Classes (each gets its own zone budget):
#   hostile    comes for you unprovoked: hunters, ambushers / territorial fish that strike when you're close
#              (rockfish, stonefish, lingcod, grouper), the big stinging lion's manes
#   defensive  leaves you alone until you hit it, then fights back (creature disposition "passive":
#              whitetips, nurse sharks, rays incl. the manta, narwhals, puffers, the shoals)
#   passive    never attacks (disposition "friendly"; small jellies only sting on touch)
# Points = how much of the budget one costs: 0 free, 1 weak ... 4 deadly. Swarm creatures that come in numbers
# in their own habitat (bonefish in bone caves, ghost lice) stay cheap so their spot can fill up; the numbers
# are the danger. Young / schools / none are 0 and never counted.
THREAT = {
    "arctic_anemone": ("passive", 1),
    "bull_shark": ("hostile", 4), "frilled_shark": ("hostile", 4), "giant_hermit": ("hostile", 4), "greenland_shark": ("hostile", 4),
    "hammerhead": ("hostile", 4), "lemon_shark": ("hostile", 4), "blue_ringed_octopus": ("hostile", 3), "deep_angler": ("hostile", 3),
    "drowned_cutlass": ("hostile", 3), "drowned_musket": ("hostile", 3), "greenland_shark_young": ("hostile", 3), "grouper": ("hostile", 3),
    "lingcod": ("hostile", 3), "mantis_shrimp": ("hostile", 3), "moss_monster": ("hostile", 3), "octopus": ("hostile", 3),
    "port_jackson": ("hostile", 3), "sea_spider": ("hostile", 3), "swordfish": ("hostile", 3), "toothfish": ("hostile", 3),
    "wolffish": ("hostile", 3), "barracuda": ("hostile", 2), "black_triggerfish": ("hostile", 2), "bonefish": ("hostile", 2),
    "dwarf_lionfish": ("hostile", 2), "fangtooth": ("hostile", 2), "flying_squid": ("hostile", 2), "ghost_eel": ("hostile", 2),
    "ghost_louse_large": ("hostile", 2), "ghostfish": ("hostile", 2), "grouper_young": ("hostile", 2), "gulper_eel": ("hostile", 2),
    "honeycomb_moray": ("hostile", 2), "icefish": ("hostile", 2), "lanternjaw": ("hostile", 2), "lanternshark": ("hostile", 2),
    "lionfish": ("hostile", 2), "lions_mane": ("hostile", 2), "loosejaw": ("hostile", 2), "mangrove_snapper": ("hostile", 2),
    "midnight_snapper": ("hostile", 2), "midshipman": ("hostile", 2), "moray": ("hostile", 2), "orangelined_triggerfish": ("hostile", 2),
    "pinktail_triggerfish": ("hostile", 2), "rockfish": ("hostile", 2), "rough_triggerfish": ("hostile", 2), "sargassum_triggerfish": ("hostile", 2),
    "scorpionfish": ("hostile", 2), "sculpin": ("hostile", 2), "sea_spider_young": ("hostile", 2), "sheephead": ("hostile", 2),
    "spikefin": ("hostile", 2), "stonefish": ("hostile", 2), "woolly_sculpin": ("hostile", 2), "bobtail_squid": ("hostile", 1),
    "bobtail_squid_baby": ("hostile", 1), "cookie_cutter": ("hostile", 1), "flying_squid_baby": ("hostile", 1), "ghost_louse": ("hostile", 1),
    "lions_mane_medium": ("hostile", 1), "lions_mane_small": ("hostile", 1), "strawberry_squid": ("hostile", 1), "sand_worm": ("hostile", 0),
    "beluga": ("passive", 4), "bumphead_sunfish": ("passive", 4), "leatherback_turtle": ("passive", 4), "manta_ray": ("defensive", 4),
    "narwhal": ("defensive", 4), "sunfish": ("passive", 4), "bat_ray": ("defensive", 3), "bottlenose_dolphin": ("passive", 3),
    "lead_grey_shark": ("defensive", 3), "nurse_shark": ("defensive", 3), "sea_turtle": ("passive", 3), "spinner_dolphin": ("passive", 3),
    "whitetip": ("defensive", 3), "blacktip_reef_shark": ("hostile", 3), "box_jellyfish": ("passive", 2), "dogfish": ("passive", 2), "eagle_ray": ("passive", 2),
    "kelp_bass": ("defensive", 2), "rock_crab_large": ("passive", 2), "seabass": ("passive", 2), "alfonsino": ("defensive", 1),
    "armhook_squid": ("passive", 1), "armhook_squid_baby": ("passive", 1), "bartholomews_seahorse": ("passive", 1), "bigbelly_seahorse": ("passive", 1),
    "blenny": ("passive", 1), "blobfish": ("passive", 1), "blue_star": ("passive", 1), "blue_star_glow": ("passive", 1),
    "comb_jelly": ("passive", 1), "crown_jellyfish": ("passive", 1), "crystal_jelly": ("passive", 1), "cuttlefish": ("passive", 1),
    "flower_hat_jelly": ("passive", 1), "goatfish": ("passive", 1), "granulosa_star_glow": ("passive", 1), "highhat": ("defensive", 1),
    "humpback_perch": ("passive", 1), "knysna_seahorse": ("passive", 1), "leafy_seadragon": ("passive", 1), "lumpsucker": ("passive", 1),
    "moon_jelly": ("passive", 1), "mosaic_star_glow": ("passive", 1), "abyssal_star_glow": ("passive", 1), "opaleye": ("passive", 1), "pacific_seahorse": ("passive", 1),
    "penguin": ("passive", 1), "peppered_bream": ("passive", 1), "red_snapper": ("defensive", 1), "reef_snail": ("passive", 1),
    "reticulated_star_glow": ("passive", 1), "rock_crab_hermit": ("passive", 1), "rock_crab_orange": ("passive", 1), "rock_crab_pebble": ("passive", 1),
    "rock_crab_purple": ("passive", 1), "rock_crab_red": ("passive", 1), "snailfish": ("passive", 1), "tang": ("defensive", 1),
    "thornsnake_star": ("passive", 1), "urchin_glow": ("passive", 1), "krill": ("passive", 0), "sea_angel": ("passive", 0),
    "crab": ("passive", 1), "granulosa_star": ("passive", 1), "mosaic_star": ("passive", 1), "parrotfish": ("passive", 1),
    "plankton": ("passive", 0), "puffer": ("defensive", 1), "reticulated_star": ("passive", 1), "sea_cucumber": ("passive", 1),
    "urchin": ("passive", 1), "urchin_float": ("passive", 1), "urchin_mini": ("passive", 0),
    "mackerel": ("passive", 0), "skipjack_tuna": ("passive", 0), "flying_fish": ("passive", 0), "mahi_juvenile": ("passive", 0),
    "yellowfin_tuna": ("defensive", 2), "mahi_mahi": ("hostile", 2), "mako_shark": ("hostile", 3),
    "thresher_shark": ("hostile", 3), "blue_marlin": ("hostile", 3), "black_marlin": ("hostile", 3), "sailfish": ("hostile", 3),
    "krill_school": ("passive", 0), "tiger_shark": ("hostile", 4),
    "garibaldi": ("passive", 1), "giant_kelpfish": ("passive", 1), "swell_shark": ("defensive", 2), "horn_shark": ("defensive", 2),
}


# Height layers (open water above the seabed, in tiles: [lowest, highest]) so the water column is layered:
# bottom huggers, reef fish round the coral, mid-water hunters, rays / sunfish / jellies up high. A creature
# steers back into its layer while calm (chasing, fleeing and lunging take it anywhere) and spawns inside it.
# Floor walkers, ambushers that rest on the bottom, burrowers, babies (they follow a parent) have none.
# Only on the surface (in caves the cave decides), and always kept under the ice.
LAYER = {
    # sharks: bottom sharks rest low, reef sharks patrol the middle, the big pelagics ride high
    "nurse_shark": [1, 4], "port_jackson": [1, 5], "dogfish": [1, 6], "lemon_shark": [2, 10], "greenland_shark": [2, 12],
    "greenland_shark_young": [2, 12], "whitetip": [4, 14], "blacktip_reef_shark": [3, 12], "lead_grey_shark": [6, 18], "bull_shark": [6, 20],
    "frilled_shark": [8, 24], "hammerhead": [12, 28],
    # hunters
    "wolffish": [1, 6], "sculpin": [1, 5], "woolly_sculpin": [1, 5], "dwarf_lionfish": [1, 6], "lionfish": [1, 7],
    "ghost_eel": [2, 10], "sheephead": [2, 10], "pinktail_triggerfish": [3, 10], "sargassum_triggerfish": [3, 10],
    "black_triggerfish": [3, 10], "rough_triggerfish": [3, 10], "orangelined_triggerfish": [3, 10], "spikefin": [3, 10],
    "midnight_snapper": [3, 12], "mangrove_snapper": [3, 12], "icefish": [3, 12], "toothfish": [3, 14],
    "lanternjaw": [6, 20], "ghostfish": [6, 20], "fangtooth": [10, 26], "barracuda": [14, 28], "cookie_cutter": [14, 32],
    "swordfish": [18, 34],
    # fish
    "goatfish": [1, 4], "cuttlefish": [1, 6], "snailfish": [1, 6], "parrotfish": [2, 8], "opaleye": [3, 12],
    "eagle_ray": [3, 12], "seabass": [6, 18], "armhook_squid": [20, 64], "penguin": [30, 82], "flying_squid": [40, 82],
    # small
    "pacific_seahorse": [1, 5], "knysna_seahorse": [1, 5], "bigbelly_seahorse": [1, 5], "bartholomews_seahorse": [1, 5],
    "leafy_seadragon": [1, 6], "bobtail_squid": [1, 5], "puffer": [2, 9],
    # shoals
    "highhat": [2, 8], "tang": [4, 14], "kelp_bass": [4, 14], "red_snapper": [6, 18],
    # jellies
    "flower_hat_jelly": [3, 12], "box_jellyfish": [6, 18], "lions_mane": [8, 28], "lions_mane_medium": [8, 28],
    "lions_mane_small": [8, 28], "comb_jelly": [10, 26], "crown_jellyfish": [10, 24], "moon_jelly": [14, 32],
    "crystal_jelly": [18, 36],
    # giants
    "sea_turtle": [8, 24], "beluga": [12, 72], "bat_ray": [10, 24], "leatherback_turtle": [14, 34], "narwhal": [16, 34],
    "bottlenose_dolphin": [16, 38], "spinner_dolphin": [16, 38], "bumphead_sunfish": [18, 36], "manta_ray": [20, 38],
    "sunfish": [22, 40],
    # blue water: above everything else (the seabed is ~74 tiles down at the Reef; ~10 tiles clear of reef life)
    "mackerel": [50, 72], "skipjack_tuna": [48, 72], "flying_fish": [62, 76], "mahi_juvenile": [58, 76],
    "yellowfin_tuna": [46, 72], "mahi_mahi": [46, 74], "mako_shark": [44, 70], "thresher_shark": [46, 70],
    "blue_marlin": [46, 74], "black_marlin": [46, 74], "sailfish": [50, 74],
    "krill_school": [56, 84], "tiger_shark": [54, 76],         # the Arctic top layer, just under the ice (its seabed sits deeper)
}


def layer_of(e):
    """[lo, hi] tiles above the seabed, or None."""
    return LAYER.get(e["name"]) or LAYER.get(e.get("group", ""))


# Diets (Living Ocean part 7, hunting): what a predator hunts (prey kinds), how far it looks for prey (r, px)
# and the biggest prey size it takes (max; default = its own size - 1; fish_max = a smaller cap for fish).
# Appetite: meals [min, max] it eats before it's full (default 1-2), rest [min, max] seconds between meals
# until then (default 4-10), full [min, max] seconds of rest once full (default eco_hunt FED 30-60). Sharks keep going: 3-5 kills a couple of seconds apart, then full. Prey must be smaller than the
# predator. Reef first; other biomes' hunters are added when their biome is done.
DIET = {
    "whitetip": dict(kinds=["fish", "octopus"], r=170, meals=[3, 5], rest=[1, 4]),
    "blacktip_reef_shark": dict(kinds=["fish", "octopus"], r=160, meals=[3, 5], rest=[1, 4]), "lead_grey_shark": dict(kinds=["fish", "octopus"], r=170, meals=[3, 5], rest=[1, 4]),
    "frilled_shark": dict(kinds=["fish", "octopus"], r=150, meals=[3, 5], rest=[1, 4]),
    "moray": dict(kinds=["fish", "crab", "octopus"], r=48), "honeycomb_moray": dict(kinds=["fish", "crab", "octopus"], r=48),
    "pinktail_triggerfish": dict(kinds=["urchin", "crab", "snail", "fish"], r=150, fish_max=1),
    "sargassum_triggerfish": dict(kinds=["urchin", "crab", "snail", "fish"], r=150, fish_max=1),
    "black_triggerfish": dict(kinds=["urchin", "crab", "snail", "fish"], r=150, fish_max=1),
    "rough_triggerfish": dict(kinds=["urchin", "crab", "snail", "fish"], r=150, fish_max=1),
    "orangelined_triggerfish": dict(kinds=["urchin", "crab", "snail", "fish"], r=150, fish_max=1),
    "dwarf_lionfish": dict(kinds=["fish"], r=120),
    "puffer": dict(kinds=["crab", "snail", "urchin"], r=120),
    "mantis_shrimp": dict(kinds=["crab", "snail", "fish"], r=80),
    "lanternjaw": dict(kinds=["fish"], r=130),
    "bottlenose_dolphin": dict(kinds=["fish"], r=160, meals=[2, 4], rest=[2, 6]), "spinner_dolphin": dict(kinds=["fish"], r=160, meals=[2, 4], rest=[2, 6]),
    "sunfish": dict(kinds=["jelly"], r=140), "bumphead_sunfish": dict(kinds=["jelly"], r=140),
    "goatfish": dict(kinds=["crab"], r=90, max=1),
    "sea_turtle": dict(kinds=["jelly"], r=110), "leatherback_turtle": dict(kinds=["jelly"], r=140),
    "yellowfin_tuna": dict(kinds=["fish"], r=260, max=2, meals=[3, 5], rest=[1, 4], full=[12, 25]),
    "mahi_mahi": dict(kinds=["fish"], r=260, max=1, meals=[3, 5], rest=[1, 4], full=[12, 25]),
    "mako_shark": dict(kinds=["fish"], r=280, max=3, meals=[3, 6], rest=[1, 3], full=[15, 30]),
    "thresher_shark": dict(kinds=["fish"], r=240, max=2, meals=[2, 4], rest=[2, 5], full=[15, 30]),
    "manta_ray": dict(kinds=["fish"], r=150, max=1, meals=[2, 4], rest=[3, 8]),
    # tiger shark: eats anything up top, constantly (bull sharks stay low and out of it); makos fight back
    "tiger_shark": dict(kinds=["fish", "giant", "shark", "squid", "octopus", "jelly", "turtle"], r=300, max=4,
                        meals=[6, 10], rest=[0.5, 2], full=[3, 6], skip=["bull_shark"]),
    # bottom feeders (part 11) and special diets (part 13): only creature.gd / predator.gd AIs (they chase
    # the hunt mark); penguins, narwhals, greenland sharks, sea spiders and the octopus need their own support
    "port_jackson": dict(kinds=["urchin", "crab"], r=120), "sheephead": dict(kinds=["urchin", "crab"], r=120),
    "eagle_ray": dict(kinds=["crab", "snail"], r=120), "nurse_shark": dict(kinds=["crab", "octopus", "fish"], r=140),
    "wolffish": dict(kinds=["urchin", "crab", "starfish"], r=140), "blue_ringed_octopus": dict(kinds=["crab"], r=70),
    "lingcod": dict(kinds=["fish", "crab", "octopus"], r=60), "stonefish": dict(kinds=["fish"], r=40), "scorpionfish": dict(kinds=["fish"], r=60, ambush=True),
    "beluga": dict(kinds=["krill", "fish", "squid"], r=180, meals=[3, 5], rest=[2, 6]),
    # Arctic (Living Ocean): krill feed the top layer; squid in the middle of the chain
    "penguin": dict(kinds=["krill", "fish"], r=160, max=1, meals=[3, 6], rest=[1, 3]),
    "narwhal": dict(kinds=["squid", "fish"], r=170, max=2, meals=[2, 3], rest=[3, 8]),
    "greenland_shark": dict(kinds=["fish", "squid", "crab", "octopus", "spider", "starfish", "urchin", "jelly"], r=180,
                            max=3, meals=[2, 4], rest=[4, 10]),
    "greenland_shark_young": dict(kinds=["fish", "squid", "crab", "spider"], r=140),
    "flying_squid": dict(kinds=["krill", "fish"], r=110, fish_max=1, meals=[3, 5], rest=[1, 3]),
    "flying_squid_baby": dict(kinds=["krill"], r=70), "armhook_squid": dict(kinds=["krill"], r=100, meals=[3, 6], rest=[1, 3]),
    "armhook_squid_baby": dict(kinds=["krill"], r=60),
    "bobtail_squid": dict(kinds=["krill", "shrimp"], r=70, ambush=True), "bobtail_squid_baby": dict(kinds=["krill"], r=50),
    "icefish": dict(kinds=["krill", "fish"], r=110, max=1), "sculpin": dict(kinds=["crab", "shrimp", "fish"], r=60, ambush=True),
    "woolly_sculpin": dict(kinds=["crab", "shrimp", "fish"], r=60, max=1, ambush=True),
    "sea_spider": dict(kinds=["anemone"], r=90, sip=True), "sea_spider_young": dict(kinds=["anemone"], r=70, sip=True),
    "lemon_shark": dict(kinds=["fish", "octopus"], r=180, meals=[3, 5], rest=[1, 4]),
    "hammerhead": dict(kinds=["fish", "octopus"], r=180, meals=[3, 5], rest=[1, 4]),
    "bull_shark": dict(kinds=["fish", "octopus"], r=180, meals=[3, 5], rest=[1, 4]),
    "barracuda": dict(kinds=["fish"], r=150),
    "grouper": dict(kinds=["fish", "crab"], r=80), "lanternshark": dict(kinds=["fish"], r=150),
    "loosejaw": dict(kinds=["fish"], r=90), "deep_angler": dict(kinds=["fish"], r=90),
    "mangrove_snapper": dict(kinds=["crab", "fish"], r=100, fish_max=1), "midshipman": dict(kinds=["fish"], r=50),
    "cuttlefish": dict(kinds=["crab", "fish"], r=70, max=1, ambush=True), "toothfish": dict(kinds=["fish", "squid"], r=140, max=3),
    # Kelp Forest (Living Ocean): a calm forest where bigger fish pick off the smaller ones
    "seabass": dict(kinds=["fish"], r=130, meals=[2, 3], rest=[3, 8]), "kelp_bass": dict(kinds=["fish"], r=100, max=1),
    "horn_shark": dict(kinds=["crab"], r=110), "swell_shark": dict(kinds=["fish", "crab"], r=60, max=1, ambush=True),
    "rockfish": dict(kinds=["fish"], r=60, max=1, ambush=True), "dogfish": dict(kinds=["fish"], r=110, max=2),
}


def diet_of(e):
    d = DIET.get(e["name"]) or DIET.get(e.get("group", ""))
    if not d:
        return None
    d = dict(d)
    d.setdefault("max", max(1, e["eco_size"] - 1))
    return d


def prey_kind(e):
    """What a creature is as food: fish / crab / shrimp / octopus / urchin / snail / starfish / jelly / ..."""
    n, g, ni = e["name"], e.get("group", ""), e["niche"]
    if "octopus" in n:
        return "octopus"
    if "krill" in n:
        return "krill"
    if n == "penguin":
        return "bird"          # nothing in the Arctic hunts the penguins
    if "squid" in n:
        return "squid"
    if n.startswith("drowned") or n in ("moss_monster",):
        return "other"
    if ni in ("fish", "small", "shoal", "school", "hunter", "pelagic", "pelagic_hunter"):
        return "fish"
    if ni == "crust":
        if "crab" in n or "crab" in g or "hermit" in n:
            return "crab"
        return {"mantis_shrimp": "shrimp", "sea_spider": "spider", "sea_spider_young": "spider"}.get(n, "louse")
    if ni == "bottom":
        if "urchin" in n or "urchin" in g:
            return "urchin"
        if "snail" in n:
            return "snail"
        if "star" in n or "star" in g:
            return "starfish"
        return "cucumber" if "cucumber" in n else "anemone"
    return ni          # jelly / giant / shark / plankton / young / critter / none


def threat_of(e):
    """(class, points) for a manifest entry."""
    n, g = e["name"], e.get("group", "")
    if e["niche"] in ("none", "young", "school"):
        return "none", 0
    for k in (n, g):
        if k in THREAT:
            return THREAT[k]
    raise KeyError(f"creature {n!r} has no threat: add it to THREAT in art/creatures/niches.py")


def niche_of(e):
    """(niche, size) for a manifest entry: by name, then sized group, then group."""
    n, g = e["name"], e.get("group", "")
    if n in NICHE:
        return NICHE[n]
    if g in SIZED:
        niche, sizes = SIZED[g]
        return niche, sizes.get(n.rsplit("_", 1)[-1], 2)
    if g in NICHE:
        return NICHE[g]
    raise KeyError(f"creature {n!r} has no niche: add it to art/creatures/niches.py")


# Grazers (Living Ocean part 11): they drop to the seabed now and then and peck at it a few times,
# kicking up sand (eco_hunt.gd graze). Only creature.gd AIs that chase (not crawlers).
GRAZE = {"parrotfish", "goatfish", "opaleye", "humpback_perch", "peppered_bream", "sheephead", "mangrove_snapper"}


def grazes(e):
    return e["name"] in GRAZE or e.get("group", "") in GRAZE

