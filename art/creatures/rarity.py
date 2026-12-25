"""Creature rarity tiers. Every creature manifest entry gets a `rarity` from here (by its name,
else its Fishapedia group); a creature without one stops the build, so new creatures must be
given a tier.

  common      everywhere in its biome, seen all the time
  uncommon    regular, but you won't meet one every minute
  rare        an encounter you notice
  super_rare  a real find
  hidden      secret creatures (only under special conditions)
  unique      bosses and minibosses: one of a kind
"""

TIERS = ["common", "uncommon", "rare", "super_rare", "hidden", "unique"]
TIER_NAMES = {"common": "Common", "uncommon": "Uncommon", "rare": "Rare", "super_rare": "Super Rare",
              "hidden": "Hidden", "unique": "Unique"}

RARITY = {
    # common
    "fish_yellow": "common", "fish_orange": "common", "fish_blue": "common", "fish_pink": "common",
    "puffer": "common", "wrasse": "common", "damselfish": "common", "kelp_perch": "common", "crab": "common",
    "clownfish": "common", "clarks_anemonefish": "rare", "blenny": "common", "rock_crab": "common", "rock_crab_red": "common",
    "rock_crab_pebble": "common", "rock_crab_purple": "common", "rock_crab_hermit": "common", "seastar": "common",
    "urchin": "common", "urchin_float": "common", "penguin": "common", "arctic_char": "common", "cod": "common",
    "red_snapper": "common", "tang": "common", "reef_snail": "common", "cardinalfish": "common", "chromis": "common",
    "fairy_basslet": "common", "ghost_louse": "common", "greenling": "common", "sea_cucumber": "common",
    "plankton": "common", "krill": "common", "krill_school": "common", "sea_angel": "common", "lumpsucker": "common",
    "arctic_anemone": "common", "kelp_bass": "common", "sand_worm": "common", "urchin_mini": "common",
    "lanternshark": "common", "loosejaw": "common", "alfonsino": "common", "dark_grouper_baby": "uncommon",
    # uncommon
    "spikefin": "uncommon", "lanternjaw": "uncommon", "dogfish": "uncommon", "rockfish": "uncommon",
    "seabass": "uncommon", "lionfish": "uncommon", "stonefish": "uncommon", "rock_crab_large": "uncommon", "giant_hermit": "rare",
    "lions_mane": "uncommon", "sea_spider_young": "uncommon", "ghostfish": "uncommon", "barracuda": "uncommon", "swordfish": "uncommon",
    "drowned_cutlass": "uncommon", "drowned_musket": "uncommon", "blue_ringed_octopus": "rare", "hatchetfish": "common", "flying_squid": "common", "flying_squid_baby": "common", "armhook_squid": "common", "armhook_squid_baby": "common", "bobtail_squid": "uncommon", "bobtail_squid_baby": "uncommon", "toothfish": "uncommon", "pinktail_triggerfish": "common", "sargassum_triggerfish": "common", "dwarf_lionfish": "common", "black_triggerfish": "common", "rough_triggerfish": "common", "orangelined_triggerfish": "uncommon", "midshipman": "common", "mangrove_snapper": "common", "fangtooth": "common", "pacific_seahorse": "uncommon", "bigbelly_seahorse": "uncommon", "knysna_seahorse": "uncommon", "bartholomews_seahorse": "rare", "moray": "uncommon", "honeycomb_moray": "uncommon",
    "ghost_eel": "uncommon", "bonefish": "uncommon", "grouper_young": "uncommon", "moss_monster": "uncommon",
    "wolffish": "uncommon", "octopus": "uncommon",
    "gulper_eel": "uncommon", "strawberry_squid": "uncommon", "manta_ray": "uncommon",
    # rare
    "royal_narwhal_calf": "super_rare", "narwhal_king": "unique", "reef_colossus": "unique", "seap": "unique", "seap_probe": "rare",
    "sunfish": "rare", "bumphead_sunfish": "rare", "bottlenose_dolphin": "rare", "bottlenose_dolphin_calf": "rare", "spinner_dolphin": "rare", "spinner_dolphin_calf": "rare", "beluga": "rare", "beluga_calf": "rare", "narwhal": "rare", "sea_spider": "rare", 
    "bull_shark": "rare", "whitetip": "rare", "blacktip_reef_shark": "uncommon", "grouper": "rare", "ghost_louse_large": "rare",
    "greenland_shark_young": "rare", "sea_turtle": "rare", "sea_turtle_baby": "rare", "leatherback_turtle": "rare", "leatherback_baby": "rare", "nurse_shark": "rare",
    # night (8 PM - 6 AM)
    "flashlight_fish": "common", "glassy_sweeper": "common", "soldierfish": "common", "highhat": "common",
    "moon_jelly": "common", "crystal_jelly": "uncommon", "comb_jelly": "common", "flower_hat_jelly": "uncommon",
    "box_jellyfish": "uncommon", "crown_jellyfish": "uncommon", "lions_mane_medium": "common", "lions_mane_small": "common", "midnight_snapper": "uncommon", "sculpin": "uncommon", "woolly_sculpin": "uncommon",
    "icefish": "uncommon", "scorpionfish": "uncommon", "bat_ray": "uncommon", "cookie_cutter": "uncommon",
    "port_jackson": "uncommon", "lemon_shark": "rare", "urchin_glow": "rare", "seastar_glow": "rare",
    "hammerhead": "rare", "deep_angler": "rare", "frilled_shark": "super_rare", "leafy_seadragon": "super_rare",
    # super rare
    "greenland_shark": "super_rare", "blobfish": "super_rare",
    # hidden: only appear in boss fights (King Crabnaut; The Dead Swarm)
    "crab_knight": "hidden", "damned_fish": "hidden", "wrecked_mini": "hidden", "vengeful_snapper": "hidden",
    # unique: bosses
    "king_crabnaut": "unique", "dead_swarm": "unique", "dark_goliath": "unique", "voltwing": "unique",
    # surface fish batch (art/creatures/surface_fish.py)
    "cardinal_tetra": "common", "sergeant_major": "common", "yellowtail_jack": "common", "anthias": "common",
    "garibaldi": "common", "swell_shark": "uncommon", "horn_shark": "uncommon", "giant_kelpfish": "uncommon",
    "pink_maomao": "common", "butterfly_perch": "common",
    "butterflyfish": "common", "moorish_idol": "common", "sardine": "common", "senorita": "common", "capelin": "common",
    "herring": "common", "goatfish": "common", "opaleye": "common", "snailfish": "common", "parrotfish": "common",
    "sheephead": "common", "cuttlefish": "uncommon", "eagle_ray": "uncommon", "lingcod": "uncommon",
    # blue water (art/creatures/pelagic.py)
    "mackerel": "common", "skipjack_tuna": "common", "flying_fish": "common", "mahi_juvenile": "common",
    "yellowfin_tuna": "uncommon", "mahi_mahi": "uncommon", "mako_shark": "rare", "thresher_shark": "rare", "tiger_shark": "uncommon",
    "blue_marlin": "rare", "black_marlin": "rare", "sailfish": "uncommon",
    "blue_green_damselfish": "common", "golden_herodant": "rare", "anchovy": "common", "striped_croaker": "common",
    "peppered_bream": "common", "humpback_perch": "common", "lead_grey_shark": "rare", "thornsnake_star": "common",
    "puffer": "common", "mantis_shrimp": "rare",
    # starfish (art/creatures/starfish.py)
    "granulosa_star": "common", "reticulated_star": "common", "mosaic_star": "common", "blue_star": "rare",
    "granulosa_star_glow": "rare", "reticulated_star_glow": "rare", "mosaic_star_glow": "rare", "abyssal_star_glow": "common",
    "blue_star_glow": "super_rare",
    # unique: NPCs (one of each per world)
    "merfolk_boy": "unique",
}


# Drops shared by a whole family, added to each member's drop table here (every manifest passes
# through tag()): [item, chance, min, max]. Every shark drops the Shark Fin Charm 2% of the time,
# every starfish a Starfish Arm 35%.
SHARKS = ["tiger_shark", "swell_shark", "horn_shark", "dogfish", "whitetip", "blacktip_reef_shark", "lead_grey_shark", "bull_shark", "nurse_shark", "greenland_shark", "greenland_shark_young",
          "lemon_shark", "port_jackson", "hammerhead", "frilled_shark", "lanternshark", "cookie_cutter", "mako_shark", "thresher_shark"]
SHARED_DROPS = [(SHARKS, ["shark_fin_charm", 0.02, 1, 1]),
                (["seastar", "seastar_glow", "granulosa_star", "reticulated_star", "mosaic_star", "blue_star",
                  "granulosa_star_glow", "reticulated_star_glow", "mosaic_star_glow", "blue_star_glow", "thornsnake_star", "abyssal_star_glow"],
                 ["starfish_arm", 0.35, 1, 1])]   # by name or Fishapedia group


from art.creatures.niches import niche_of, threat_of, layer_of, diet_of, prey_kind, grazes


def tag(entries):
    """Give every creature entry its rarity (+ a display name) and its family drops; returns the list."""
    for e in entries:
        if e.get("category", "creature") != "creature":
            continue
        for names, drop in SHARED_DROPS:
            if (e["name"] in names or e.get("group") in names) and not any(d[0] == drop[0] for d in e.get("drops", [])):
                e["drops"] = list(e.get("drops", [])) + [list(drop)]
        r = RARITY.get(e["name"]) or RARITY.get(e.get("group", ""))
        if r is None:
            raise KeyError(f"creature {e['name']!r} has no rarity tier: add it to art/creatures/rarity.py")
        e["rarity"] = r
        e["rarity_name"] = TIER_NAMES[r]
        e["niche"], e["eco_size"] = niche_of(e)      # Living Ocean (art/creatures/niches.py)
        e["eco_class"], e["eco_pts"] = threat_of(e)
        e["prey_kind"] = prey_kind(e)                 # what it is as food (hunting)
        if diet_of(e):
            e["eats"] = diet_of(e)                    # what it hunts: kinds, r (px), max size
        if grazes(e):
            e["graze"] = True                         # pecks at the seabed now and then (eco_hunt.gd)
        if layer_of(e):
            e["layer"] = layer_of(e)                  # preferred height above the seabed (tiles)
    return entries
