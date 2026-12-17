"""Original still scenery for Ninth Circle. Regenerate with Pillow and NumPy."""
from pathlib import Path
import math, random, functools
from math import cos,sin,pi,tau,sqrt,atan2
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageColor, ImageChops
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
    return tuple(int(i*n) for i in rgb(c))
def tapered(x,y,b,t,h,c):
    poly([(x-b,y),(x-t,y-h),(x+t,y-h),(x+b,y)],c)
def cap(x,y,b,t,h,c1,c2,c3):
    tapered(x,y,b,t,h,c1)
    poly([(x+t*.55,y-h),(x+t,y-h),(x+b,y),(x+b*.52,y)],c2)
    stroke(x-t,y-h,x+t,y-h,c3,1.1)
def light(x,y,size=1,glow='ff862d'):
    soft(x,y,84*size,glow,40)
    soft(x,y,40*size,glow,56)
    soft(x,y,22*size,'ffa939',72)
    soft(x,y,12*size,'ffdf71',66)
def mountains(y0,h,c1,c2,phase):
    xs=np.linspace(-D,1280+D,301)
    ys=(np.sin(xs/83+phase)*.36+np.sin(xs/30+phase)*.21+np.sin(xs/12)*.068+rng.uniform(-.075,.075,size=len(xs)))*h+y0
    poly(list(zip(xs,ys))+[(1280+D,500),(-D,500)],c1)
    for x,y in list(zip(xs,ys))[:-1]:
        p=u(9,46)
        poly([(x,y),(x+u(0,4),y+5),(x+16,y+p+1),(x+12,y+p+10)],a(c2,ri(5,27)))
        for i in range(3):
            X=x+u(1,7)
            Y=y+u(-6,1)
            poly([(X,Y),(X-3,y+7),(X+3,y+7)],c1)
def bridge():
    # Dark drum wall, supported by ribs
    for z,c in [(-155,'091321'),(-75,'102231'),(-57,'061422'),(-53,'213747'),(-47,'122131'),(-16,'385262'),(-13,'0b1728')]:
        circle(CX,CY-z,504,c,504*SQ)
    for i in range(41):
        t=i*pi/40
        x,y=at(t,502)
        cap(x,y+95,11,13,85,'102131','081220','374a5a')
        cap(x,y+29,15,19,16,'172c3c','142433','536575')
    # Rear tiled ledge for the rail
    circle(CX,CY,504,'193040',504*SQ)
    ring(499,'486071',3)
    for i in range(52):
        t=tau*i/52
        arc(483,t+.002,t+tau/52-.002,pick(['1e3746','263e4a','2a424f','294556']),30)
        line([at(t,450),at(t,502)],'071725',1.3)
    ring(470,'091d2a',4)
def ogive(x,y,w,h,t,c):
    left=[(x-w,y),(x-w,y-h),(x-.86*w,y-h-.36*t),(x-.57*w,y-h-.67*t),(x,y-h-t)]
    right=[(2*x-px,py) for px,py in left[:4][::-1]]
    poly(left+right,c)
def fortress(x,y,w,c,up,lit):
    b=721
    rect(x-w,y+3,x+w,b,c)
    rect(x+w*.3,y+3,x+w,b,effect(c,.84))
    for k in range(5):
        t=k/4-.5
        xx=x+w*1.86*t
        rect(xx-.14*w,y-w*.13,xx+.14*w,y+w*.25,c)
        stroke(xx-.14*w,y-.13*w,xx+.14*w,y-.13*w,mix(c,'706ba9',.36))
    rect(x-w*1.07,y+w*.19,x+w*1.07,y+w*.35,effect(c,.93))
    for k in range(11):
        xx=x+u(-.96,.96)*w
        stroke(xx,y+w*.28,xx+u(-4,4),y+u(35,140),a('070820',ri(3,32)),u(1,7))
    if up:
        tapered(x,y,w*1.05,w*.06,w*1.62,c)
        stroke(x,y-w*1.5,x,y-w*2.24,c,1.8)
        poly([(x-.05*w,y-2.22*w),(x+.9*w,y-2.05*w),(x,y-1.96*w)],c)
    for j in range(-2,3):
        if R.random()<.79:
            yy=y+.97*w-u(0,.13)*w
            xx=x+j*.35*w
            ogive(xx,yy,w*.08,.29*w,.13*w,effect(c,.72))
            if R.random()<lit:
                ogive(xx,yy-.03*w,w*.053,.24*w,.09*w,'ffa456')
                soft(xx,yy-.11*w,w*.44,'f9973f',64)
def viaduct(x,y,w,h,n,c):
    for i in range(n):
        xx=x+i*w
        poly([(xx-w*.51,y),(xx+w*.51,y),(xx+w*.51,721),(xx+w*.35,721),(xx+w*.35,y+h),(xx+.3*w,y+h*.63),(xx,y+h*.2),(xx-.3*w,y+h*.63),(xx-w*.35,y+h),(xx-w*.35,721),(xx-w*.51,721)],c)
        for j in [-2,-1,0,1,2]:
            X=xx+j*w*.19
            rect(X-w*.06,y-5,X+w*.06,y+5,c)
    stroke(x-w*.5,y+3,x+(n-.5)*w,y+3,effect(c,1.16),2)
def sky():
    for j in range(H):
        if j<130:c=mix('262e59','7889ba',j/130)
        elif j<310:c=mix('7889ba','3b5485',(j-130)/180)
        else:c=mix('3b5485','091524',(j-310)/270)
        rect(-D,j,1280+D,j+1,c)
    soft(600,107,230,'bcddfa',136,130)
    mountains(45,119,'343f68','c2f2ed',.1)
    for _ in range(32):soft(u(-240,1500),u(3,109),u(66,270),'848fbf',106,u(17,61))
    for _ in range(51):
        fortress(u(-240,1530),u(0,128),u(7,44),'2f3a62',pick([True,False]),.04)
    for _ in range(51):soft(u(-240,1500),u(28,141),u(92,296),'7389bf',113,u(27,67))
    for x,y,w,n in [(-93,78,28,5),(168,75,40,3),(378,28,49,5),(765,81,45,4),(1005,45,34,3),(1212,27,49,6),(1491,170,51,6)]:
        viaduct(x,y,w,w*1.14,n,'273156')
        fortress(x-w*.5,y-w*.7,w*.58,'273156',n%2,.15)
        fortress(x+(n-.5)*w,y-w*.8,w*.43,'273156',n%2,.12)
    for _ in range(61):soft(u(-240,1500),u(16,178),u(73,255),'707bae',ri(52,129),u(29,95))
    for x,y,w,n in [(-199,121,69,4),(-30,61,80,4),(205,122,79,2),(890,122,75,3),(1111,103,68,4),(1341,158,64,7)]:
        viaduct(x,y,w,w*.9,n,'151e3a')
        fortress(x-w*.5,y-w*.7,w*.46,'182443',n%2,.31)
        fortress(x+(n-.5)*w,y-w*.74,w*.41,'162440',False,.18)
    for _ in range(36):soft(u(-230,1560),u(50,246),u(90,280),'5c6494',ri(80,159),u(52,121))
    for _ in range(62):soft(u(-260,1530),u(170,399),u(78,390),'51709c',ri(35,78),u(19,61))
    for side in [-1,1]:
        x=640+side*847
        fortress(x,49,73,'111b38',1,.14)
        viaduct(x-121,216,115,98,4,'131f3c')
        x=640+side*607
        fortress(x,167,54,'16213a',0,.36)
        for j in range(6):
            x=640+side*u(570,920)
            y=u(292,505)
            w=u(42,137)
            p=[(x-w,y),(x-.75*w,y+u(-37,-18)),(x-.4*w,y-17),(x+.7*w,y-30),(x+1*w,y+15),(x+w*.6,760),(x-w*.84,760)]
            poly(p,'101d36')
            for i in range(14):
                X=x+u(-.87,.9)*w
                poly([(X,y),(X+u(7,13),y-16),(X+u(0,12),y+200),(X-3,y+36)],a('a7e7ec',ri(4,21)))
    for _ in range(26):soft(u(-230,1560),u(223,480),u(125,305),'495982',ri(50,115),u(23,78))
    # Blue fog in the chasm.
    state=R.getstate()
    for side in [-1,1]:
        for _ in range(117):
            x=CX+side*u(503,832)
            y=u(252,680)
            soft(x,y,u(55,172),'465480',ri(18,64),u(28,135))
        for k in range(5):
            x=CX+side*(516+k*83)
            y=u(313,422)
            fortress(x,y,ri(25,51),'111a31',k%2,.32)
    for side in [-1,1]:
        for _ in range(19):
            x=CX+side*u(503,832)
            y=u(362,680)
            soft(x,y,u(115,232),'344164',ri(31,89),u(45,165))
    R.setstate(state)
def block(x,y,b,h,col,z=1):
    s=1 if x<640 else -1
    c=5*s*z
    # chamfered face
    top=[(x-b-c,y-h-6*z),(x+b-c,y-h-6*z),(x+b,y-h),(x-b,y-h)]
    face=[(x-b,y-h),(x+b,y-h),(x+b,y-1),(x+b-2,y),(x-b+2,y),(x-b,y-2)]
    side=[(x-s*b-c,y-h-6*z),(x-s*b,y-h),(x-s*b,y-1),(x-s*b-c,y-5*z)]
    poly(side,effect(col,.55))
    poly(face,col)
    poly(top,mix(col,'8196d2',.47))
    stroke(x-b,y-h,x+b,y-h,mix(col,'8090c6',.85),1)
    stroke(x-s*b,y-h+2,x-s*b,y-2,effect(col,1.26),1.3)
    stroke(x-b,y,x+b,y,'111b2d',1.15)
    for i in range(5):
        X=x+u(-b+2,b-2)
        Y=y-u(.2,.85)*h
        poly([(X-2,Y+3),(X,Y-2),(X+4,Y-1),(X+2,Y)],a(pick(['070f20','828bb4']),ri(6,57)))
def battlement():
    for j in range(4):
        width=pi/42
        for i in range(43):
            t=-pi-((j%2)-1)*width*.5+i*width
            if t>0 or (j==3 and i%2==0):continue
            t1,t2=t-width*.49,t+width*.49
            r=490
            h=17+j*17
            m=at(t1,r,h)
            n=at(t2,r,h)
            c=pick(['37374b','323348','36384d','323047','3d4155'])
            poly([at(t1,r+31,h),at(t2,r+31,h),n,m],mix(c,'8398d2',.42))
            poly([at(t1,r+31,h),m,at(t1,r,h-17),at(t1,r+31,h-17)],effect(c,.73))
            poly([at(t2,r+31,h),n,at(t2,r,h-17),at(t2,r+31,h-17)],effect(c,.68))
            face=[m,n,at(t2,r,h-16),at(t1,r,h-16)]
            poly(face,c)
            line(face+[m],a('101425',163),1.1)
            if j==3 or j==2 and (i%2==0):
                line([m,n],mix(c,'b7c8fa',.6),1.25)
                line([at(t1,r+31,h),at(t2,r+31,h)],'6576a8',1.4)
                line([at(t1,r+31,h),m],a('171e39',137),1.3)
            for _ in range(7):
                x,y=at(u(t1,t2),r,h-u(1,15))
                poly([(x-2,y),(x+1,y-3),(x+3,y),(x-1,y+3)],a(pick(['091429','8779a2']),ri(15,36)))
def pennant(x,y,w,h):
    pole='362938'
    rect(x-w*.6,y-3,x+w*.6,y+1,pole)
    stroke(x-w*.6,y-2,x+w*.6,y-2,'94674a',1)
    for side in [-1,1]:
        circle(x+side*w*.64,y-1,2.4,'aa7548')
    poly([(x-w*.5,y),(x+w*.5,y),(x+w*.5,y+h*.8),(x+w*.35,y+h*.72),(x,y+h),(x-w*.5,y+h*.8)],'6d303e')
    for j in range(9):
        off=x+u(-.48,.47)*w
        poly([(off-2,y),(off+2,y),(off+u(-3,3),y+h*.81)],a('321626',ri(19,109)))
    for side in [-1,1]:
        stroke(x+side*w*.42,y,x+side*w*.42,y+h*.76,'9d4e4e',1)
    yy=y+h*.41
    c='d1a363'
    stroke(x,y+h*.1,x,y+h*.71,c,w*.048)
    poly([(x,y+h*.58),(x+w*.095,y+h*.52),(x,y+h*.71),(x-w*.095,y+h*.52)],c)
    line([(x+w*.2*cos(t*.21),yy+w*.2*sin(t*.21)) for t in range(4,26)],c,w*.045)
    stroke(x+w*.14,yy+w*.14,x+w*.22,yy-w*.15,c,w*.035)
    poly([(x-w*.08,yy-h*.21),(x,yy-h*.34),(x+w*.08,yy-h*.21)],c)
def portal(x,y,w):
    s=w/52
    col='35354a'
    for side in [-1,1]:
        X=x+side*(w+13*s)
        for i in range(5):
            block(X,y-17*s*i,15*s,17*s,effect(col,u(.91,1.18)),s)
        block(X,y,19*s,14*s,col,s)
        block(X,y-66*s,20*s,9*s,col,s)
    yy=y-82*s
    for i in range(13):
        t=pi+i*pi/13
        n=t+pi/13-.01
        r=w+29*s
        if i==6:r+=5*s
        def P(t,r,z=0):return x+r*cos(t),yy+r*sin(t)+z
        q=[P(t,w),P(t,r),P(n,r),P(n,w)]
        poly([q[0],q[3],P(n,w,8*s),P(t,w,8*s)],'16192b')
        poly(q,effect(col,u(.9,1.23)))
        line(q+[q[0]],'1c1e34',1)
        line([q[1],q[2]],'6576ad',2.7*s)
        line([q[0],q[3]],'55567b',1.5*s)
    pennant(x,y-153*s,47*s,127*s)
def ivy(x,y,w,h,col):
    for j in range(10):
        sx=x+u(-w,w)
        n=ri(3,13)
        for i in range(n):
            sy=y+h*i/13+u(-2,2)
            sx+=u(-4,4)
            r=u(3,8)
            dx=pick([-1,1])*r
            poly([(sx,sy),(sx+dx,sy+1),(sx+dx*.88,sy+r*1.25),(sx+dx*.16,sy+r*.55)],effect(col,u(.57,1.36)))
            stroke(sx,sy,sx+dx*.87,sy+1,mix(col,'827d68',.46),.85)
def lantern(x,y,s):
    shadow='131c2f'
    def C(off,b,t,h,col,shade,hi):
        cap(x,y-off*s,b*s,t*s,h*s,col,shade,hi)
    circle(x,y,30*s,a('050d19',148),8*s)
    block(x,y,17*s,17*s,'443d43',s)
    block(x,y-17*s,17*s,16*s,'5a4644',s)
    block(x,y-33*s,19*s,6*s,'685347',s)
    soft(x,y-51*s,112*s,'ff7616',105,83*s)
    C(39,13,12,4,'241f2b','101220','f7b251')
    C(43,10,10,22,'ffc345','e4791f','f98a21')
    C(45,7,7,18,'fff5b9','ffc95a','ffcd4f')
    for dx in [-11,-6,10]:
        stroke(x+s*dx,y-43*s,x+s*dx,y-66*s,'211928',2.4*s)
    stroke(x-12*s,y-49*s,x+12*s,y-49*s,'3e2525',1.7*s)
    stroke(x-12*s,y-60*s,x+12*s,y-60*s,'3e2525',1.7*s)
    C(65,14,14,4,'492927','1c1926','c6773a')
    C(69,14,4,8,'392d30','1c1d29','d78940')
    circle(x,y-80*s,2.8*s,'37323a',4*s)
    stroke(x,y-82*s,x,y-85*s,'b7884d',1.8*s)
    light(x,y-54*s,1.65*s)
    soft(x,y-52*s,20*s,'fffcd1',61,17*s)
    soft(x,y-1*s,58*s,'ee9832',69,11*s)
    # The lit glass has a hot, narrow core and darker corner seams.
    def lp(dx,dy):return x+dx*s,y+dy*s
    for h in [-62,-47]:
        stroke(*lp(-10,h),*lp(9,h),'63301c',1.45*s)
    stroke(*lp(-6,-65),*lp(-6,-43),'482424',1.6*s)
    stroke(*lp(10,-65),*lp(10,-43),'381e20',2.1*s)
    stroke(*lp(-10,-65),*lp(-10,-43),'562a1a',1.68*s)
    poly([lp(-4,-48),lp(-4,-58),lp(0,-61),lp(2,-58),lp(6,-59),lp(8,-48)],'ffec8f')
    poly([lp(-3,-48),lp(0,-55),lp(2,-53),lp(4,-59),lp(7,-48)],'fffee4')
    stroke(*lp(-8,-65),*lp(9,-65),'522521',2.7*s)
    stroke(*lp(-12,-42),*lp(10,-42),'49221b',2.5*s)
    stroke(*lp(-14,-68),*lp(9,-68),'3b1c22',2.7*s)
    stroke(*lp(-15,-40),*lp(13,-40),'ffc258',1.3*s)
    stroke(*lp(-11,-36),*lp(16,-36),'ffac4d',1.4*s)
    stroke(*lp(-16,-17),*lp(16,-17),'452627',1.5*s)
    stroke(*lp(-16,-33),*lp(-16,-2),'78412f',1.3*s)
    stroke(*lp(-17,-1),*lp(16,-1),'4c3032',1.6*s)
    poly([lp(-12,-60),lp(-4,-66),lp(4,-61),lp(13,-58),lp(9,-51),lp(0,-49)],a('ffcd35',51))
    soft(x+2*s,y-55*s,20*s,'fffed8',50,16*s)
    soft(x+2*s,y-55*s,11*s,'fffcea',90,10*s)
    for _ in range(13):
        X=x+u(-35,35)*s
        Y=y-u(25,77)*s
        circle(X,Y,u(.4,1.1),a('ffe97c',ri(40,195)))
def slab(ri0,ro,t,T,base):
    c=effect(base,u(.888,1.116))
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
    line(ps+[ps[0]],a('071421',118),.76)
    for side in range(len(ps)):
        x,y=ps[side]
        xx,yy=ps[(side+1)%len(ps)]
        angle=atan2(yy-y,xx-x)
        amt=-cos(angle+.4)*u(.09,.45)
        stroke(x,y+.77,xx,yy+.77,a('c3deff' if amt>0 else '0d1925',abs(amt)*199),u(.46,1.33))
    if R.random()<.38 and ro-ri0>20:
        e=pick([t,T])
        s=1 if e==t else -1
        r=u(ri0+.23*(ro-ri0),ro-.23*(ro-ri0))
        pts=[at(e+f*s*.1*(T-t),r+u(-3,3)) for f in range(ri(2,6))]
        line(pts,a('071526',113),.79)
        line([(X,Y+1) for X,Y in pts],a('7ba1b1',70),.6)
    for j in range(ri(23,42)):
        theta=u(t,T)
        r=u(ri0+1,ro-1)
        x,y=at(theta,r)
        z=u(.6,6)
        poly([(x-z,y),(x-z*.36,y+z*.26),(x+z,y-z*.25),(x+z*.2,y-z*.62)],a(pick(['0a1424','98b4d3']),ri(3,16)))
def ground():
    circle(CX,CY,469,'152337',469*SQ)
    rows=[(6,43,6),(44,87,9),(88,142,13),(143,185,18),(186,211,23),(212,262,23),(263,311,28),(312,365,32),(366,393,39),(394,439,39),(440,467,44)]
    for row,(r,R0,count) in enumerate(rows):
        az=u(-.18,.18)
        gap=tau/count
        for i in range(count):
            t=az+gap*i
            c='343f53' if row in [4,8,10] else '283747'
            if row==10:c='404660'
            slab(r,R0,t,t+gap-1.2/R0,c)
    for r in [43,87,142,185,211,262,311,365,393,439,467]:
        ring(r,a('111e2b',122),1.65)
        ring(r+1.65,a('b2cbde',59),.79)
    # Continuous engraved metal rim.
    for r,c,w in [(448,'13202e',2.1),(448,'a68758',1.1),(460,'1f1d28',3),(460,'c09e60',1.1),(454,'b29359',.77)]:
        ring(r,a(c,154),w)
    for i in range(44):
        t=tau*i/44+.03
        def L(ps,c,w=1):
            line([at(t+q*.00194,r) for q,r in ps],c,w)
        L([(-8,454),(0,447),(8,454),(0,460),(-8,454)],'212333',3)
        L([(-8,454),(0,447),(8,454),(0,460),(-8,454)],'aa8657',1.2)
        L([(0,452),(0,456)],'c89f58',2)
    # The subtle nine-spoked crest.
    for r in [46,52,119,123,189,207]:
        ring(r,a('ac986e',87),1.3 if r%2 else .78)
    for i in range(9):
        t=-pi/2+tau*i/9
        def L(ps,c,w=1):
            pts=[]
            for adv,off in ps:
                pts.append((CX+adv*cos(t)-off*sin(t),CY+SQ*(adv*sin(t)+off*cos(t))))
            line(pts,c,w)
        L([(21,-4),(42,-9),(55,-4),(105,0),(55,4),(42,9),(21,4)],a('ae996a',86),1.55)
        L([(50,0),(87,0)],a('ae996a',77),2.8)
        L([(107,-7),(122,0),(107,7)],a('ae996a',89),2.2)
        L([(141,-14),(116,0),(141,14)],a('ae996a',58),2.2)
    ring(23,a('ae996a',74),3.55)
    for i in range(1300):
        x,y=at(u(0,tau),u(2,465))
        x2=x+u(1,4)
        y2=y+u(-1.6,1.6)
        stroke(x,y,x2,y2,a(pick(['c2e4ee','0a1c2a']),ri(6,30)),.58)
def weather(im):
    out=np.array(im.resize((W,H),Image.Resampling.LANCZOS),dtype=np.float32)
    y,x=np.mgrid[0:H,-D:1280+D].astype(np.float32)
    area=np.sqrt((x-CX)**2+((y-CY)/SQ)**2)
    floor=np.clip((468-area)*.4,0,1)
    for X,Y,sz in lamps:
        floor[(np.abs(x-X)<21*sz) & (y>Y-84*sz) & (y<Y)] = 0
    # Surface with wet patches and irregular, almost horizontal tiny reflected sky glints.
    def haze(sz,ys):return noise(sz,ys)-.5
    q0=haze(17,13)
    q1=haze(58,67)
    q2=haze(137,159)
    detail=haze(500,401)
    scratch=haze(873,710)
    reflections=haze(37,93)*.62+haze(126,382)*.21+haze(460,557)*.22+detail*.17+scratch*.13
    wet=q0*.64+q1*.52+q2*.18+detail*.15+scratch*.08+reflections*.36
    wet_mask=np.clip((wet+.043)*10,0,1)
    # Pitted surface diffuse light and depth falloff.
    brightness=1+.15*q0+.11*q1+.09*q2+.082*scratch+.069*detail
    brightness*=np.clip(1.13-(y-270)*.0005,.79,1.14)
    out*=(1+(brightness-1)*floor)[:,:,None]
    skyshape=np.clip((.72+haze(22,4)*.7+q0*.36+reflections*.63),.0,1.2)
    cool=(.06+wet_mask*.24)*skyshape*(.87+reflections*.77)*floor
    out+=cool[:,:,None]*np.array([42,83,114],dtype=np.float32)
    # Silvery puddle lips and granular highlights.
    lip=np.clip((wet_mask-np.roll(wet_mask,-1,axis=0))-.25,0,1)
    spec=np.clip((reflections+.2*q2-.277)*3.3,0,1)*wet_mask
    out+=((lip*.43+spec*.57)*floor*skyshape)[:,:,None]*np.array([63,110,145],dtype=np.float32)
    # warm caustics, each originating directly beneath a lantern
    for X,Y,sz in lamps:
        off=y-Y
        dist=(x-X)*.97
        if X<CX-409:dist-=off*.16
        if X>CX+409:dist+=off*.16
        if Y>CY+170:
            off=-off
        broad=np.exp(-(dist/56)**2-(off/83)**2)
        out+=broad[:,:,None]*np.array([17,5,-3],dtype=np.float32)*sz
        thickness=17+np.clip(off,0,190)*.073
        xvar=dist+reflections*37+q2*8
        refl=np.exp(-(xvar/thickness)**2)*np.exp(-((off-37)/104)**2)*np.clip((off+15)/38,0,1)
        broken=np.clip(.18+wet*.43+reflections*2.23+haze(440,615)*.38,0,1)
        power=((.17+broken*1.83)*refl+np.clip(reflections-.26,0,1)*broad*1.03)*sz*floor
        out+=power[:,:,None]*np.array([173,79,17],dtype=np.float32)
        out+=np.clip((power-1),0,1)[:,:,None]*np.array([54,42,20],dtype=np.float32)
    # Fine grain and edge falloff.
    dark=np.clip(1.04-(np.abs(x-CX)/791)**3*.23-((y-245)/490)**2*.28,.42,1)
    dark*=1-np.clip((area-470)*.001,0,.2)
    # Keep glass bright against the vignette.
    for X,Y,sz in lamps:
        center=((x-X)/(20*sz))**2+((y-Y+54*sz)/(22*sz))**2
        luminous=np.exp(-center)
        dark+=(1.-dark)*luminous
    out*=dark[:,:,None]
    out+=(rng.normal(0,.93,(H,W))+q1*1.3)[:,:,None]
    return Image.fromarray(np.clip(out,0,255).astype(np.uint8))
def render():
    im=canvas('#0d2031')
    activate(im)
    sky()
    bridge()
    battlement()
    ground()
    portal(329,151,.89*52)
    portal(1011,165,51)
    for x,y,w,h in [(286,31,19,57),(379,50,11,32),(1047,14,21,31),(1077,42,20,51),(219,163,17,36),(797,27,23,38),(146,271,31,51),(1140,268,22,34)]:
        ivy(x,y,w,h,'32424b')
    for side in [-1,1]:
        for i in range(94):
            t=-pi/2+side*u(.08,pi/2+.33)
            x,y=at(t,u(472,486))
            c=pick(['2e3b43','4a5045','555143','323e52'])
            for j in range(7):
                dx=u(-9,10)
                dy=u(2,11)
                poly([(x-1.7,y),(x+dx,y-dy),(x+1.7,y+.2)],effect(c,u(.76,1.18)))
    global lamps
    lamps=[]
    for j in [204,245,286,334]:
        x,y=at(j*pi/180,480)
        lamps.append((x,y,1 if j%180 else 1.16))
    for j in [12,168]:
        x,y=at(j*pi/180,489)
        lamps.append((x,y,1.13))
    for x,y,s in lamps:
        lantern(x,y,s)
    for side in [-1,1]:
        for j in range(13):
            t=pi/2-side*(.7+j*.076)
            x,y=at(t,519)
            ivy(x,y,23,65,'243c3d')
        for j in range(17):
            t=pi/2-side*(.07+j*.08)
            x,y=at(t,523)
            block(x,y+56,20,28,'262939',1.27)
            block(x,y+28,20,24,'2b3243',1.3)
            if j%2: block(x,y+4,20,22,'35384e',1.4)
    for side in [-1,1]:
        for j in range(45):
            t=pi/2-side*u(.05,1.46)
            x,y=at(t,u(473,503))
            for i in range(5):
                dx,dy=u(-8,9),u(-11,1)
                poly([(x-2,y),(x+dx,y+dy),(x+1,y+.2)],pick(['333c4f','303d45','465047','272c3c']))
        for j in range(8):
            t=pi/2-side*u(.07,1.41)
            x,y=at(t,538)
            ivy(x,y,20,58,'202e3b')
        t=pi/2-side*.63
        x,y=at(t,550)
        block(x,y+19,21,23,'53556b',1.5)
        lantern(x,y-4,1.12)
        lamps.append((x,y-4,1.06))
    # Edge scatter, kept out of the central fighting area.
    for _ in range(70):
        t=u(0,tau)
        x,y=at(t,u(443,478))
        length=u(1.9,4)
        col=pick(['aaa15e','966534','9b814e','68503e','82915d'])
        line([(x-length,y+.7),(x,y),(x+length*.76,y-.2)],a('031522',126),2.6)
        poly([(x-length,y),(x+length*.7,y-1),(x,y-2.1)],col)
        line([(x,y-.7),(x+length*.7,y-1)],mix(col,'f7db8c',.48),.62)
    out=weather(im)
    out.save(HERE/'courtyard.webp',lossless=True,method=5)
    (HERE/'courtyard.webp').replace(TARGET)
if __name__=='__main__':render()
