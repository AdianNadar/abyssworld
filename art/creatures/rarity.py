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
    "clownfish": "common", "blenny": "common", "rock_crab": "common", "rock_crab_red": "common",
    "rock_crab_pebble": "common", "rock_crab_purple": "common", "rock_crab_hermit": "common", "seastar": "common",
    "urchin": "common", "urchin_float": "common", "penguin": "common", "arctic_char": "common", "cod": "common",
    "red_snapper": "common", "tang": "common", "reef_snail": "common", "cardinalfish": "common", "chromis": "common",
    "fairy_basslet": "common", "ghost_louse": "common", "greenling": "common", "sea_cucumber": "common",
    "plankton": "common", "krill": "common", "sea_angel": "common", "lumpsucker": "common",
    "arctic_anemone": "common", "kelp_bass": "common", "sand_worm": "common", "urchin_mini": "common",
    "lanternshark": "common", "loosejaw": "common", "alfonsino": "common", "dark_grouper_baby": "uncommon",
    # uncommon
    "spikefin": "uncommon", "lanternjaw": "uncommon", "dogfish": "uncommon", "rockfish": "uncommon",
    "seabass": "uncommon", "lionfish": "uncommon", "stonefish": "uncommon", "rock_crab_large": "uncommon", "giant_hermit": "rare",
    "lions_mane": "uncommon", "sea_spider_young": "uncommon", "ghostfish": "uncommon", "barracuda": "uncommon", "swordfish": "rare",
    "drowned_cutlass": "uncommon", "drowned_musket": "uncommon", "seahorse": "uncommon", "moray": "uncommon",
    "ghost_eel": "uncommon", "bonefish": "uncommon", "grouper_young": "uncommon", "moss_monster": "uncommon",
    "wolffish": "uncommon", "walrus_calf": "uncommon", "octopus": "uncommon",
    "gulper_eel": "uncommon", "strawberry_squid": "uncommon", "manta_ray": "uncommon",
    # rare
    "royal_narwhal_calf": "super_rare", "narwhal_king": "unique", "reef_colossus": "unique", "seap": "unique", "seap_probe": "rare",
    "sunfish": "rare", "dolphin": "rare", "narwhal": "rare", "sea_spider": "rare", "walrus": "rare",
    "bull_shark": "rare", "whitetip": "rare", "grouper": "rare", "ghost_louse_large": "rare",
    "greenland_shark_young": "rare", "sea_turtle": "rare", "nurse_shark": "rare",
    # night (8 PM - 6 AM)
    "flashlight_fish": "common", "glassy_sweeper": "common", "soldierfish": "common", "highhat": "common",
    "moon_jelly": "common", "midnight_snapper": "uncommon", "sculpin": "uncommon", "woolly_sculpin": "uncommon",
    "icefish": "uncommon", "scorpionfish": "uncommon", "bat_ray": "uncommon", "cookie_cutter": "uncommon",
    "port_jackson": "uncommon", "lemon_shark": "rare", "urchin_glow": "rare", "seastar_glow": "rare",
    "hammerhead": "rare", "deep_angler": "rare", "frilled_shark": "super_rare", "leafy_seadragon": "super_rare",
    # super rare
    "greenland_shark": "super_rare", "blobfish": "super_rare",
    # hidden: only appear in boss fights (King Crabnaut; The Dead Swarm)
    "crab_knight": "hidden", "damned_fish": "hidden", "wrecked_mini": "hidden", "vengeful_snapper": "hidden",
    # unique: bosses
    "king_crabnaut": "unique", "dead_swarm": "unique", "dark_goliath": "unique", "voltwing": "unique",
    # unique: NPCs (one of each per world)
    "merfolk_boy": "unique",
}


# Drops shared by a whole family, added to each member's drop table here (every manifest passes
# through tag()): [item, chance, min, max]. Every shark drops the Shark Fin Charm 2% of the time,
# every starfish a Starfish Arm 35%.
SHARKS = ["dogfish", "whitetip", "bull_shark", "nurse_shark", "greenland_shark", "greenland_shark_young",
          "lemon_shark", "port_jackson", "hammerhead", "frilled_shark", "lanternshark", "cookie_cutter"]
SHARED_DROPS = [(SHARKS, ["shark_fin_charm", 0.02, 1, 1]),
                (["seastar", "seastar_glow"], ["starfish_arm", 0.35, 1, 1])]   # by name or Fishapedia group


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
    return entries
