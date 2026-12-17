"""Original sundial and eclipse for Ninth Circle. Run with Python, Pillow & NumPy."""
from pathlib import Path
import random, functools
from math import cos,sin,pi,tau,sqrt,atan2
import numpy as np
from PIL import Image, ImageDraw, ImageColor
HERE = Path(__file__).resolve().parent
TARGET = HERE.parent/"courtyard.webp"
S=2
W,H = 1800,720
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
    return (round((x+D)*S),round(y*S))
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
    colors=choose(('fffde1','ffc6a0','ce91a3'),('ffbea0','bb5775','672b65'))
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
            circle(x,y,47-k*.9,a('ffe654',55))
        circle(x,y,43,'fff397')
        circle(x,y,40.6,'421834')
        circle(x-1.4,y-1.3,39.5,'1d1537')
        circle(x-2,y-2,38,'120f2c')
        soft(x+12,y+13,28,'6a264c',47)
        soft(x+27,y+31,67,'ffb700',142)
        soft(x+28,y+31,16,'fffacd',248)
        stroke(x-31,y+31,x+89,y+31,a('ffffbc',122),.56)
        soft(x+27,y+31,75,'ffdf66',120,5)
    else:
        belt(x,y,384,[('ffffcd',110),('fff2a9',168),('fffacf',234),('ffffd7',255)])
        circle(x,y,35,'fffffa')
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
    palette=choose(['5296bf','ffc596','ffc896','ffae85','e89277','b46f77'],['271641','77365f','9b496d','8a3864','572757','3b204f'])
    stops=[0,121,199,309,488,H]
    for k in range(5):
        for j in range(stops[k],stops[k+1]):
            col=mix(palette[k],palette[k+1],(j-stops[k])/(stops[k+1]-stops[k]))
            rect(-D,j,1280+D,j+1,col)
    if eclipse:
        for i in range(653):
            x,y=u(-D,1280+D),u(0,320)
            circle(x,y,u(.25,1.1),a('ffe9df',ri(71,215)))
    else:
        for i in range(653):R.random();R.random();R.random();R.random()
    for j in range(60):
        x,y=u(-D,1280+D),u(0,354)
        w,h=u(42,207),u(2,27)
        soft(x,y,w,choose('ffdebd','d6a7d0'),ri(40,115),h)
    bank(190,172,59,137)
    belt(SUN_X,SUN_Y,484,[(choose('ffe9ae','d9657a'),142),(choose('ffea9d','c05758'),131)])
    sun()


def arch(x,y,rx,ry,thick,angle,start,end,stones,depth,gear=False,distant=.0):
    """Volumetric arc of dovetailed segments, optionally bearing brass teeth."""
    def P(t,dr=0,z=0):
        X,Y=(rx+dr)*cos(t),(ry+dr)*sin(t)
        return x+X*cos(angle)-Y*sin(angle)-z*.54,y+X*sin(angle)+Y*cos(angle)+z
    fog=choose('ffc898','956095')
    gold=choose('cc8544','805087')
    stone=choose('f8dcad','9f78a4')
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
    arch(-85,189,240,194,23,.13,-3.12,.5,25,13,False,.74)
    arch(802,168,277,193,13,-.2,-3.39,-.08,39,12,True,.7)
    arch(1143,90,227,212,17,-.37,-1.73,2.84,56,18,True,.62)
    arch(1462,88,119,155,33,.34,-3.11,.72,17,13,False,.71)
    bank(268,116,65,188)
    arch(66,209,192,219,34,.34,-2.85,-1.04,9,19,False,.25)
    arch(66,209,192,219,34,.34,-.81,.96,8,19,False,.25)
    arch(96,212,228,247,15,.31,-2.72,.88,54,13,True,.24)
    arch(1266,235,214,207,32,-.44,-3.49,-1.84,8,33,False,.28)
    arch(1266,235,214,207,32,-.44,-1.61,-.24,7,33,False,.28)
    arch(1275,198,251,232,19,-.26,-3.37,-.07,41,11,True,.27)
    for i in range(65):
        x=CX+pick([-1,1])*u(337,812)
        y=u(22,335)
        rock(x,y,u(1.31,9))
    bank(395,124,78,218)
    bank(535,155,93,224)
    bank(645,146,108,236)
    bank(737,172,77,220)
    for x,y in [(-17,206),(946,145),(197,177),(1392,336)]:
        soft(x,y,257,choose('ffde9b','bd6893'),124,174)

def slab(ri0,ro,t,T,base):
    c=effect(base,u(.932,1.068))
    n=10
    def chopped(rad,s,e,c1,c2):
        return [at(s+(e-s)*i/n,rad+u(-.55,.55)) for i in range(n+1)]
    wa=u(1,3.3)
    wb=u(1,4.5)
    wc=u(1,4)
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
        return local(t,r,sz)(x,-y)
    def glyph(pts,c,w):
        p=[P(x,y) for x,y in pts]
        line([(x+.7,y+1.4) for x,y in p],a('45201f',223),w+1.1)
        line(p,c,w)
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
    ring(r,'99603e',size*1.66)
    ring(r,'edb85f',size)
    ring(r-size*.28,'fff3ad',max(.62,size*.25))

def ground():
    rows=[(1,53,6),(54,104,12),(105,159,12),(160,222,18),(223,279,24),
          (280,348,24),(349,378,36),(379,421,24),(422,437,36),(438,471,48)]
    for j,(r,ro,n) in enumerate(rows):
        base=['d6a15c','d6b47e','e7cca0','e8d0aa','e5c59c','edd6b2','d5af7a','13697b','cd9252','e2ba80'][j]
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
            for j in range(2):
                pts=[(9,-304),(18,-312),(39,-322),(50,-326),(64,-325),(73,-319),(76,-308),(73,-298),(64,-292),(52,-297),(50,-306),(57,-310)]
                line([P(x*sign,y+j*1.63) for x,y in pts],a('9c6635' if j==0 else 'fffed7',99),2)
            arab=[[12,0],[25,-7],[28,-18],[21,-25],[9,-23],[5,-16],[11,-11],[16,-12],[15,-16]]
            line([P((x+3)*sign,y-317) for x,y in arab],a('996039',125),1.46)
        k=t+pi/12
        segment(106,345,t+.015,k-.03,a('fff4cb',31))
        line([at(k,106),at(k,348)],a('93603d',123),1)
    # Central sun with nested compass points.
    gild(158,2.52)
    gild(165,1.36)
    gild(338,3.2)
    gild(347,1.52)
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
    for r,size in [(376,5),(423,5),(431,3),(438,2),(465,3),(474,6)]:
        gild(r,size)
    for i in range(48):
        t=tau*i/48
        P=local(t,452)
        for sign in (-1,1):
            line([P(-27,0),P(-15,7*sign),P(0,6*sign),P(15,7*sign),P(27,0)],'9f5b2f',1.49)
            line([P(-21,0),P(-12,3*sign),P(0,0),P(12,3*sign),P(21,0)],'ffeda4',1.35)
        if i%4==0:jewel(t,451,12)
        else:
            circle(*at(t,452),2.73,'9c673b',1.92)
            circle(*at(t,452),1.36,'ffef96',1.1)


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
    dark=choose('153b68','18163f')
    blue=choose('1688b1','414785')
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
    cloth(885,2,222,-60,151,True)
    cloth(-52,94,199,-75,204,True)
    cloth(1080,107,254,-164,221)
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
            line([(x,y-225*s),(x-26,y-246*s),(x-104,-6)],choose('aa7040','c48d75'),1.5)
            line([(x,y-225*s),(x+49,y-276*s),(x+122,-6)],bright,1.2)
        for j in range(3):
            cap(x,y+8+j*7,27*s-j*7*s,23*s-j*7*s,9,bright,shade,'ffd690')
        circle(x,y+24,4,bright)
        n=round(abs(x-target)/15)
        for i in range(n):
            X=x+(target-x)*i/n
            Y=y-16+(extent+14)*i/n
            stroke(X,Y,X,Y+13,shade,2.2)
            stroke(X+.3,Y,X+.3,Y+12,bright,.64)
    for X,Y,l in [(-126,39,1.13),(1334,-57,.93),(1526,217,1.63),(-24,210,1.04),(147,19,.85)]:
        stroke(X,Y,X-20,Y-296,'905542',2.5)
        stroke(X-1,Y,X-21,Y-296,'ffe097',1.15)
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


def lighting(im):
    p=np.array(im.resize((W,H),Image.Resampling.LANCZOS),dtype=np.float32)
    y,x=np.mgrid[0:H,-D:1280+D].astype(np.float32)
    rad=np.hypot(x-CX,(y-CY)/SQ)
    floor=np.clip((475-rad)*.45,0,1)
    clock=np.clip((rad-373)/3,0,1)*np.clip((423-rad)/3,0,1)
    n0=noise(15,11)-.5
    n1=noise(48,34)-.5
    n2=noise(154,122)-.5
    n3=noise(522,431)-.5
    n4=noise(W,H)-.5
    grain=.061*n0+.067*n1+.04*n2+.05*n3+.04*n4
    p*=1+(grain*(.34+.66*floor))[:,:,None]
    if eclipse:
        # Night light on warm limestone and luminous brass in the inset track.
        exposed=np.clip((p[:,:,0]-p[:,:,2]-63)/43,0,1)
        intensity=np.clip((p[:,:,0]-147)/70,0,1)
        glow=exposed*intensity
        dial=rad<478
        detailed=np.clip((rad-344)/34,.31,1)
        night=p.copy()
        night[:,:,0]=p[:,:,0]*.32+p[:,:,2]*.24
        night[:,:,1]=p[:,:,1]*.41+p[:,:,2]*.15
        night[:,:,2]=p[:,:,2]*.51+p[:,:,0]*.31+23
        night+=(glow*detailed)[:,:,None]*np.array([117,76,0],np.float32)
        night[clock>.77]+=np.array([5,4,8],np.float32)
        p[dial]=night[dial]*.7+p[dial]*.3
        drum=(y>=CY)&(np.hypot(x-CX,(y-CY-83)/SQ)<479)&~dial
        p[drum]*=np.array([.68,.59,.77],np.float32)
        p[drum]+=np.array([9,5,19],np.float32)
    # A broken colonnade, off-camera, casts slanting bands over the limestone.
    ray=x-.98*y
    bands=np.zeros_like(ray)
    for center,span,amount in [(-317,85,.56),(-103,51,.44),(615,59,.52),(727,23,.55)]:
        bands+=np.clip((span+14-abs(ray-center))/20,0,1)*amount
    shade=bands*floor*.43
    p+=(np.array(choose([51,57,115],[22,13,61]),np.float32)-p)*shade[:,:,None]
    fx=np.clip((x-98)/1305,0,1)
    fy=y/H
    vignette=np.clip(1.06-.28*fy**2.5-.26*((x-CX)/840)**2,.52,1)
    p*=vignette[:,:,None]
    p[:,:,0]*=1.035-.063*fx
    p[:,:,2]*=.989+.14*fx
    glare=np.exp(-((x-SUN_X)/271)**2-((y-SUN_Y)/179)**2)
    p+=glare[:,:,None]*np.array(choose([24,19,8],[18,2,0]),np.float32)
    beads=np.clip(.4+.43*np.sin((ray+.5)*.038)+.17*np.cos(ray*.082),0,1)
    p+=(beads*glare)[:,:,None]*np.array(choose([12,8,2],[13,4,0]),np.float32)
    p+=rng.normal(0,1.13,(H,W,1))
    return Image.fromarray(np.clip(p,0,255).astype(np.uint8))

def render(night):
    global eclipse,rng
    eclipse=night
    rng=np.random.default_rng(406)
    im=canvas('#342347')
    activate(im)
    for j,layer in enumerate([atmosphere,ruins,sails,drum,ground,gnomon]):
        R.seed(28897+j)
        layer()
    out=lighting(im)
    target=HERE.parent/('sundial_eclipse.webp' if eclipse else 'courtyard.webp')
    out.save(HERE/target.name,lossless=True,method=4)
    (HERE/target.name).replace(target)

if __name__=='__main__':
    render(False)
    render(True)
