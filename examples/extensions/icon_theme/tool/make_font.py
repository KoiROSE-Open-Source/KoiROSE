"""Builds petal-glyphs.ttf for examples/extensions/icon_theme from simple polygons."""
import math, sys
from fontTools.fontBuilder import FontBuilder
from fontTools.pens.ttGlyphPen import TTGlyphPen

UPM = 1000

def poly(pen, pts):
    pen.moveTo(pts[0])
    for p in pts[1:]:
        pen.lineTo(p)
    pen.closePath()

def cw(pts):
    # Shoelace: positive area means counter-clockwise (y up); TrueType outer contours are clockwise.
    a = sum(x0 * y1 - x1 * y0 for (x0, y0), (x1, y1) in zip(pts, pts[1:] + pts[:1]))
    return list(reversed(pts)) if a > 0 else pts

def ccw(pts):
    return list(reversed(cw(pts)))

def regular(cx, cy, r, n, start=90):
    return [(round(cx + r * math.cos(math.radians(start + i * 360 / n))),
             round(cy + r * math.sin(math.radians(start + i * 360 / n)))) for i in range(n)]

def glyph(contours):
    pen = TTGlyphPen(None)
    for c in contours:
        poly(pen, c)
    return pen.glyph()

empty = TTGlyphPen(None).glyph()
# Paper plane pointing right.
send = glyph([cw([(120, 140), (900, 500), (120, 860), (230, 500)])])
# A ring: outer and inner 16-gons in opposite directions.
ring = glyph([cw(regular(500, 500, 400, 16)), ccw(regular(500, 500, 230, 16))])
# A petal: a tall rhombus with clipped tips.
petal = glyph([cw([(500, 80), (760, 420), (760, 580), (500, 920), (240, 580), (240, 420)])])
# A five-pointed star.
star_pts = []
for i in range(10):
    r = 420 if i % 2 == 0 else 180
    a = math.radians(90 + i * 36)
    star_pts.append((round(500 + r * math.cos(a)), round(480 + r * math.sin(a))))
star = glyph([cw(star_pts)])

order = ['.notdef', 'send', 'ring', 'petal', 'star']
glyphs = {'.notdef': empty, 'send': send, 'ring': ring, 'petal': petal, 'star': star}
cmap = {0xE001: 'send', 0xE002: 'ring', 0xE003: 'petal', 0xE004: 'star'}

fb = FontBuilder(UPM, isTTF=True)
fb.setupGlyphOrder(order)
fb.setupCharacterMap(cmap)
fb.setupGlyf(glyphs)
glyf = fb.font['glyf']
for g in order:
    glyf[g].recalcBounds(glyf)
fb.setupHorizontalMetrics({g: (UPM, getattr(glyf[g], 'xMin', 0)) for g in order})
fb.setupHorizontalHeader(ascent=UPM, descent=0)
fb.setupNameTable({
    'familyName': 'Petal Glyphs',
    'styleName': 'Regular',
    'uniqueFontIdentifier': 'Petal Glyphs Regular 1.0',
    'fullName': 'Petal Glyphs Regular',
    'version': 'Version 1.000',
    'psName': 'PetalGlyphs-Regular',
    'licenseDescription': 'Example glyphs for KoiROSE extensions, dedicated to the public domain (CC0 1.0).',
})
fb.setupOS2(sTypoAscender=UPM, sTypoDescender=0, usWinAscent=UPM, usWinDescent=0,
            achVendID='NONE', fsType=0)
fb.setupPost()
fb.save(sys.argv[1])
