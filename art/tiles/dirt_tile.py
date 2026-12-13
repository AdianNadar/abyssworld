from pixelkit import Canvas, R

TILE = True

# digits = dirt ramp (0 dark .. 4 light); pebbles: 3 = lit top-left, 1 = shadow below
DIRT = """
2222222222222222
2223222221122222
2232122222222322
2221122223222212
2222222232122222
2112222222112222
2222232222222222
2222321222222112
2222211222232222
2322222222321222
2212222222211222
2222222112222222
2222322222222232
2223212222222321
1222211222222211
2222222222222222
"""

# A-E = grass ramp (A dark .. E light) overlaid on the top of the dirt
GRASS_TOP = """
DDEDDDDDDEEDDDDD
CCDCCCCDCCCCDCCC
CBCCBCCCBCCBCCBC
B2BBCB2BB2CBBCB2
A22AB22A22BA2AB2
22221A22A2222A22
"""


def build():
    key = {str(i): R.dirt[i] for i in range(5)}
    key.update({ch: R.grass[i] for i, ch in enumerate("ABCDE")})
    dirt = Canvas.from_ascii(DIRT, key)
    grass = dirt.copy().draw_ascii(GRASS_TOP, key)
    return {"dirt": dirt, "grass": grass}
