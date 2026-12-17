"""Vector artwork for the eclipse dancer. Run with Inkscape 1.2+ on PATH."""
from pathlib import Path
from tempfile import TemporaryDirectory
import subprocess

directory = Path(__file__).resolve().parents[1]/'dancer'
directory.mkdir(exist_ok=True)
def gradient(name, colors, axis="x2='1' y2='0'"):
    return f'<linearGradient id="{name}" {axis}>' + ''.join(
        f'<stop offset="{k/(len(colors)-1)}" stop-color="#{color}"/>' for k,color in enumerate(colors))+'</linearGradient>'
defs = gradient('gold',['492535','a35a2a','ffe482','ffffd2','d49148','7c3724','ffd476'])
defs += gradient('sun',['612826','d68c46','fff7bb','f7bc58','a04b20'],"x1='.1' x2='.9' y2='1'")
defs += gradient('blade',['513449','2d2336','341b2b','784028','a15d2e','44273a'],"x1='0' x2='.1' y2='.95'")
defs += gradient('silk',['55132b','86182b','e3291e','ff5c30','d91322','700c21'],"x1='0' x2='.96' y2='.22'")
defs += gradient('shine',['720423','af0d1e','fe2714','ff6850','ae0a1d'],"x1='0' x2='.30' y2='1'")
defs += gradient('fold',['39132a','641126','ac1425','e33329','b11a22','600a22'],"x1='0' x2='.87' y2='.45'")
defs += gradient('glass',['693047','201325','301932','7a211f','30152c'])
def part(label, x,y,w,h, drawing):
    with TemporaryDirectory() as tmp:
        svg = Path(tmp)/'art.svg'
        svg.write_text(f"""<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="{x} {y} {w} {h}">
<defs>{defs}</defs>
<g stroke-linejoin="round" stroke-linecap="round">{drawing}</g></svg>""")
        subprocess.run(['inkscape',str(svg),'--export-width',str(w*4),'--export-filename',str(directory/(label+'.png'))],check=True)

# Right-facing profile, narrow eye slit, filigree, crescent crest, red tassel.
part("mask",-40,-41,60,65,"""
<path fill="url(#fold)" d="M-5-4 Q-18-1-34 18L-22 13-28 21Q-16 19-4 3Z"/>
<path fill="#582930" d="M-11-3 Q-19-16-5-19Q7-20 9-12L6-3Z"/>
<path fill="url(#sun)" stroke="#542137" stroke-width=".8" d="M-7-4 Q-29-24-7-39C-16-27-13-20-1-11L5-8Z"/>
<path fill="#fff6b5" d="M-7-39Q-21-27-11-14Q-19-28-7-39Z"/>
<path fill="url(#gold)" d="M3-7Q14-17 7-28Q20-16 7-4Z"/>
<path fill="#3a172b" stroke="#fab654" stroke-width="1.1" d="M-10 0C-15-16 1-20 9-9L12 1L14 7L10 8L8 15Q4 18 1 15L-9 9Z"/>
<path fill="url(#gold)" d="M-9 1C-15-9-2-23 9-9L11-3L1 11L-7 8Z"/>
<path fill="url(#sun)" d="M-1-7L9-10L12 0L10 4L4 1Z"/>
<path fill="#fff1a8" d="M-7-7Q0-15 9-9Q-1-13-7-3L-9 4Z"/>
<path fill="#52212c" d="M-5-6L10-3L4 0L3 8Z"/>
<path fill="#1b1021" d="M0-4L12-1L11 4L2 2Z"/>
<path fill="#fffcca" d="M5-.8L11 1L9 2L7 1.8Z"/>
<path fill="url(#sun)" d="M0-2L5 2L11 4L14 7L10 7.5L8 15L5 16L-3 9Z"/>
<path fill="#6a2d2a" d="M0-2L5 2L6 10L10 12L5 16L-3 8Z"/>
<path fill="none" stroke="#ffda7d" d="M-5-4L4 7L5 14M12 0L12 5L14 7"/>
<ellipse cx="-7" cy="2" rx="5" ry="6" fill="#612135" stroke="#e59949"/>
<circle cx="-7" cy="2" r="2.55" fill="#ffb04c"/>
<path fill="#fff8b0" d="M-7-1L-5 2L-7 6L-9 2Z"/>
<path d="M-7 9L-7 14" stroke="#ead787"/>
<path d="M-7 12L-5 17L-7 23L-9 17Z" fill="url(#gold)"/>
""")
part("chest",-27,-14,54,63,"""
<path fill="url(#glass)" stroke="#431023" stroke-width="1" d="M-6-13L4-12Q1 1 16 5C21 8 17 19 12 22C6 27 8 35 13 41L5 47L-13 39C-6 24-20 19-17 9Q-17 3-9 3Q-3 0-6-13"/>
<path fill="url(#gold)" d="M-6-10L4-8Q2 4 12 5L12 12L-13 8Q-2 4-6-10"/>
<path fill="url(#silk)" d="M-17 6Q-10-1 2 6Q9 1 15 6L20 13Q16 19 6 16Q-6 27-17 14Z"/>
<path fill="#f97537" d="M-16 5Q-11 0 0 7Q-10 4-16 8M6 7Q14 2 18 9L8 7Z"/>
<path fill="#670e23" d="M-16 10Q-12 12 6 7Q-11 15-16 10M-12 15Q-7 13 2 13Q-3 18-12 15Z"/>
<path fill="url(#fold)" d="M-17 8Q-10 23 19 13L10 23L9 32L-6 29L-16 14Z"/>
<path fill="none" stroke="#f0bd76" stroke-width="1.3" d="M-17 5Q-13 15 6 10Q11 8 16 5M-13 15Q-2 21 10 18L8 31L12 39L5 43L-10 36M-11 20L-5 29L-7 32L-10 34"/>
<path fill="url(#gold)" d="M-8 29L9 32L10 35L-8 32Z"/>
<path fill="url(#gold)" d="M-16 2L-5 10L-18 12L-25 2L-17 6Z"/>
<path fill="#6e2630" d="M-18 2L-8 8L-19 6Z"/>
<path fill="#671425" stroke="#eeb76c" d="M5 6L10 10L7 16L3 10Z"/>
<circle cx="6.5" cy="10.5" r="1.7" fill="#ffe6b4"/>
<path fill="none" stroke="#bd7d40" stroke-width="1" d="M-2 21Q-1 26 4 30M-4 23L2 30M9 21L4 24L5 29"/>
<path fill="url(#silk)" d="M-10 34Q1 39 12 34L16 43Q2 49-16 40Z"/>
<path fill="none" stroke="#edbb71" stroke-width="1.4" d="M-10 34Q1 39 12 34M-15 38Q2 45 14 38"/>
<path fill="url(#gold)" d="M3 36L8 39L6 47L0 39Z"/>
""")
for name in ['upper','fore']:
    part(name,-9,-11,57,22,"""
    <path fill="url(#sun)" stroke="#512134" stroke-width=".9" d="M-6 1C-6-9 10-8 17-6Q24-4 36-4Q43-3 41 2C38 6 33 4 25 5C19 8 2 10-5 5Z"/>
    <path fill="#612435" d="M-5 3Q7 6 15 3L27 2L37 4Q20 3 16 6Q3 9-5 3"/>
    <path fill="#fff5bc" d="M-4-3Q3-8 14-5L33-2Q10-4 0-2Z"/>
    <path fill="#8a4228" d="M20-4L23-4L17 2Z"/>
    <path fill="none" stroke="#d98f4c" d="M20-4Q17 3 23 5M28-4Q25 0 29 4"/>
    """ + ("""
    <path fill="url(#silk)" d="M-4-5Q0-10 12-9L16 6L10 8L2 6L-7 10Z"/>
    <path fill="url(#gold)" d="M8-9L12-9L16 6L13 7Z"/>
    <path fill="#ec965d" d="M-5-5L9-9L3-6L-6 6Z"/>
    """ if name=="upper" else """
    <path fill="url(#glass)" d="M4-9L15-6L32-3L30 4L9 6Q9-4 4-9Z"/>
    <path d="M5-8L18-2L30-1M9 6L25 3L32 0" stroke="#f3bd63" stroke-width="1" fill="none"/>
    <path d="M30-5L34-5L34 5L29 5Z" fill="url(#gold)"/>
    """))
part('hand',-5,-9,27,18,"""
<path fill="url(#sun)" stroke="#583036" stroke-width=".7" d="M-4-3L4-4L14-7L17-6L10-3L18-4L20-3L11 0L19 0L19 1L11 3L14 4L14 5L8 5L2 4L-4 4Z"/>
<path fill="none" stroke="#ffe7ac" d="M1-3L14-6M4 0L15-2"/>
""")
part("fist",-8,-9,18,18,"""
<path fill="url(#sun)" stroke="#502332" d="M-6-3Q-4-9 6-6L8 4L3 7L-5 6L-7 3Z"/>
<path fill="none" stroke="#844022" d="M-2-5L2 2L8 1M-2 5L-3 0M4 3L7 3"/>
<path fill="#ffcb77" d="M-3-5Q3-7 6-1Q1-3-3-1Z"/>
""")
# The mass of the skirt trails the hip. Separate hanging silks keep moving
# during the delayed attack and coil behind the body during the release.
part("skirt",-141,-13,201,111,"""
<path fill="url(#fold)" stroke="#66162a" d="M-17-2L9-6Q18 0 18 10C19 29 21 37 43 45L36 47L53 54C34 56 36 71 19 66Q30 76 8 77L14 84L-2 81Q-10 92-31 86L-42 90L-44 79L-66 88L-58 76L-91 83Q-98 68-119 71L-113 62L-138 67Q-115 47-82 49C-37 42-30 22-17-2Z"/>
<path fill="url(#silk)" d="M-14-4Q-20 11-31 22C-62 51-93 26-125 64Q-99 51-77 58Q-91 60-98 74C-60 50-48 69-19 54Q-8 49-5 32L-12 55Q3 42 8 15L24 50Q32 57 51 54C5 34 26 13 8-4Z"/>
<path fill="#69132c" d="M-10 1C-28 60-80 27-113 59Q-94 47-70 51Q-64 67-90 72C-23 54-27 61-10 1Z"/>
<path fill="#ff5135" d="M-10 5Q-24 47-62 39Q-80 37-95 46C-55 38-52 56-26 39Z"/>
<path fill="url(#shine)" d="M-2 0Q-7 25-32 48C-47 62-61 58-64 76L-50 71Q-28 76-8 54L-23 81Q-6 72 1 46L2 58C17 55 2 78 12 78Q31 65 14 29Q6 12 13-2Z"/>
<path fill="#f15433" d="M-1 4Q3 28-18 48L-52 67Q-42 56-24 49C-14 45-4 20-1 4M7 4Q6 33 19 53Q9 34 5 29Z"/>
<path fill="#761227" d="M-1 12C3 36-14 50-20 53Q4 39 5 24L1 59Q18 25 6 7Z"/>
<path fill="url(#fold)" d="M12 9Q12 41 21 41Q39 55 48 50L28 47Q17 43 12 9Z"/>
<path fill="none" stroke="#f79951" stroke-width="1.7" d="M11 2C5 29 26 58 42 53M-8 0C-20 40-42 48-67 47M0 6Q-1 29-14 39L-35 61"/>
<path fill="none" stroke="#e47839" stroke-width="1.2" d="M-12 5C-32 59-80 19-120 60M7 24Q9 41-1 66M-79 60Q-48 69-28 57"/>
<path fill="url(#gold)" d="M-14-7L12-6L19-1L3 2L-6 5L-16-2Z"/>
<path fill="#a41421" d="M-13-7L7-4L-5 2L-11-2Z"/>
<path fill="none" stroke="#ffe4a8" stroke-width="1.1" d="M-18-3Q-2 7 13-2M-10 6L-6 14L0 5L2 16L8 4"/>
""")
part("veil",-164,-32,172,92,"""
<path fill="url(#fold)" d="M3-6C-29-15-38 13-66 12C-118 8-118 46-161 44Q-141 50-114 36L-120 47L-91 34L-101 45C-76 36-70 51-50 36C-23 14-12 37 3 8Z"/>
<path fill="url(#shine)" d="M0-6Q-15-11-39 8C-65 29-88 4-126 36Q-111 27-86 28L-91 34C-65 19-52 43-31 21L-40 32L-8 17Z"/>
<path fill="none" stroke="#e17a4e" stroke-width="1.3" d="M0-6Q-21-6-37 8C-72 39-87-1-130 38"/>
<path fill="#fe7b49" d="M-24 8Q-42 33-64 26Q-38 26-24 8Z"/>
<path fill="#b31a23" d="M-102 31Q-135 39-156 53Q-120 44-102 31"/>
""")
part("sabre",-30,-23,207,65,"""
<path d="M-25 0L15 0" stroke="#36192d" stroke-width="7"/>
<path d="M-26 0L15 0" stroke="#966031" stroke-width="4"/>
<path d="M-23-2L-19 2L-15-2L-11 2L-7-2L-3 2L2-2L6 2" fill="none" stroke="#fae29b"/>
<path d="M11-3C56 2 128 24 172-18C148 47 64 34 13 4Z" fill="url(#blade)" stroke="#431629" stroke-width="1.8"/>
<path d="M10-3C67 2 134 23 171-18C141 35 72 16 11 1Z" fill="url(#blade)"/>
<path d="M20 .5Q30 3 38 9T58 12T76 17T93 16T109 18T124 14T140 12T154 3" fill="none" stroke="#f4b24b" stroke-width="1.2"/>
<path d="M24 2L31 8L34 5L29 5Z M38 7L46 12L50 8L45 10Z M60 10L67 16L73 13L66 14Z M82 13L88 17L95 14L88 15Z M102 13L110 17L116 12L109 14Z M122 12L130 14L137 9L130 11Z" fill="#ffd55e"/>
<path d="M11-3C70 3 130 23 170-16" fill="none" stroke="#fff5c4" stroke-width="2"/>
<path d="M13 4C57 22 135 44 171-18C145 49 64 34 13 4Z" fill="url(#gold)" stroke="#db8848"/>
<path d="M18 5C68 31 146 44 171-18" fill="none" stroke="#ffe690" stroke-width="1.3"/>
<path d="M33 6Q67 24 113 20Q62 22 45 8M59 14L68 12L84 17L68 16Z" fill="#d48b3b"/>
<path d="M4-17L16-9L22 0L14 11L2 18Q12 3 4-17Z" fill="url(#sun)" stroke="#622e27"/>
<path fill="#952938" d="M6-14L13-7L15-2L11-4Z M5 15L12 5L14 7Z"/>
<circle cx="13" r="5.5" fill="#721326" stroke="#ffdc73" stroke-width="1.4"/>
<circle cx="14" cy="-1" r="2.6" fill="#ff7336"/>
<circle cx="-25" r="4" fill="url(#gold)"/>
""")
