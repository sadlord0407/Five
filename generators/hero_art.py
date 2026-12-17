"""Original vector pieces for the articulated swordsmen in swords.gd.
Run python3 generators/hero_art.py with Inkscape 1.4 to regenerate PNGs.
Each viewBox uses the same local bone coordinates as the renderer.
"""
from pathlib import Path
import subprocess
import tempfile

OUT = Path(__file__).resolve().parent.parent / 'hero'
OUT.mkdir(exist_ok=True)
SCALE = 3
PALETTE = {
    'cloth':'344160 1a233c 0e1222 252c46',
    'shadow':'182036 0e1326 080b1a 16182b',
    'sky':'89ceff 3976f4 133bc7 172474',
    'silk':'2966ed 1535c6 0e2194 101554',
    'gilt':'fff5ab d5892e ffe890 a85b1c',
    'boot':'394462 192039 101326 433744',
    'skin':'643248 8b3d2a c76538 e79154',
    'azure':'c5ffff 4975ec 253a94',
    'hair':'b6c9dc fffef1 fff0bb fffff6',
    'ivory':'8d8292 d8d3ca fff9e8 fffff7',
    'amber':'64301a af5f28 ffce59 fff5b6',
    'crimson':'710920 cf1125 ff503e a90d18',
    'armor':'393149 796658 ddb05a f6c578',
}
def ink(name):
    if name in PALETTE: return 'url(#'+name+')'
    return 'none' if name=='-' else '#'+name
def gradient(name,tones):
    values=tones.split()
    axis = ' x2="0%" y2="100%"' if name in ('hair','sky','silk','amber') else ' x2="100%" y2="0%"'
    return f'<linearGradient id="{name}"{axis}>'+''.join(f'<stop offset="{i/(len(values)-1):.3f}" stop-color="#{v}"/>' for i,v in enumerate(values))+'</linearGradient>'
defs=''.join(gradient(k,v) for k,v in PALETTE.items())
def path(color,d,line='-',width=.9):
    return f'<path fill="{ink(color)}" d="{d}" stroke="{ink(line)}" stroke-width="{width}"/>'
def edge(color,d,w=.85):
    return path('-',d,color,w)
def dot(color,x,y,r):
    return f'<circle cx="{x}" cy="{y}" r="{r}" fill="{ink(color)}"/>'
def piece(name,x,y,w,h,*shapes):
    svg=f'<svg xmlns="http://www.w3.org/2000/svg" width="{SCALE*w}" height="{SCALE*h}" viewBox="{x} {y} {w} {h}"><defs>{defs}</defs><g stroke-linecap="round" stroke-linejoin="round">' + ''.join(shapes) + '</g></svg>'
    with tempfile.TemporaryDirectory() as temp:
        src=Path(temp)/f'hero_{name}.svg'
        src.write_text(svg)
        subprocess.run(['inkscape',str(src),'--export-filename',str(OUT/(src.stem+'.png'))], check=True)

# Profile, dark copper skin and wind-combed ivory curls.
mane=[
    path('hair','M-7.8 -4 Q-11 -6 -10 -10 L-13 -9 Q-11 -10 -11.4 -14 L-13 -15 Q-10 -15 -7 -18 L-10 -20 Q-6 -20 -2 -22 L-3 -24 Q1 -21 4 -22 Q9 -22 10 -18 Q12 -18 12 -16 L10.5 -16 Q12 -14 9 -11 L8 -14 Q7 -11 4 -10 L4 -13 Q2 -11 0 -11 C-4 -11 -3 -6 -6 -6 L-6 -8 Z','59424a',1),
    path('b2bcdc','M-8 -5 L-11 -12 L-11 -15 Q-9 -11 -6 -13 C-3 -15 0 -13 5 -16 Q1 -12 -2 -12 L-4 -7 L-6 -9 Z'),
    path('f3f8ff','M-11 -14 Q-7 -19 -1 -19 L-4 -17 Q1 -19 6 -18 Q0 -17 -2 -15 L-3 -16 Q-8 -12 -11 -14'),
    path('fffffa','M-6 -21 Q-3 -22 0 -22 Q8 -23 10 -18 Q9 -19 5 -18 L6 -20 Q0 -18 -3 -18 L-1 -20 Z'),
    edge('fff8d7','M-10 -13 Q-9 -14 -6 -15 M-8 -12 Q-6 -11 -3 -13 M1 -13 L5 -16 M7 -16 L10 -17 M7 -19 Q8 -18 9 -18',.78),
]
piece('profile',-15,-26,30,31,
    path('skin','M-5 4 L-5 -6 Q-10 -17 1 -18 C7 -20 9 -15 9 -11 L8.7 -9 L11.2 -6.2 L9.2 -5.5 L9 -3.2 L8 -1 Q7 0 4 -1 L2.5 4 Z','271b30'),
    path('67303a','M-5 -11 C-1 -13 1 -11 5 -7 L2.8 -7 Q2 -5 4 -3 L7 -1 L4 -1.4 L2 3 L-5 3 Z'),
    path('351d2a','M-6 -6 L3 -1.4 L2 1 L-5 -2.5 Z'),
    path('cc7543','M5 -5 L8 -6 L7 -4 Z'),
    path('a15437','M-3 -9 C-8 -13 -8 -6 -3 -5 L-2 -5.6 Z','402438',.67),
    edge('eb9755','M-6 -8 Q-5 -9 -4 -8'),
    dot('ffda62',-4.8,-5.3,1.1),
    edge('201328','M2 -11.2 Q6 -11 8 -9.8',1.12),
    path('f8f3dd','M3 -9.6 L8 -9 L6.7 -7.5 L4.4 -8 Z'),
    dot('142135',6.8,-8.6,.9),
    edge('321c2e','M3.3 -9.7 L8 -9 M7 -3.7 L9 -3.7'),
    edge('ffbc76','M9 -9 L10.9 -6.5'),
    *mane)
piece('nape',-15,-26,30,31,
    path('skin','M-5 4 L-7 -10 L9 -12 L5 -4 L4 3 Z','261c30'),
    path('271b31','M-8 -9 L8 -14 L6 -7 L1 -4 L-6 -6 Z'),
    *mane,
    path('b0bdcf','M-8 -10 Q-5 -7 -2 -10 L-3 -8 Q1 -12 6 -12 L3 -6 L1 -8 L-2 -5 L-6 -7 Z'),
    edge('e8f4fb','M-8 -10 L-4 -8 L1 -11 M1 -9 L4 -11'),
    dot('ffe399',6.5,-5,1.13))
piece('doublet',-19,-9,38,47,
    path('cloth','M-13 0 Q-10 -5 -4 -5 L4 -5 C9 -4 13 -1 13 4 Q13 8 10 13 L8 20 L10 29 Q4 34 -11 31 L-9 23 Q-8 18 -12 11 C-15 8 -16 3 -13 0Z','0b1020',1.35),
    path('12182b','M-12 0 Q-10 8 -4 15 Q-4 18 4 21 Q-2 20 -6 17 L-4 20 L-9 16 L-12 9Z'),
    path('354269','M-7 -3 Q5 -2 12 2 Q14 6 10 9 Q11 4 8 4 L-4 1 Z'),
    path('252d48','M-9 6 C-4 13 4 9 10 8 L8 14 Q3 12 -3 15 Z'),
    edge('485479','M-3 11 Q4 10 10 9 M5 16 L9 12 M-9 21 L-5 24 M-9 4 L-11 1'),
    path('412c30','M9 0 L12 1 Q4 17 -10 25 L-10 21 Q2 13 9 0Z','10101a',.8),
    edge('c3914f','M11 1 Q4 15 -10 24',.82),
    path('251b27','M-10 24 Q-3 27 10 23 L11 28 Q-4 32 -11 29Z','0d1024'),
    edge('ac7846','M-9 24 Q-2 26 9 23 M-10 29 Q-2 31 10 27',.9),
    path('gilt','M2 24 L7 23 L8 28 L3 29Z','5c301d'),
    path('1a243b','M4 25 L6 25 L6 27 L4 27 Z'),
    path('silk','M-9 26 Q-11 36 -19 36 L-14 31 L-14 27Z','0b1631'))
piece('collar',-18,-10,35,25,
    path('silk','M-13 -8 Q-8 -7 -5 -5 C5 -3 11 -6 12 -4 Q11 2 5 7 L0 11 Q-4 6 -14 3 Z','101735',1),
    path('sky','M-15 -7 Q-12 -3 -8 -3 Q3 0 12 -4 C10 0 3 3 -2 2 L-9 0 Z'),
    edge('88cbff','M-12 -5 Q-4 0 9 -3'),
    edge('f4bc52','M-14 1 C-8 2 -5 3 -1 8 Q3 7 5 5',1.18),
    dot('39283c',-10,3,4.7),dot('gilt',-10,3,4),dot('114bbd',-10,3,2.2),
    path('fff7bd','M-10 .8 L-8 3 L-10 5.1 L-12 3 Z'))
piece('sleeve',-10,-8,20,32,
    path('cloth','M-6 -3 C-4 -8 4 -7 6 -3 Q8 2 6.4 6 L4 16 Q4 22 0 22 C-4 22 -4 19 -5 15 L-7 8 Q-8 0 -6 -3 Z','090e1d'),
    path('364567','M-6 -1 Q1 -5 6 -1 L6 3 Q0 0 -5 5 Z'),
    edge('4a5778','M-6 5 L-2 4 M-3 7 L3 5 M-3 14 L-1 12 M-3 16 L1 14'),
    edge('936439','M-5 10 Q0 8 5 10',1.2))
piece('bracer',-8,-5,16,28,
    path('skin','M-4 0 Q0 -5 4 -1 L3 17 Q1 20 -3 18 Z','131328'),
    path('boot','M-5 3 Q-1 1 5 2 L3 15 L-3 15 Z','0d1226'),
    edge('edb85d','M-5 3 Q0 2 5 3 M-4 13 Q0 14 3 13',1.15),
    path('856044','M-4 5 L1 6 L0 12 L-2 8Z'),
    edge('b79251','M-3 5 L0 7 L1 10'))
piece('glove',-6,-5,13,15,
    path('shadow','M-4 -1 L3 -2 Q5 -1 5 1 L4 6 L-1 8 L-4 5Z','110f1c'),
    path('78412d','M-3 1 L2 1 L4 -3 Q6 -2 5 0 L3 4 Q-2 5 -3 1Z'),
    edge('d78346','M3 -1 L3 2 M-2 5 L2 5'))
piece('hand',-6,-5,14,20,
    path('skin','M-3 -1 L3 -2 L4 1 L6 4 L6 7 L4 5 L3 4 L3 9 L2 12 L1 9 L0 13 L-1 9 L-2 12 L-3 7 L-4 4Z','211829',.8),
    path('boot','M-3 -2 L3 -2 L4 2 L1 5 L-3 4 Z'))
piece('thigh',-11,-9,22,42,
    path('cloth','M-8 -3 C-7 -9 7 -9 9 -2 C11 8 6 12 6 18 L5 26 C5 32 -5 32 -6 26 L-7 17 Q-11 7 -8 -3 Z','0c1120',1.35),
    path('343d60','M-7 0 Q-2 5 6 1 Q-4 8 -4 12 L-4 17 Q-8 9 -7 0'),
    path('0b1226','M9 2 Q6 13 0 11 L3 14 Q-5 13 -5 21 Q-3 17 4 19 L2 22 L6 21 L7 12 Z'),
    edge('475271','M-5 12 Q-6 9 0 6 M-4 19 L-1 18 M-4 22 L3 20'),
    path('201829','M-7 16 Q-1 18 6 16 L6 20 L-6 19 Z'),
    edge('9a6f48','M-7 16 Q-1 18 6 16'))
piece('greave',-9,-8,18,39,
    path('boot','M-6 1 Q-6 -6 1 -5 Q7 -4 6 2 L5 12 Q3 21 4 26 L3 29 L-3 29 Q-3 22 -5 16 Q-8 10 -6 1Z','0a1021',1.25),
    path('40384b','M-6 0 L0 -4 L6 -1 L6 5 Q2 7 -5 5Z','14182b'),
    path('242738','M0 -4 L5 -1 L4 3 L0 6Z'),
    edge('c4904d','M-6 1 L0 -3 L6 0 M-6 6 Q1 7 5 6',1.1),
    edge('716470','M-3 10 L-2 17 M-4 20 L1 18 M-2 23 L3 22'),
    path('181929','M-5 17 L4 14 L4 18 L-4 20 Z'),
    edge('9a7649','M-4 19 L4 17 M-3 25 L3 24'))
piece('boot',-8,-8,25,17,
    path('boot','M-5 -4 Q-2 -6 3 -5 L5 -2 Q8 1 13 2 Q16 3 15 5 Q15 7 0 6 L-6 6 L-6 0Z','0a0c17',1.2),
    path('0a0b19','M-6 4 L14 4 L15 6 L3 6 L0 5 L-1 7 L-6 7Z'),
    edge('7d604f','M5 3 L8 1 M-5 2 L-1 1 M1 5 L13 5'),
    edge('cfa262','M1 3 L4 -1',1.4))

# White order. A common surcoat and red sash with distinct helms.
piece('coat',-22,-10,44,60,
    path('ivory','M-15 1 C-14 -5 -9 -7 -4 -7 Q4 -7 13 0 L14 9 L9 21 Q11 26 13 31 L19 39 L5 42 L-5 40 L-13 46 L-20 43 Q-10 31 -10 24 L-13 9Z','493343',1.6),
    path('f8eedb','M-13 -1 Q-5 -5 9 -3 L6 6 L-8 10 Z'),
    path('97838b','M-13 5 Q-12 0 6 9 L11 7 L5 12 Q0 10 -5 13 L-1 11 Q-9 11 -10 20 Z'),
    path('8f6c68','M7 -4 L11 -1 Q6 12 -11 24 L-11 19 Q3 11 7 -4Z'),
    edge('f2c56e','M10 -1 Q5 12 -11 22',1.25),
    path('b8a1a0','M-8 27 L-2 38 L-12 44 L-7 35 L-13 38Z'),
    path('f6ecd9','M-6 28 L4 27 L10 39 L2 40 Z'),
    path('crimson','M-13 19 Q1 22 11 19 L12 27 Q-2 30 -13 26Z','6c1823'),
    edge('ff704c','M-12 24 L-3 26 L8 23'),
    path('gilt','M3 20 L9 19 L10 26 L3 27Z','57343c'),
    path('crimson','M-16 -7 Q-7 -3 6 -6 L13 -5 L9 3 Q-4 3 -16 -1Z','48162d'),
    edge('f9d174','M-13 -1 L6 2 M-18 42 L-13 43 L-5 39 M11 38 L17 37',1.2))
piece('white_sleeve',-12,-9,24,36,
    path('ivory','M-8 0 Q-6 -9 3 -7 Q12 -5 8 6 L6 14 Q6 22 0 23 Q-6 22 -7 17 Q-10 13 -8 0 Z','473548',1.4),
    path('a48f94','M-7 4 Q-3 13 7 6 Q3 11 -3 11 L4 13 L-5 14Z'),
    edge('f8eacf','M-2 4 L5 1 M3 11 L6 9',1.25),
    path('crimson','M-6 14 Q1 13 6 16 L6 19 L-6 18Z','6f2130'),
    edge('f6bf62','M-6 14 L5 16'))
piece('pauldron',-17,-13,33,31,
    path('armor','M-14 0 Q-12 -10 0 -11 Q12 -11 14 1 L10 12 L-1 15 L-13 9 Z','402436',1.4),
    path('ivory','M-14 -1 Q-11 -9 -1 -10 Q10 -11 14 -1 L0 4Z','6c3b2c'),
    edge('ffe9a2','M-12 3 L0 8 L12 4 M-10 8 L-1 12 L10 9',1.5),
    path('crimson','M-2 -7 L3 -4 L0 2 L-4 -3Z'))
# The mask is fitted under a hood, a swift runner's turban, or a crowned helm.
mask=[
    path('ivory','M-5 -12 Q0 -18 10 -13 L9 -9 L11 -6 L8 -1 L5 1 L-2 -2 L-5 -7 Z','311e33',1.2),
    path('baa795','M-3 -10 L4 -7 L9 -10 L8 -8 L5 -6 L6 -1 L0 -4Z'),
    path('181328','M-3 -10 L5 -8 L9 -10 L9 -8 L6 -6 L4 -6 L0 -7Z'),
    path('da1424','M5 -15 L7 -11 L5 -9 L4 -12 Z M4 -6 L6 -6 L5 -2Z'),
    edge('fff4de','M7 -5 L8 -7 M-1 -5 L1 -3')]
piece('guard',-18,-27,34,36,
    path('ivory','M-14 4 Q-10 -3 -11 -12 Q-9 -21 -2 -24 L10 -16 L4 -2 L-5 5 Z','513843',1.4),
    *mask,
    path('ivory','M-11 5 Q-14 -10 -9 -17 L-2 -24 Q8 -22 12 -13 Q4 -14 0 -11 L-5 2Z','5a404b',1.6),
    edge('fff8db','M-9 -13 Q-5 -22 -1 -23 L7 -19',1.5),
    edge('c82e2a','M-6 2 Q-4 -13 11 -13',1.35))
piece('heavy',-20,-30,40,40,
    path('armor','M-16 3 L-11 -12 Q-6 -25 8 -20 L13 -13 L9 -3 L-7 5Z','341f38',1.7),
    *mask,
    path('armor','M-15 -10 C-15 -17 -5 -23 0 -23 Q10 -23 14 -12 L6 -11 L-3 -13 L-7 0 L-15 2 Z','55372a',1.5),
    path('ivory','M-12 -14 Q-5 -23 2 -21 L13 -13 L6 -14 Q-4 -16 -12 -14'),
    path('amber','M-14 -25 L4 -17 L12 -27 L9 -15 L5 -12 L1 -14 Z','71442b',1.2),
    edge('ffde77','M-12 -7 L-6 -9 M-14 -3 L-8 -5'),
    dot('c8212a',5,-16,1.9))
piece('swift',-19,-27,34,36,
    path('shadow','M-9 -3 Q-16 -17 -5 -20 Q6 -24 10 -13 L5 0 L-3 4Z','170d20',1.6),
    *mask,
    path('ivory','M-9 -5 Q-14 -20 -4 -22 Q4 -23 10 -15 L10 -13 L-2 -12 L-6 -5 Z','3c2b46',1.25),
    path('crimson','M-12 -17 L8 -16 L12 -11 L-12 -13Z','731721'),
    edge('ffe293','M-9 -13 L10 -12',.8),
    path('shadow','M-7 -10 L3 -4 L9 -5 L8 1 L-2 4 L-7 0Z','120d1b'))

