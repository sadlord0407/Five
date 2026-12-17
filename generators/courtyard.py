"""Original sundial and eclipse for Ninth Circle. Run with Python, Pillow & NumPy."""
from pathlib import Path
import random, functools
from math import cos,sin,pi,tau,sqrt,atan2
import numpy as np
from PIL import Image, ImageDraw, ImageColor
HERE = Path(__file__).resolve().parent

S=2
W,H = 1800,830
EXTRA=110
D=260
CX,CY,SQ = 640,385,.595
R = random.Random(40943)
u=R.uniform
ri=R.randint
pick=R.choice
rng=np.random.default_rng(400)
def canvas(col):
    return Image.new("RGB",(W*S,H*S),col)
def activate(im):
    global g,d
    g=im
    d=ImageDraw.Draw(im,'RGBA')
def point(x,y):
    return (round((x+D)*S),round((y+EXTRA)*S))
@functools.lru_cache(None)
def hx(col):
    return ImageColor.getrgb('#'+col)
def rgb(c):
    return hx(c) if type(c)==str else c
def mix(a,b,t):
    t=max(0,min(t,1))
    return tuple(round(o+(n-o)*t) for o,n in zip(rgb(a),rgb(b)))
def a(c,alpha):
    return (*rgb(c)[:3],max(0,min(255,int(alpha))))
def poly(ps,c):
    d.polygon([point(*p) for p in ps],fill=rgb(c))
def line(ps,c,w=1):
    d.line([point(*p) for p in ps],fill=rgb(c),width=max(1,round(S*w)),joint='curve')
def stroke(x,y,X,Y,c,w=1): line([(x,y),(X,Y)],c,w)
def rect(x,y,X,Y,c):
    if x<=X and y<=Y:d.rectangle([point(x,y),point(X,Y)],fill=rgb(c))
def circle(x,y,rx,c,ry=None):
    if ry is None:ry=rx
    d.ellipse([point(x-rx,y-ry),point(x+rx,y+ry)],fill=rgb(c))
def soft(x,y,r,c,alpha,ry=None):
    if ry is None:ry=r
    px,py=point(x,y)
    rad,rad_y=max(1,round(r*S)),max(1,round(ry*S))
    Y,X=np.ogrid[-1:1:complex(0,rad_y*2),-1:1:complex(0,rad*2)]
    mask=(np.maximum(0,1-X*X-Y*Y)**3*alpha).astype(np.uint8)
    g.paste(rgb(c),(px-rad,py-rad_y,px+rad,py+rad_y), Image.fromarray(mask))
def at(t,r,z=0):return CX+cos(t)*r,CY+sin(t)*r*SQ-z
def arc(r,s,e,c,w=1):
    n=max(3,round((e-s)*r/7))
    line([at(s+(e-s)*i/n,r) for i in range(n+1)],c,w)
def ring(r,c,w=1):arc(r,0,tau,c,w)
def segment(r1,r2,s,e,c):
    n=max(2,round((e-s)*r2/15))
    poly([at(s+(e-s)*i/n,r1) for i in range(n+1)]+[at(s+(e-s)*i/n,r2) for i in range(n,-1,-1)],c)
def noise(bx,by,w=W,h=H):
    p=rng.random((by,bx),dtype=np.float32)
    return np.array(Image.fromarray(p).resize((w,h),Image.Resampling.BICUBIC))
def effect(c,n):
    return tuple(min(255,max(0,round(i*n))) for i in rgb(c))
def tapered(x,y,b,t,h,c):
    poly([(x-b,y),(x-t,y-h),(x+t,y-h),(x+b,y)],c)
def cap(x,y,b,t,h,c1,c2,c3):
    tapered(x,y,b,t,h,c1)
    poly([(x+t*.55,y-h),(x+t,y-h),(x+b,y),(x+b*.52,y)],c2)
    stroke(x-t,y-h,x+t,y-h,c3,1.1)

SUN_X,SUN_Y=384,81
def choose(day,night):
    return night if eclipse else day

def belt(x,y,r,colors):
    for k,c in enumerate(colors):
        soft(x,y,r*(.65**k),*c)

def puff(x,y,w,h,high,mid,low,alpha):
    # Turreted banks of clouds rising out of softer pools of mist.
    soft(x,y+3*h/4,w*1.61,low,alpha,h*2.4)
    bumps=[]
    for i in range(19):
        t=u(-1,1)
        xx=x+w*t
        yy=y-h*(.12+u(.12,.82)*(1-t*t))
        b=u(.10,.28)*w
        bumps.append((xx,yy,b,b*u(.39,.91)))
    for xx,yy,b,bh in bumps:
        circle(xx,yy,b,a(mid,alpha*.62),bh)
    for xx,yy,b,bh in sorted(bumps,key=lambda z:z[1],reverse=True):
        softness=u(.32,.92)
        cc=mix(high,mid,.21+softness*.38)
        soft(xx,yy,b*1.5,cc,alpha*.92,bh*1.71)
        circle(xx,yy,b,a(cc,alpha*.28),bh)
        for j in range(6):
            t=u(pi,1.96*pi)
            X=xx+cos(t)*b*.72
            Y=yy+sin(t)*bh*.7
            rr=u(.21,.59)*b
            soft(X,Y,rr*1.55,cc,alpha*.9,rr*u(.87,1.22))
            circle(X,Y,rr,a(high,alpha*.16),rr*.54)
        soft(xx-b*.1,yy-bh*.28,b*1.2,high,alpha*.67,bh*.88)
    soft(x,y+.5*h,w*1.55,low,alpha*.75,h*1.91)
    for _ in range(23):
        xx=x+u(-1,1)*w
        yy=y+u(-.6,.84)*h
        rr=u(.04,.38)*w
        soft(xx,yy,rr,pick([mid,high,low]),alpha*u(.22,.62),rr*u(.21,.49))
    for _ in range(17):
        xx=x+u(-1,1)*w
        yy=y+u(-1.12,.84)*h
        rr=u(.03,.24)*w
        line([(xx-rr,yy),(xx+rr*.53,yy-1.3),(xx+rr,yy-2)],a(high,alpha*u(.05,.28)),u(.7,2.7))

def bank(y,w,h,opacity):
    colors=choose(('fffce4','ffc48e','e2857d'),('fff39e','ff976e','a75b8f'))
    for i in range(round(W/w*.8)+1):
        x=i*w*1.26-D+u(-w*.32,w*.42)
        z=u(.77,1.44)
        puff(x,y+u(-.73,.87)*h,z*w,z*h,*colors,opacity)

def sun():
    x,y=SUN_X,SUN_Y
    # Long, irregular filaments in the chromosphere and a hot inner rim.
    if eclipse:
        belt(x,y,255,[('90388f',69),('ff5c32',113),('fd8e1b',229),('ffdb39',252)])
        for j in range(930):
            t=u(0,tau)
            r=38+u(14,43)*(.72+.23*sin(13*t)+.26*sin(4*t))
            line([(x+cos(t)*40,y+sin(t)*40),(x+cos(t+.015)*r,y+sin(t+.015)*r)],a('ffc22e',ri(14,48)),u(.28,1.5))
        for k in range(6):
            circle(x,y,40-k*.8,a('ffe654',55),43-k*.9)
        circle(x,y,37.8,'fff397',39.3)
        circle(x,y,36.3,'421834',37.6)
        circle(x-1.4,y-1.3,34,'1d1537',36)
        circle(x-2,y-2,32,'120f2c',35)
        soft(x+12,y+13,28,'6a264c',47)
        soft(x+27,y+31,67,'ffb700',142)
        soft(x+28,y+31,16,'fffacd',248)
        stroke(x-31,y+31,x+89,y+31,a('ffffbc',122),.56)
        soft(x+27,y+31,147,'ffdf66',159,3.4)
        soft(x+27,y+31,111,'fff877',100,13)
    else:
        belt(x,y,384,[('ffffcd',110),('fff2a9',168),('fffacf',234),('ffffd7',255)])
        circle(x,y,31,'fffffa',37)
        for rr in [64,66,90]:
            d.ellipse([point(x-rr,y-rr),point(x+rr,y+rr)],outline=a('ffffdf',94),width=1)
        soft(x,y,251,'fffbd5',86,15)
    for j in range(5):
        t=.6+j*.26
        rr=u(55,91)
        X=x+cos(t)*rr
        Y=y+sin(t)*rr
        circle(X,Y,u(.6,1.66),'ffe891')

def atmosphere():
    palette=choose(['45709c','fee2a6','ffb777','ff9963','ce6978','785781'],['41296a','e98282','ffb769','cf5774','8c4870','412351'])
    stops=[-EXTRA,106,177,294,480,H-EXTRA]
    for k in range(5):
        for j in range(stops[k],stops[k+1]):
            col=mix(palette[k],palette[k+1],(j-stops[k])/(stops[k+1]-stops[k]))
            rect(-D,j,1280+D,j+1,col)
    if eclipse:
        for i in range(653):
            x,y=u(-D,1280+D),u(-EXTRA,230)
            circle(x,y,u(.25,1.1),a('ffe9df',ri(71,215)))
    else:
        for i in range(653):R.random();R.random();R.random();R.random()
    for j in range(60):
        x,y=u(-D,1280+D),u(-EXTRA,205)
        w,h=u(42,207),u(2,27)
        soft(x,y,w,choose('ffdebd','d6a7d0'),ri(40,115),h)
    bank(152,148,37,155)
    for _ in range(13):
        soft(u(-200,1480),u(87,165),u(82,276),'ffdf90',148,u(9,42))
    belt(SUN_X,SUN_Y,484,[(choose('ffe9ae','d9657a'),142),(choose('ffea9d','c05758'),131)])


def arch(x,y,rx,ry,thick,angle,start,end,stones,depth,gear=False,distant=.0):
    """Volumetric arc of dovetailed segments, optionally bearing brass teeth."""
    def P(t,dr=0,z=0):
        X,Y=(rx+dr)*cos(t),(ry+dr)*sin(t)
        return x+X*cos(angle)-Y*sin(angle)-z*.54,y+X*sin(angle)+Y*cos(angle)+z
    fog=choose('ffddb3','f5989e')
    gold=choose('cc8544','bb7161')
    stone=choose('f8dcad','ffbd97')
    def material(c):return mix(c,fog,distant)
    deep=material(choose('623d50','342154'))
    seam=material(choose('583545','2e204e'))
    shine=material(choose('ffe898','ffc96e'))
    edge=material(choose('fffad5','e9976b'))
    blue=material(choose('206780','383771'))
    for i in range(stones):
        t=start+(end-start)*i/stones
        q=start+(end-start)*(i+1)/stones
        def ribbon(r,m):
            return [P(t+(q-t)*j/5,r,m) for j in range(6)]
        for dr in (0,thick):
            poly(ribbon(dr,0)+ribbon(dr,depth)[::-1],mix(deep,blue,dr/thick*.34))
            line([P(t,dr),P(t,dr,depth)],seam,.75)
        poly([P(t),P(t,thick),P(t,thick,depth),P(t,0,depth)],deep)
        poly([P(q),P(q,thick),P(q,thick,depth),P(q,0,depth)],deep)
    for i in range(stones):
        t=start+(end-start)*i/stones
        q=start+(end-start)*(i+1)/stones
        def band(r,s,c):
            poly(ribbon(thick*r,0)+ribbon(thick*s,0)[::-1],c)
        k=(cos(t+angle+1.9)+1)*.45
        shade=material(mix(deep,gold if gear else stone,u(.31,.61)+k*.48))
        band(0,1,shade)
        band(.02,.09,material(mix(gold,shine,k)))
        band(.15,.27,material(mix(deep,blue,.65)))
        band(.74,.79,material(mix(deep,gold,k)))
        band(.85,.94,material(mix(gold,shine,k)))
        line(ribbon(thick,0),edge,1.33)
        line(ribbon(.16*thick,0),shine,.65)
        if not gear:
            line([P(t,thick),P(t,0)],seam,1.15)
            line([P(t+.006,thick),P(t+.006,0)],edge,.77)
            m=(t+q)*.5
            motif=[P(t+.15*(q-t),thick*.52),P(m,thick*.32),P(t+.85*(q-t),thick*.52),P(m,thick*.72)]
            line(motif+[motif[0]],material(gold),1.3)
            if i%3==0:poly(motif,material(blue))
        if gear:
            tooth=thick*u(1.34,1.57)
            def pin(z):
                return [P(t+.15*(q-t),thick,z),P(t+.22*(q-t),tooth,z),P(t+.74*(q-t),tooth,z),P(t+.8*(q-t),thick,z)]
            poly(pin(depth),deep)
            for l in range(3):
                poly(pin(0)[l:l+2]+pin(depth)[l:l+2][::-1],material(mix(gold,deep,.5+.17*l)))
            poly(pin(0),shade)
            line(pin(0),shine,.87)
            line(ribbon(.55*thick,0),shine,.89)
        if i%5==1 and thick>=18:
            m=(t+q)*.5
            xx,yy=P(m,.5*thick)
            circle(xx,yy,thick*.18,seam)
            circle(xx,yy-1,thick*.13,shine)

def rock(x,y,r):
    pts=[]
    for i in range(7):
        t=i*.898+.32
        pts.append((x+cos(t)*r*u(.76,1.1),y+sin(t)*r*u(.52,1.4)))
    poly(pts,choose('8d5b56','43214c'))
    poly([pts[3],pts[4],pts[5],pts[6],(x,y)],choose('ffe0a2','c66c6b'))
    poly([pts[0],pts[1],pts[2],(x,y)],choose('674553','272043'))
    line([pts[3],pts[4],pts[5]],choose('fff1a5','ffb570'),1.1)

def ruins():
    # Receding arcs of a shattered astronomical instrument.
    arch(587,74,169,169,13,.32,-2.18,.35,19,10,False,.81)
    arch(332,89,163,124,14,.33,-3.33,-1.25,16,11,True,.76)
    arch(874,8,168,148,23,-.33,-3.06,-.29,19,14,False,.64)
    arch(-85,189,240,194,23,.13,-3.12,.5,25,13,False,.74)
    arch(793,158,257,201,17,-.29,-3.32,-2.22,16,12,True,.56)
    arch(793,158,257,201,17,-.29,-2,-.07,26,12,True,.59)
    for _ in range(14):
        soft(u(516,1150),u(13,110),u(75,191),choose('fff0b4','ff9892'),122,u(31,97))
    arch(1143,90,227,212,17,-.37,-1.73,2.84,56,18,True,.62)
    arch(1462,88,119,155,33,.34,-3.11,.72,17,13,False,.71)
    for _ in range(30):
        soft(u(-135,1435),u(135,204),u(87,218),'ffc17b',156,u(30,102))
    bank(268,116,65,188)
    arch(66,209,192,219,34,.34,-2.85,-1.04,9,19,False,.25)
    arch(66,209,192,219,34,.34,-.81,.96,8,19,False,.25)
    arch(96,212,228,247,15,.31,-2.72,.88,54,13,True,.24)
    arch(1266,235,214,207,32,-.44,-3.49,-1.84,8,33,False,.28)
    arch(1266,235,214,207,32,-.44,-1.61,-.24,7,33,False,.28)
    arch(1275,198,251,232,19,-.26,-3.37,-.07,41,11,True,.27)
    for i in range(65):
        x=CX+pick([-1,1])*u(337,812)
        y=u(-80,335)
        rock(x,y,u(1.31,9))
    for j in range(24):
        x,y=u(448,891),u(-88,57)
        rock(x,y,u(2,11))
    for x,y in [(758,80),(471,51),(1172,198),(-58,175)]:
        soft(x,y,238,choose('ffedad','ff9582'),102,113)
    bank(395,124,78,218)
    bank(535,155,93,224)
    bank(645,146,108,236)
    bank(737,172,77,220)
    for x,y in [(-17,206),(946,145),(197,177),(1392,336)]:
        soft(x,y,257,choose('ffde9b','bd6893'),124,174)

    sun()

def slab(ri0,ro,t,T,base):
    c=effect(base,u(.904,1.068))
    n=10
    def chopped(rad,s,e,c1,c2):
        return [at(s+(e-s)*i/n,rad+u(-1.4,1.4)) for i in range(n+1)]
    wa=u(1,6)
    wb=u(1,8)
    wc=u(1,7)
    wd=u(1,3.3)
    p=chopped(ri0,t+wa/ro,T-wb/ro,wa,wb)
    q=chopped(ro,t+wc/ro,T-wd/ro,wc,wd)
    left=[at(t,ri0+wa),at(t+u(-.002,.002),ri0+(ro-ri0)*.5),at(t,ro-wc)]
    right=[at(T,ri0+wb),at(T+u(-.002,.002),ri0+(ro-ri0)*.5),at(T,ro-wd)]
    ps=p+right+q[::-1]+left[::-1]
    poly(ps,c)
    line(ps+[ps[0]],a('653e3b',100),.76)
    for side in range(len(ps)):
        x,y=ps[side]
        xx,yy=ps[(side+1)%len(ps)]
        angle=atan2(yy-y,xx-x)
        amt=-cos(angle+.4)*u(.09,.45)
        stroke(x,y+.77,xx,yy+.77,a('fffde8' if amt>0 else '7a3a25',abs(amt)*199),u(.46,1.33))
    if R.random()<.38 and ro-ri0>20:
        e=pick([t,T])
        s=1 if e==t else -1
        r=u(ri0+.23*(ro-ri0),ro-.23*(ro-ri0))
        pts=[at(e+f*s*.1*(T-t),r+u(-3,3)) for f in range(ri(2,6))]
        line(pts,a('674334',111),.79)
        line([(X,Y+1) for X,Y in pts],a('ffead3',138),.6)
    for j in range(ri(23,42)):
        theta=u(t,T)
        r=u(ri0+1,ro-1)
        x,y=at(theta,r)
        z=u(.6,6)
        poly([(x-z,y),(x-z*.36,y+z*.26),(x+z,y-z*.25),(x+z*.2,y-z*.62)],a(pick(['652710','ffffff']),ri(3,16)))


def drum():
    # Layered courses of brass, cladding, and shadow beneath the dial.
    for z,r,c in [(147,450,'422f49'),(107,467,'785354'),(92,476,'422337'),
                  (87,479,'b67949'),(83,479,'fbc36b'),(75,467,'593146'),
                  (62,470,'226975'),(50,475,'563535'),(47,478,'bf7547'),
                  (44,480,'ffce7d'),(40,478,'624035'),(33,476,'916445'),
                  (23,474,'593146'),(15,479,'cc8842'),(11,479,'fff5b2'),
                  (7,477,'835041')]:
        circle(CX,CY+z,r,c,r*SQ)
    for i in range(25):
        t=i*pi/24
        x,y=at(t,474)
        w=6+sin(t)*10
        z=1.17
        cap(x,y+106,w*.81,w,82,'ad7153','6f3f42','d58745')
        cap(x,y+90,w*.55,w*.55,64,'17465a','15334a','9d5739')
        cap(x,y+101,w*1.2,w*1.1,11,'745056','3d2b40','f0ac56')
        cap(x,y+33,w*1.3,w*1.3,12,'926048','422539','f5cf90')
        cap(x,y+42,w*.6,w*.69,8,'daa051','864344','f5cc66')
    for i in range(49):
        t=i*pi/48
        p=at(t,476,-14)
        q=at(t,475,-34)
        line([p,q],a('6f3237',165),1.36)
        line([(X+1,Y) for X,Y in [p,q]],'e6b967',.78)
    circle(CX,CY,478,'744333',478*SQ)

def local(t,r,s=1):
    """Rotate a flat ornament in dial space before projecting its vertices."""
    def P(x,y):
        return CX+(r-s*y)*cos(t)-s*x*sin(t),CY+((r-s*y)*sin(t)+s*x*cos(t))*SQ
    return P

def numeral(t,r,text,sz):
    # Gold, engraved roman numerals, always facing the centre at their feet.
    def P(x,y):
        return local(t,r,sz)(x,-y*(1.11 if eclipse else 1.))
    def glyph(pts,c,w):
        p=[P(x,y) for x,y in pts]
        line([(x+.7,y+1.4) for x,y in p],a('45201f',223),w+1.1)
        line(p,c,w*.84 if eclipse else w)
        line([(x-.35,y-.24) for x,y in p],'fff8bf',w*.25)
    w=2.76
    ink='fdd178'
    widths={'I':9,'V':17,'X':17}
    x=-sum(widths[v] for v in text)*.5
    for v in text:
        width=widths[v]
        L,R=x+1.5,x+width-1.5
        M=x+width*.5
        if v=='I':
            glyph([(M,-12),(M,12)],ink,w)
            for h in [-12,12]:glyph([(L,h),(R,h)],ink,1.79)
        elif v=='V':
            glyph([(L,12),(M,-12),(R,12)],ink,w)
        else:
            glyph([(L,-12),(R,12)],ink,w)
            glyph([(L,12),(R,-12)],ink,w*.77)
        if v!='I':
            glyph([(L-1,12),(L+2,12)],ink,1.5)
            glyph([(R-2,12),(R+1,12)],ink,1.5)
        x+=width

def jewel(t,r,s,core='45e2df'):
    P=local(t,r,s)
    shape=[P(-1,0),P(0,-1.41),P(1,0),P(0,1.41)]
    poly(shape,'165366')
    line(shape+shape[:1],'633535',4.2)
    line(shape+shape[:1],'ffda75',2.69)
    poly([P(-.67,0),P(0,-1.04),P(0,1.04)],core)
    poly([P(-.67,0),P(0,1.04),P(0,.1)],'c0fff3')
    poly([P(.67,0),P(0,-1.04),P(0,.1)],'1f838a')
    stroke(*P(0,1.05),*P(-.6,0),'fffec1',1.1)

def gild(r,size=3):
    if eclipse:
        if r in (28,37,69,146,434):return
        size*=.67
    ring(r,'905034',size*1.53)
    ring(r,'e39b46',size)
    ring(r-size*.28,'ffe489',max(.62,size*.25))

def ground():
    rows=[(1,53,6),(54,104,12),(105,159,12),(160,222,18),(223,279,24),
          (280,348,24),(349,378,36),(379,421,24),(422,437,36),(438,471,48)]
    for j,(r,ro,n) in enumerate(rows):
        base=['d6a15c','d6b47e','edc49e','eec8a2','eab794','f3caaa','d69c70','195263','d99251','d9a77b'][j]
        for i in range(n):
            t=-pi/2+tau*i/n+(.5*tau/n if j%2 else 0)
            slab(r,ro,t,t+tau/n-.93/ro,base)
    for r in [104,159,222,279,348]:ring(r,a('715039',93),1.1)
    # Ivory and gold hour sectors.
    for i in range(12):
        t=-pi/2+i*tau/12
        P=local(t,0)
        diamond=[P(-9,-304),P(0,-331),P(9,-304),P(0,-167)]
        poly(diamond,a('aa753d',112))
        poly([P(0,-331),P(9,-304),P(0,-167)],a('fff4c6',193))
        stroke(*P(0,-157),*P(0,-335),a('8e4f33',146),1.1)
        stroke(*P(1.13,-157),*P(1.12,-335),a('fff7cb',226),1)
        for sign in [-1,1]:
            if eclipse:continue
            for j in range(2):
                pts=[(9,-304),(18,-312),(39,-322),(50,-326),(64,-325),(73,-319),(76,-308),(73,-298),(64,-292),(52,-297),(50,-306),(57,-310)]
                line([P(x*sign,y+j*1.63) for x,y in pts],a('9c6635' if j==0 else 'fffed7',57),2)
            arab=[[12,0],[25,-7],[28,-18],[21,-25],[9,-23],[5,-16],[11,-11],[16,-12],[15,-16]]
            line([P((x+3)*sign,y-317) for x,y in arab],a('996039',63),1.46)
        k=t+pi/12
        segment(106,345,t+.015,k-.03,a('fff4cb',31))
        line([at(k,106),at(k,348)],a('93603d',123),1)
    # Central sun with nested compass points.
    gild(158,2.52)

    gild(338,3.2)

    for i in range(24):
        t=-pi/2+i*tau/24
        P=local(t,0)
        reach=199 if i%6==0 else 146 if i%2==0 else 114
        wing=18 if i%2==0 else 8
        ink='a87540' if i%2==0 else 'ab814d'
        fill=choose('297a82','3184a9') if i%6==0 else 'c78e49'
        shape=[P(0,-reach),P(wing,-78),P(0,-52),P(-wing,-78)]
        poly(shape,a(fill,192))
        poly([P(0,-reach),P(wing,-78),P(0,-52)],a('ffdf8e',192))
        line(shape+shape[:1],a(ink,191),1.43)
        if i%2==0:
            line([P(0,-reach+14),P(6,-80),P(0,-65),P(-6,-80),P(0,-reach+14)],a('fffacf',178),1.16)
    for i in range(72):
        t=tau*i/72
        line([at(t,146),at(t,155)],a('c58340',160),1.66)
    circle(CX,CY,70,'af713d',70*SQ)
    circle(CX,CY,64,'36848c',64*SQ)
    for i in range(12):
        P=local(tau*i/12,0)
        poly([P(0,-61),P(8,-29),P(-8,-29)],'fbc76e')
        poly([P(0,-61),P(0,-29),P(-8,-29)],'ffec9d')
    circle(CX,CY,36,'e3b461',36*SQ)
    for r in [28,37,63,69,76]:gild(r,2.15)
    jewel(-pi/2,0,12)
    # Graduated minutes, interlaced brass bezels, and the hours.
    for i in range(180):
        if eclipse and i%3:continue
        t=tau*i/180
        l=23 if i%15==0 else 17 if i%3==0 else 8
        line([at(t,374),at(t,374-l)],'895237',2.9 if i%3==0 else 1.3)
        line([at(t+.004,374),at(t+.004,374-l)],'ffecaa',1.26 if i%3==0 else .81)
    for i in range(12):
        t=-pi/2+tau*i/12
        numeral(t,400,['XII','I','II','III','IV','V','VI','VII','VIII','IX','X','XI'][i],1.13)
        for k in [-1,1]:
            for j in [1,2]:
                P=local(t+k*.162,400)
                line([P(-17,2.2*j),P(0,2.2*j-2.7),P(18,2.2*j)],'e5ac5a',.86)
        jewel(t+pi/12,400,9)
    for r,size in [(376,5),(423,5),(434,2.5),(470,4)]:
        gild(r,size)
    for i in range(48):
        t=tau*i/48
        P=local(t,452)
        if i%4==0:jewel(t,451,11)
        if i%4==2 and not eclipse:
            for sign in (-1,1):
                p=[P(-37,sign*2),P(-9,sign*4),P(0,sign*9),P(12,sign*2),P(32,sign*2)]
                line(p,a('8a4833',165),1.56)
                line([(X,Y-1) for X,Y in p],a('ffedaa',165),1.14)


def cloth(x,y,dx,dy,h,far=False):
    """Ruched sail horn suspended on two gilded cables."""
    mag=abs(dx)
    def F(s,t):
        xx=x+dx*s+17*sin(pi*t)*(s+.2)
        yy=y+dy*s+25*sin(s*pi)+h*t*(1-s**1.26)*(.91+.09*sin(s*8))
        yy+=4*sin(s*pi*3)*(1-t)
        return xx,yy
    gold=choose('ffc957','eca462')
    bright=choose('fff8b0','ffcd80')
    dark=choose('213052','241e49')
    blue=choose('117999','344b87')
    if far:dark=mix(dark,choose('ffb387','9e5175'),.18)
    for i in range(64):
        s=i/64
        k=s+.72*sin(s*pi*3)+.29*sin(pi*s*9+.5)
        p=[F(s,j/10) for j in range(11)]
        q=[F(s+1/64,j/10) for j in range(11)]
        poly(p+q[::-1],mix(dark,blue,k*.67+.28))
    for t in [0,.04,.91,.97]:
        line([F(i/64,t) for i in range(65)],bright if t==0 else gold,1.7 if t==0 else 1.26)
    for s in [0,.034,.94]:
        line([F(s,i/16) for i in range(17)],gold,1.5)
    for s in [.23,.49,.75]:
        line([F(s,i/16) for i in range(17)],a('4ed4e9',97),1.24)
    for i in range(24):
        s=i/24
        line([F(s,.91),F(s+.024,.78),F(s+.04,.91)],a(gold,168),1.16)
    xx,yy=F(.31,.41)
    r=min(mag*.12,h*.112)
    for i in range(12):
        t=tau*i/12
        def Q(off,k):return xx+cos(t+off)*k*r,yy+sin(t+off)*k*r
        poly([Q(0,1.69 if i%3==0 else 1.37),Q(-.19,.76),Q(.19,.76)],a(gold,209))
    d.ellipse([point(xx-.71*r,yy-.71*r),point(xx+.71*r,yy+.71*r)],outline=a(gold,217),width=S*2)
    circle(xx,yy,.36*r,gold)
    for j in [0,1]:
        X,Y=F(j,0)
        circle(X,Y,3.5,bright)
    line([F(i/30,-.06) for i in range(31)],a('74434a',190),1.4)

def mast(x,y,s):
    gold=choose('f5b757','c97660')
    light=choose('ffeed2','ffd984')
    for shift,w,t,h,c in [(0,25,21,14,'734147'),(12,20,20,10,gold),
                            (17,15,7,58,'135771'),(68,11,13,11,gold),
                            (78,7,3,144,'6b403c'),(220,7,6,10,gold),
                            (229,5,0,23,light)]:
        cap(x,y-shift*s,w*s,t*s,h*s,c,'673642',light)
    stroke(x-5*s,y-82*s,x-2*s,y-225*s,gold,2.4*s)
    stroke(x-6*s,y-82*s,x-2.55*s,y-225*s,light,.85*s)
    ring_y=y-110*s
    d.ellipse([point(x-19*s,ring_y-19*s),point(x+19*s,ring_y+19*s)],outline=rgb(gold),width=round(S*s*3))
    poly([(x,ring_y-13*s),(x+7*s,ring_y),(x,ring_y+13*s),(x-7*s,ring_y)],'74d7cf')
def sails():
    cloth(885,2,234,-148,151,True)
    cloth(-52,94,199,-75,204,True)
    cloth(1080,107,254,-237,221)
    cloth(151,124,-279,-85,249)
    cloth(1350,373,176,-156,271)
    cloth(-195,280,171,-70,308)
    for x,y,s in [(151,342,.98),(1080,325,.98),(-195,560,1.25),(1350,654,1.26),(-52,308,.98),(885,208,.88)]:
        target=452 if x<640 else 846
        extent=102 if y<370 else 32
        shade=choose('76424a','421f49')
        bright=choose('f4be65','e8a65d')
        for z in (0,14):
            stroke(x,y-14+z,target,y+extent+z,shade,10)
            stroke(x,y-18+z,target,y+extent-4+z,bright,2)
        mast(x,y,s)
        if y<370:
            line([(x,y-225*s),(x-26,y-246*s),(x-149,-122)],choose('aa7040','c48d75'),1.5)
            line([(x,y-225*s),(x+49,y-276*s),(x+202,-132)],bright,1.2)
        for j in range(3):
            cap(x,y+8+j*7,27*s-j*7*s,23*s-j*7*s,9,bright,shade,'ffd690')
        circle(x,y+24,4,bright)
        n=round(abs(x-target)/15)
        for i in range(n):
            X=x+(target-x)*i/n
            Y=y-16+(extent+14)*i/n
            stroke(X,Y,X,Y+13,shade,2.2)
            stroke(X+.3,Y,X+.3,Y+12,bright,.64)
    for X,Y,l in [(-126,39,1.13),(1334,-130,.93),(1526,217,1.63),(-24,210,1.04),(147,19,.85)]:
        stroke(X,Y,X-34,Y-650,'905542',2.5)
        stroke(X-1,Y,X-35,Y-650,'ffe097',1.15)
        circle(X,Y,6*l,'754739')
        circle(X,Y,3*l,'ffde99')


def gnomon():
    # A shard of a monumental hour hand, clamped to the ten-o'clock section.
    x,y=323,181
    end=(936,544)
    shade=choose('30224b','170e36')
    for j in [0,1]:
        f=j*2.35
        poly([(x-39+f,y+17),(x+33+f,y-15),(end[0]+f,end[1]),(x+41+f,y+67)],a(shade,53 if not j else 40))
    line([(x+30,y-15),end],a(shade,76),1.35)
    line([(x+39,y+64),end],a(shade,74),1.45)
    # Foreshortened brass socket.
    x,y=319,171
    for j,(rx,h,c) in enumerate([(60,14,'71373a'),(59,12,'ecae53'),(52,9,'145365'),(45,7,'efb043')]):
        points=[(x+rx*cos(t*.131),y-j*6-rx*cos(t*.131)*.43+h*sin(t*.131)) for t in range(49)]
        poly(points,c)
        line(points[:25],choose('ffe991','ffd36c'),1.69)
    # Chipped limestone with a gilded bevel and turquoise channel.
    jag=[(304,43),(310,47),(313,56),(316,60),(312,65),(319,69),(322,73),(323,79),
         (330,83),(329,88),(332,93),(339,97),(337,105),(345,110),(349,118),(360,127)]
    poly([(281,172),(289,62),(304,43),(294,161)],choose('9b5540','69384a'))
    poly([(289,62),(294,61),(304,44),(291,79),(284,153)],choose('c18448','af5855'))
    poly([(282,170)]+jag+[(365,129)],choose('e6a048','b36250'))
    poly([(282,170),(304,43),(310,60),(300,158)],'f5d27a')
    poly([(290,153),(301,69),(351,132)],'784235')
    poly([(295,145),(303,77),(345,132)],choose('176273','2c365b'))
    poly([(295,145),(303,77),(313,137)],choose('3cb3ba','4472a8'))
    line([(286,158),(303,60),(355,130),(286,158)],'ffe18a',2.24)
    line([(290,61),(304,43),(282,169)],'fff5bb',2.9)
    line(jag,'fff4b1',2.73)
    for j,(xx,yy) in enumerate(jag[1:-1]):
        if j%2==0:
            poly([(xx,yy),(xx+3,yy+7),(xx-4,yy+3),(xx-3,yy+7),(xx-11,yy+9)],a('783139',121))
        else:
            rock(xx+u(3,10),yy-u(4,8),u(1.4,4.6))
    line([(298,89),(305,99),(297,107),(298,116)],a('824832',177),1.23)
    line([(349,132),(325,141),(307,143),(283,159)],'ffe6a7',1.64)
    for r,c in [(13,'63302b'),(11,'ffcb62'),(8,'183d58'),(5,'68efe1'),(2,'ffffe5')]:
        circle(310,120,r,c)
    for dx,dy in [(-35,0),(0,-14),(31,-27)]:
        circle(x+dx,y+dy,3.7,'793b29')
        circle(x+dx-1,y+dy-1,2.7,'ffeda8')
    soft(304,48,57,'fff994',111)


def scar(x,y,w,h,t,shadow,lit=True):
    # Rock chips have a deep face below a plane catching the grazing light.
    dx,dy=cos(t)*w,sin(t)*w*.66
    P=lambda s,r:(x+s*dx-r*h*sin(t),y+s*dy+r*h*cos(t)*.76)
    q=[P(-1,0),P(-.38,-.37),P(.46,-.12),P(1,0),P(.3,.34),P(-.09,1),P(-.51,.36)]
    poly(q,a(shadow,146))
    poly([q[0],q[1],q[2],P(-.12,.22)],a('532038',87))
    line(q[3:]+[q[0]],a('ffdb8a' if lit else 'ffd8a1',214),1.15)
    if lit:
        line(q[:4],a('ffe66f',224),.86)

def fracture(x,y,dx,dy,width,fire=False,split=True):
    # Fracture follows a short zigzag of irregular planes and occasional spurs.
    n=max(3,round((abs(dx)+abs(dy))/7))
    p=[(x,y)]
    for i in range(1,n):
        k=i/n
        v=min(1.,sin(k*pi)*3.)*u(-.08,.08)
        p.append((x+dx*k+dy*v,y+dy*k-dx*v*.6))
    p.append((x+dx,y+dy))
    if split and n>5:
        X,Y=p[n//2]
        f=pick([-1,1])
        fracture(X,Y,.33*dx+f*.4*dy,.33*dy-f*.4*dx,width*.64,False,False)
    line([(X+.5,Y+1.21) for X,Y in p],a('ffe7b6',194),width*1.32)
    line(p,a('562a36',157),width)
    if fire:
        line(p,a('f27913',52),width*4)
        line(p,'ffc542',width*1.42)
        line(p,'fff396',width*.62)
        for X,Y in p[1:-1:3]:
            soft(X,Y,width*12,'ffad0c',63,width*8)
            soft(X,Y,width*5,'fff581',155,width*2.8)
    if width>1.05:
        X,Y=pick(p)
        scar(X,Y,width*u(2,4),width*u(1.3,3),atan2(dy,dx),'8c4e45',fire)

def erosion():
    # Break only a few joints; most of the centre is clear for the duel.
    for j in range(66):
        t=u(0,tau)
        r=pick([160,222,279,348,365,441])
        x,y=at(t,r)
        c=pick(['a1553a','714053','9b6554'])
        for _ in range(ri(2,6)):
            off=u(-.065,.065)
            X,Y=at(t+off,r+u(-2,2))
            scar(X,Y,u(1.4,6),u(1.2,5),t+pi/2,c,False)
        if j%3==2:
            T=t+u(-.45,.42)
            l=u(14,47)
            fracture(x,y,cos(T)*l,sin(T)*l*.7,u(.8,1.7),False)
    for t,r,extent in [(.48,348,.22),(2.94,279,.16),(1.33,348,.23),(4.18,222,.39),(5.44,348,.26),(4.84,348,.1),(.34,159,.23)]:
        for h,c in [(9,a('ff7e26',38)),(4,a('ffad32',122)),(1.6,'fff781')]:
            arc(r,t,t+extent,c,h)
        for j in range(4):
            x,y=at(t+j*extent*.28,r)
            soft(x,y,35,'ffa824',72,20)
        x,y=at(t,r)
        fracture(x,y,cos(t)*u(16,49),sin(t)*u(24,40),1.31,True)
    # Lower rim damage is pronounced, the number track is protected.
    for t in [.27,.86,1.1,1.73,1.97,2.42,2.75,3.54,4.26,4.82,5.49,6.19]:
        x,y=at(t,475)
        X,Y=at(t+u(-.06,.06),pick([425,437]))
        fracture(x,y,X-x,Y-y,u(2.55,4.39),R.random()<.72)
        for j in range(5):
            X,Y=at(t+u(-.07,.07),u(445,475))
            scar(X,Y,u(3,11),u(4,8),t+.9,'8f4442',False)

def marble(x,y,w,h,lean=0,dark=0):
    # Freestanding pieces of quarried stone. Facets share a single light axis.
    top=mix('fff3cf','b08783',dark)
    bright=mix(choose('eead7a','f6895a'),'603852',dark)
    front=mix(choose('b96455','af5263'),'432741',dark)
    shade=mix(choose('704656','5d3456'),'251d3a',dark)
    cut=mix('fbd1ad','995464',dark)
    # Give each break its own bevel, lean and direction of fracture.
    taper=u(-.2,.19)
    rake=u(-.14,.22)
    skew=u(-.08,.09)
    warp=u(-.11,.102)
    def p(a,b):
        aa=a*(1+b*taper)+sin(b*4.4)*skew+warp*sin(a*6.1)
        bb=b+a*rake+rake*.28*sin(7*b+3*a)
        return x+w*aa+lean*bb,y-bb*h
    pts=[p(-.5,.02),p(-.57,.52),p(-.4,.92),p(-.16,1.0),p(.08,.97),p(.27,.81),
         p(.51,.73),p(.46,.4),p(.56,.06),p(.28,-.03),p(-.28,-.02)]
    poly(pts,shade)
    ridge=[p(-.13,.74),p(-.04,.53),p(-.1,.23),p(.05,.0)]
    poly(pts[:3]+ridge+[pts[-1]],bright)
    poly([pts[2],pts[3],pts[4],pts[5],pts[6],p(.12,.74),ridge[0]],top)
    poly([pts[2],ridge[0],p(.12,.74),pts[6],p(.32,.72),p(.11,.7),p(-.16,.71)],cut)
    poly([ridge[0],p(.12,.74),pts[6],p(.28,.51),p(.34,.21),pts[9]]+ridge[::-1],front)
    poly([pts[2],pts[1],p(-.41,.46),p(-.26,.57)],cut)
    poly([pts[7],p(.17,.53),p(.32,.24),pts[8]],a('3c1f3d',99))
    poly([pts[2],pts[3],p(-.15,.92),p(-.23,.82)],a('ffe7bb',187))
    for i in range(13):
        b=u(.14,.71)
        c=pick([a(shade,68),a(cut,49),a(front,49)])
        f=u(-.39,.26)
        poly([p(f,b),p(f+u(.03,.11),b+u(-.03,.03)),p(f-.05,b-u(.02,.19))],c)
    line(pts[1:5],'ffe49a',1.53)
    line(pts[2:7],a('ffffc9',140),1.43)
    line([pts[2],ridge[0],p(.18,.74),pts[6]],a('ffce75',168),1.68)
    line(ridge,a('ec8143',133),1.19)
    if w>25:
        Q=p(-.09,.74)
        fracture(*Q,w*.23,-h*.19,1.44,False)
        fracture(*p(.35,.72),-w*.28,-h*.09,1.24,False)
        if h>60 and R.random()>.24:
            fracture(*p(-.06,.66),w*u(-.27,.24),h*u(.26,.6),1.64,R.random()<.57)
            poly([p(-.46,.23),p(.27,.18),p(.3,.24),p(-.43,.32)],a('7a362a',153))
            line([p(-.46,.32),p(.08,.27),p(.3,.24)],'ffc258',1.6)
            line([p(-.39,.3),p(.31,.21)],a('ffdf80',162),1.5)
        for j in range(4):
            scar(*p(u(-.3,.15),u(.75,.88)),u(1.8,5.2),u(1.2,4),.1,'87402f',False)
    soft(*p(-.42,.65),w*1.4,'ff8730',90)

def ruins_near():
    for x,y,w,h,lean in [(96,521,109,187,-23),(1162,428,121,243,22),
                         (225,251,69,141,-34),(585,105,42,54,-9),
                         (828,141,65,98,31),(1004,225,104,148,39),
                         (1133,529,83,106,23),(-102,573,103,179,-28),
                         (1373,545,104,174,45)]:
        marble(x,y,w,h,lean,.17)
        for j in range(3):
            marble(x+u(-.7,.7)*w,y+u(-.06,.29)*h,w*u(.31,.67),h*u(.2,.65),lean*.31,u(0,.46))
        for j in range(4):
            rock(x+u(-.8,.7)*w,y-u(.6,1.3)*h,u(1.3,5))
        soft(x-w*.54,y-h*.76,w*1.66,'ffae55',74,h*.92)
        if y>260:
            soft(x,y+h*.12,w*1.8,choose('ffc78c','e59383'),152,h*.56)

def ruins_front():
    for x,y,w,h,lean in [(-60,781,213,223,-48),(1290,784,236,196,58),
                         (285,748,140,152,-58),(1021,755,174,157,70),
                         (124,744,164,106,7),(1129,772,185,96,21)]:
        marble(x,y,w,h,lean,.43)
        for j in range(3):
            marble(x+u(-.82,.66)*w,y+u(-.07,.09)*h,w*u(.3,.56),h*u(.18,.65),lean*.41,u(.31,.63))
    for i in range(36):
        t=pi*i/35
        if t<.23 or t>pi-.23 or R.random()<.39 or eclipse:continue
        x,y=at(t,u(477,501),-u(39,66))
        marble(x,y,u(31,69),u(29,63),u(-22,22),.42)
    # Sunlit chips around the rim.
    for j in range(19 if eclipse else 53):
        t=u(0,tau)
        if sin(t)<-.59:continue
        x,y=at(t,u(448,466))
        r=u(1,4)
        circle(x+1.6*r,y+1.2*r,r*2,a('723e43',88),r)
        rock(x,y,r)



def sundown():
    # At the lower camera angle, a broken orrery hangs above the cloud layer.
    stops=[(-EXTRA,'241346'),(5,'513174'),(82,'a25385'),(157,'ff9472'),
           (210,'ffe39e'),(286,'e97969'),(440,'814362'),(720,'392348')]
    for (top,first),(bottom,last) in zip(stops,stops[1:]):
        for j in range(top,bottom):
            rect(-D,j,1280+D,j+1,mix(first,last,(j-top)/(bottom-top)))
    for j in range(282):
        x,y=u(-190,1420),u(-110,131)
        circle(x,y,u(.25,.85),a('ffd4ac',ri(76,205)))
    for _ in range(55):
        soft(u(-D,1280+D),u(-56,182),u(57,235),'ffac82',ri(21,70),u(2,17))
    arch(80,160,231,202,25,.41,-2.45,.63,31,13,False,.75)
    arch(468,167,170,129,8,.18,-2.49,-.48,43,11,True,.8)
    arch(730,175,147,141,14,-.41,-2.98,-.71,16,7,False,.75)
    arch(1066,219,210,237,18,.4,-3.14,-.18,35,22,True,.72)
    arch(1470,153,300,167,29,.09,-2.94,.64,28,23,False,.65)
    bank(192,128,47,127)
    soft(552,167,440,'ffcd9d',128,176)
    arch(149,226,205,209,26,-.33,-2.88,-.39,22,15,False,.35)
    arch(152,222,232,245,13,-.33,-2.56,.41,36,14,True,.42)
    # Foreshortened sections on opposing axes, separated by missing teeth.
    arch(658,197,211,166,16,-.57,-1.35,.3,19,14,True,.43)
    arch(660,197,179,142,20,-.57,-1.33,-.78,5,12,False,.41)
    arch(660,197,179,142,20,-.57,-.58,.22,6,12,False,.31)
    arch(1047,176,122,148,23,.22,-3.66,-2.16,11,15,False,.31)
    arch(1305,244,219,200,20,.4,-3.09,.6,27,12,False,.4)
    for x,y in [(330,129),(442,167),(769,201),(982,182),(163,193)]:
        soft(x,y,213,'ffbd81',135,106)
    for j in range(67):
        x,y=u(78,1122),u(34,219)
        if abs(x-SUN_X)<86:continue
        size=pick([1.5,2.2,5.8,8.6])
        rock(x,y,size*u(.66,1.14))
    for x,y,w,h in [(216,257,136,46),(380,203,85,31),(630,220,97,28),
                    (760,199,99,39),(958,214,160,34),(1094,228,181,59)]:
        puff(x,y,w,h,'fff5bd','ffbd85','db6c76',214)
    bank(315,153,56,221)
    bank(463,149,106,224)
    bank(648,146,91,234)
    soft(592,215,510,'ffb860',108,46)
    soft(SUN_X,SUN_Y,186,'ffba63',148)
    sun()

def horizon_sails():
    # The upper rim must stay free for heads and telegraphs.
    for x,y,dx,h,scale in [(196,159,-249,221,.96),(1029,148,248,197,.94),
                           (861,44,154,119,.69),(-58,290,148,180,1.0),
                           (1362,285,203,261,1.06)]:
        cloth(x,y,dx,-179,h,True)
        mast(x,y+221*scale,scale)
        if x==861:
            cap(x,255,11,7,63,'a36455','412440','ffd869')
            cap(x,207,14,17,8,'8e4a46','49223c','ffd976')
            cap(x,228,18,14,12,'a66850','512947','ffcb6c')
            soft(x,215,121,'ffba76',174,60)
        stroke(x,y,x+61,-112,'a87250',1.01)
        stroke(x,y,x-93,-112,'cc8b67',.87)
    soft(845,185,234,'ffa883',124,115)
    for x,y,w,h,lean in [(-58,489,149,173,-51),(126,510,89,178,-45),
                         (1165,505,134,173,32),(1327,463,128,168,33)]:
        marble(x,y,w,h,lean,.25)
        marble(x-27,y+42,w*.64,h*.41,.6*lean,.47)
    for _ in range(7):
        soft(u(733,1154),u(207,233),u(82,169),'ffc47e',117,u(7,26))

def sundial_shard():
    # Fallen tip of a sundial. The chipped top profile faces the eclipsed sun.
    shade='261335'
    far=(969,493)
    poly([(267,268),(372,237),far,(386,321)],a(shade,87))
    line([(373,239),far],a('2b143b',132),1.36)
    line([(265,269),(385,322),far],a('691e26',85),1.2)
    poly([(239,269),(250,281),(291,276),(367,245),(398,232),(388,222)],'753442')
    poly([(239,269),(250,281),(291,276),(262,261)],'ac6844')
    stroke(249,279,291,275,'ffdc66',1.24)
    for x,y,w,h,c in [(321,255,88,13,'522443'),(321,251,86,12,'9f5647'),
                       (321,247,82,11,'f4be76'),(322,242,74,10,'774433')]:
        pts=[(x+w*cos(t*.131),y-.27*w*cos(t*.131)+h*sin(t*.131)) for t in range(49)]
        poly(pts,c)
        line(pts[:25],'ffda8c',1.72)
    top=[(253,257),(260,251),(276,245),(278,237),(302,219),
         (311,218),(316,211),(328,209),(325,204),(341,195),
         (354,186),(364,188),(367,182),(379,173),(390,173),
         (397,164),(409,157),(417,158),(421,152),(438,142),
         (443,144),(455,134),(465,132)]
    bottom=[(453,152),(447,155),(434,180),(429,182),(422,197),(414,202),
            (409,211),(396,221),(381,228),(343,242),(284,257)]
    poly([(334,245),(436,171),(425,193),(400,226),(388,227)],'784148')
    poly(top+bottom,'a35238')
    poly([(253,257),(443,149),(420,192),(409,211),(388,222),(337,240)],'a76652')
    poly(top+[(434,157),(271,257)],'ffae57')
    poly([(253,257),(278,237),(350,190),(332,217),(291,250)],'eb9d65')
    poly([(266,257),(306,232),(444,149),(399,214),(378,225)],'603341')
    poly([(266,257),(321,218),(434,159),(416,180),(312,245)],'26475e')
    poly([(285,246),(340,211),(427,163),(404,187),(322,232)],'22b7b2')
    poly([(308,235),(423,165),(347,218)],'b5fff3')
    poly([(282,250),(353,211),(326,232)],'00e6d9')
    poly([(314,246),(408,188),(395,210),(371,223)],'5f3e43')
    poly([(330,238),(407,188),(385,215)],'ba6951')
    poly([(349,231),(399,196),(384,214)],'f7b86d')
    line(top,'ffe29a',3.14)
    line([(260,255),(322,218),(436,155),(399,213),(268,256)],'ffb656',2.6)
    line([(285,246),(425,164)],'e1fff8',1.15)
    line([(286,249),(380,224),(407,202)],'ffd37c',1.75)
    for i,(xx,yy) in enumerate(top[3:-1:2]):
        poly([(xx,yy),(xx+3,yy+8),(xx-9,yy+12),(xx-5,yy+6)],a('7f3836',138))
        if i%3==0:rock(xx-2,yy-8,u(2,4))
    fracture(420,183,-15,28,1.28)
    fracture(286,233,9,15,1.12)
    for r,c in [(12,'652837'),(10,'ef9b44'),(8,'10415a'),(6,'32ddce'),(3,'d4fffb')]:
        circle(351,211,r,c)
    soft(351,211,50,'97fff3',86,17)
    soft(464,133,48,'ffdf6b',196)
    soft(464,133,28,'fff9c2',147,2.1)

def lighting(im):
    p=np.array(im.resize((W,H),Image.Resampling.LANCZOS),dtype=np.float32)
    y,x=np.mgrid[-EXTRA:H-EXTRA,-D:1280+D].astype(np.float32)
    rad=np.hypot(x-CX,(y-CY)/SQ)
    floor=np.clip((475-rad)*.45,0,1)
    clock=np.clip((rad-373)/3,0,1)*np.clip((423-rad)/3,0,1)
    n0=noise(13,12)-.5
    n1=noise(35,41)-.5
    n2=noise(88,112)-.5
    n3=noise(221,280)-.5
    n4=noise(516,601)-.5
    grain=.046*n0+.065*n1+.043*n2+.055*n3+.036*n4
    p*=1+(grain*(.54+.46*floor))[:,:,None]
    # Mineral bands emerging from the coralline limestone.
    calcium=np.sin(.024*x+.033*y+4*n0+2*n1+.29*n2+.3*n3)
    raised=np.clip(calcium*4.3+(.49*n4+.43*n2)-3.32,0,1)*floor
    p+=raised[:,:,None]*np.array([7,11,12],np.float32)
    pits=np.clip((n4+n3*.72+n2*.4-.42)*3,0,1)*floor
    p-=pits[:,:,None]*np.array([13,22,17],np.float32)
    if eclipse:
        # The horizon remains incandescent, even when the umbra crosses the dial.
        dial=rad<478
        p[dial]*=np.array([.961,.829,.884],np.float32)
        p[dial]+=np.array([0,10,17],np.float32)
        drum=(y>=CY)&(np.hypot(x-CX,(y-CY-83)/SQ)<479)&~dial
        p[drum]*=np.array([.76,.64,.78],np.float32)
        p[drum]+=np.array([8,5,18],np.float32)
    ray=x-.77*y
    penumbra=n0*.46+n1*.116+n2*.043+n3*.021
    skyshade=np.clip((penumbra+np.sin(ray*.013)*.14-.093)*4,0,1)*floor
    shade=skyshade*.27
    for center,span,amount in [(-319,103,.49),(-168,49,.35),(606,48,.43),(734,26,.58)]:
        shade+=np.clip((span+14-abs(ray-center+n0*19))/33,0,1)*amount*floor
    shade=np.clip(shade,0,.6)
    p+=(np.array(choose([56,59,114],[53,35,97]),np.float32)-p)*shade[:,:,None]
    fx=np.clip((x-98)/1305,0,1)
    fy=(y+EXTRA)/H
    vignette=np.clip(1.10-.32*fy**2.56-.29*((x-CX)/840)**2,.56,1)
    p*=vignette[:,:,None]
    p[:,:,0]*=1.021-.079*fx
    p[:,:,2]*=.974+.148*fx
    distance=np.hypot(x-SUN_X,y-SUN_Y)
    glare=np.exp(-((x-SUN_X)/339)**2-((y-SUN_Y)/162)**2)*np.clip((distance-34)/13,0,1)
    p+=glare[:,:,None]*np.array(choose([27,24,12],[57,38,6]),np.float32)
    rays=np.arctan2(y-SUN_Y,x-SUN_X)
    beam=np.clip(.36+.27*np.sin(rays*26)+.24*np.sin(rays*17)+.11*np.cos(rays*107),0,1)
    p+=(beam*glare)[:,:,None]*np.array(choose([17,14,8],[26,16,3]),np.float32)
    # Selectively bloom exposed brass. Soft light pools, not surface noise.
    halo=np.clip((p[:,:,1]-171)*.017,0,1)*np.clip((p[:,:,0]-p[:,:,2]-61)*.019,0,1)
    blur=Image.fromarray((halo*255).astype(np.uint8)).resize((120,56),Image.Resampling.BILINEAR)
    bloom=np.array(blur.resize((W,H),Image.Resampling.BICUBIC),dtype=np.float32)/255
    p+=bloom[:,:,None]*np.array([25,12,4],np.float32)
    if not eclipse:
        # Preserve the highlight at the centre of the sun after colour grading.
        heart=np.clip((36-np.hypot((x-SUN_X)*1.15,y-SUN_Y))*.53,0,1)
        p+=(np.array([255,255,248],np.float32)-p)*heart[:,:,None]
    p+=rng.normal(0,.82,(H,W,1))
    return Image.fromarray(np.clip(p,0,255).astype(np.uint8))

def render(night):
    global eclipse,rng,SUN_X,SUN_Y,SQ
    eclipse=night
    SQ=choose(.595,.37)
    SUN_X,SUN_Y=choose((756,53),(560,143))
    rng=np.random.default_rng(406)
    im=canvas('#342347')
    activate(im)
    layers=[atmosphere,ruins,sails,ruins_near,drum,ground,erosion,gnomon,ruins_front]
    if eclipse:
        layers=[sundown,horizon_sails,drum,ground,erosion,sundial_shard,ruins_front]
    for j,layer in enumerate(layers):
        R.seed(28897+j)
        layer()
    out=lighting(im)
    target=HERE.parent/('sundial_eclipse.webp' if eclipse else 'courtyard.webp')
    out.save(target,lossless=True,method=4)


if __name__=='__main__':
    render(False)
    render(True)
