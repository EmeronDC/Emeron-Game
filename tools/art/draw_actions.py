"""Draws the hunter's attacks, guard and roll, and the arrow. Uses the tools in draw_art.py:

    python3 tools/art/draw_actions.py              # everything
    python3 tools/art/draw_actions.py sword_heavy  # only this one

Each sheet has 16 rows, one for each direction, starting to the right and going clockwise.
The columns are the moments of the action, in order. Their number for each part of an attack
(prepare, strike, recover) is written in the matching file in resources/drawings/.
The _e.png picture holds what shines by itself: the trail of the blade and the glints.
"""
import sys, math, numpy as np
from scipy import ndimage as nd
from draw_art import S, hx, L_F, L_S, BAY, flip, noise
from looks import EIRAN
DIRS=16
LOOK=[EIRAN]   # who is drawn now
def col(c,body=True,arm=False):
    v=LOOK[0]["arm"].get(c) if arm else None
    v=v or LOOK[0]["pal"][c]; return hx(v if isinstance(v,str) else v[body])[0]
def rows(text): return text.split("\n")
WIDE_FRONT=rows("""..kllLkkkkLllk..
..ktTtk..ktTtk..
.ktTtk....ktTtk.
.koOok....koOok.
.kkkkk....kkkkk.""")
WIDE_SIDE=rows("""...kklLLLLlkk...
..ktTTkkkTTtk...
..ktTk...kTTtk..
.koOk....koOOk..
.kkkk....kkkkk..""")
WALK=dict(down=((0,0),(1,1),(0,0),(2,1)),side=((0,0),(1,1),(2,0),(1,1))); WALK["up"]=WALK["down"]
STEEL=hx("3b4058 6d7690 a9b2c2 dfe6ee ffffff"); GOLD=hx("7a4a2c c99a4a ffe08a")
GREENS=[(18,92,58),(38,170,96),(110,235,140),(205,255,215)]   # the light of the crystal
SHINE=(255,244,214); AMBER=(255,214,120); EMBER=(255,186,128)

def view_of(a):
    x,y=math.cos(a),math.sin(a)
    if abs(x)>.1 and abs(x)>=abs(y)*.6: return "side"
    return "down" if y>0 else "up"
class Pose:
    """One picture. Every part is drawn on its own layer with its own outline and then joined."""
    def __init__(p,size,a,walk=None,bob=0,lean=0,bare=False):
        p.size=size; p.a=a; p.view=view_of(a); p.f=S(size,size); p.glow=np.zeros((size,size,4),np.uint8)
        p.ox,p.oy=size/2,size/2+3                     # where attacks start: the middle of the chest
        p.parts=[]; p.far=[]; p.x0,p.y0=size//2-8,size//2-12
        legs=(WIDE_SIDE if p.view=="side" else WIDE_FRONT)
        if walk is not None:
            i,b=WALK[p.view][walk]; bob+=b; legs=rows((L_S if p.view=="side" else L_F)[i])
        p.lean=lean if p.view=="side" else 0
        p.bob=max(0,bob+(round(lean*.5) if p.view=="down" else 0))
        body=S(size,size)
        for y,l in enumerate(legs): p.row(body,l,19+y,0)
        for y,l in enumerate(LOOK[0][p.view][bare]):
            y-=LOOK[0]["top"]; p.row(body,l,y+p.bob,p.lean if y<11 else round(p.lean/2))
        body.bulge(4,.9); p.body=body
    def row(p,s,l,y,dx):
        if y>23: return
        for x,c in enumerate(l[:16]):
            if c!=".": s.c[p.y0+y,p.x0+x+dx]=col(c,y>10); s.a[p.y0+y,p.x0+x+dx]=True
    def shoulder(p,side):
        """side is -1 for the one on the left of the picture, 1 for the right, 0 in the side view."""
        return p.ox+(side*4.5 if p.view!="side" else -.5+p.lean/2), p.oy-2.5+p.bob
    def arm(p,side,hx_,hy_):
        x,y=p.shoulder(side); s=S(p.size,p.size); ex,ey=(x+hx_)/2,(y+hy_)/2+1
        for q in((x,y,ex,ey),(ex,ey,hx_,hy_)):
            m=s.line(*q,2.6); s.c[m]=col("L",arm=True); s.a|=m
        s.c[s.a&(s.y<(y+hy_)/2-.5)]=col("m",arm=True); s.c[s.line(x,y,x,y,3.4)]=col("H",arm=True); s.a|=s.line(x,y,x,y,3.4)
        hand=s.line(hx_,hy_,hx_,hy_,2.6); s.c[hand]=col("f",arm=True); s.a|=hand
        s.outline(); s.bulge(2,.7); p.parts.append(s)
    def sword(p,hx_,hy_,a,tip,shine=None):
        """tip is the distance from the hand to the point of the blade."""
        s=S(p.size,p.size); ux,uy=math.cos(a),math.sin(a); X,Y=s.x-hx_,s.y-hy_
        u=X*ux+Y*uy; v=-X*uy+Y*ux; lit=-1 if ux>=0 else 1   # the edge that looks up is the bright one
        w=np.where(u>tip-4,1.25*(tip-u)/4+.35,1.25); blade=(u>2.5)&(u<=tip)&(np.abs(v)<=w)
        s.ramp(blade,STEEL,.62+.3*(v*lit>.1)-.12*(u<6),0,(np.stack([-uy*np.sign(v),ux*np.sign(v),.9*np.ones_like(u)],2)))
        s.ramp((u>=-2.5)&(u<=2)&(np.abs(v)<.9),hx("23172a 6a3b2c"),.8,0)
        s.ramp((np.abs(u-2)<=.8)&(np.abs(v)<=3.2),GOLD,.5+.2*(v*lit>0),0); s.ramp(np.hypot(u+3,v)<=1.1,GOLD,.5,0)
        if shine: p.glow[blade]=(*shine,255)
        s.outline(); p.parts.append(s)
    def sweep(p,a0,a1,reach,strength=1.0,warm=False,thick=.5):
        """The trail of the blade: thin and broken where the swing began, wide and bright at the blade."""
        if strength<=0: return
        f=p.f; X,Y=f.x-p.ox+.5,f.y-p.oy+.5; r=np.hypot(X,Y); sg=1 if a1>a0 else -1
        d=((np.arctan2(Y,X)-a0)*sg+math.pi*.5)%(2*math.pi)-math.pi*.5; t=d/abs(a1-a0)
        inner=reach*(.96-thick*np.clip(t,0,1)**1.3); m=(t>=0)&(t<=1)&(r<=reach)&(r>=inner)
        edge=np.clip((r-inner)/np.maximum(reach-inner,1),0,1); v=(t*.75+edge*.45)*strength
        b=np.tile(BAY,(f.h//4+1,f.w//4+1))[:f.h,:f.w]; k=np.clip((v+b*.28)*4,0,3.99).astype(int)
        alpha=np.array([0,70,150,235])[k]; tint=np.array([EMBER if warm else (168,190,226)]*2+[(255,216,160) if warm else (222,232,240),SHINE])[k]
        m&=(alpha>0)&~p.body.a; p.glow[m]=np.dstack([tint,alpha]).astype(np.uint8)[m]
    def star(p,x,y,n,c=SHINE):
        x,y=int(round(x)),int(round(y))
        for i in range(-n,n+1):
            for q in((y,x+i),(y+i,x)):
                if 0<=q[0]<p.size and 0<=q[1]<p.size: p.glow[q]=(*c,255 if abs(i)<n else 150)
        for i in(-1,1):
            for j in(-1,1): p.glow[y+i,x+j]=(*c,150 if n>2 else 0)
    def done(p):
        # Facing away, the weapon is on the far side of the body.
        for s in(p.parts+[p.body] if p.view=="up" else p.far+[p.body]+p.parts):
            p.f.c[s.a]=s.c[s.a]; p.f.n[s.a]=s.n[s.a]; p.f.a|=s.a
        if p.view=="up": p.glow[p.body.a]=0
        p.f.e=p.glow; return p.f
def sheet(name,size,draw,columns):
    """Left is drawn as the mirror image of right, like the walking pictures."""
    out=S(size*columns,size*DIRS)
    for d in range(DIRS):
        a=d*2*math.pi/DIRS; mirror=view_of(a)=="side" and math.cos(a)<0
        for c in range(columns):
            f=draw(math.pi-a if mirror else a,c)
            if mirror: f=flip(f)
            q=(slice(d*size,(d+1)*size),slice(c*size,(c+1)*size))
            for k in("c","a","n","e"): getattr(out,k)[q]=getattr(f,k)
    out.save(name,"characters")

def swing(name,reach,arc,moments,two_hands,warm):
    """moments: how far the swing is (0 start, 1 end, outside that in degrees), lean, bob, trail, glint."""
    half=math.radians(arc)/2
    def draw(a,c):
        where,extra,lean,bob,trail,glint=moments[c]; p=Pose(84,a,bob=bob,lean=lean)
        turn=1 if p.view=="side" else -1             # from above in the side view, else from his right
        start=a-half*turn; now=start+(2*half*where+math.radians(extra))*turn
        r=6.5 if two_hands else 7.5; x=p.ox+math.cos(now)*r+p.lean/2; y=p.oy+math.sin(now)*r*.85+p.bob*.5-.5
        main=-1 if p.view=="down" else 1; length=reach-r-1.5
        other=(x-math.cos(now)*2.5,y-math.sin(now)*2.5) if two_hands else (p.ox-main*6.5,p.oy+3+p.bob)
        if p.view!="side": p.arm(-main,*other)
        elif two_hands: p.arm(0,*other)
        p.sword(x,y,now,length)
        p.arm(main,x,y)
        if trail: p.sweep(start,now if where<1 else start+2*half*turn,reach,trail,warm,.5 if trail==1 else .3)
        if glint: p.star(x+math.cos(now)*(length-2),y+math.sin(now)*(length-2),glint)
        return p.done()
    sheet(name,84,draw,len(moments))
def sword_light():
    swing("hunter_sword_light",30,110,[(0,-15,-1,0,0,0),(0,-42,-1,1,0,0),
        (.35,0,1,0,1,0),(.75,0,2,1,1,0),(1,0,2,1,1,0),
        (1,10,2,1,.62,0),(1,14,1,1,.4,0),(1,26,0,0,0,0)],False,False)
def sword_heavy():
    swing("hunter_sword_heavy",36,150,[(0,20,0,0,0,0),(0,-20,-1,1,0,0),(0,-48,-2,1,0,0),(0,-56,-2,2,0,2),(0,-56,-2,2,0,3),
        (.25,0,1,0,1,0),(.55,0,2,1,1,0),(.85,0,3,2,1,0),(1,0,3,2,1,0),
        (1,6,3,2,.66,0),(1,8,3,2,.42,0),(1,8,2,2,0,0),(1,20,0,1,0,0)],True,True)

def sword_spin(name="hunter_sword_spin",light=GREENS,dress=None,finish=Pose.done):
    """The power of the sword: two full turns. He turns with the blade, and green light makes it longer.
    King Malgrave has the same one in another light. dress adds his cloak and his crown.
    Only four rows, for the direction in which he begins. Three moments to prepare, sixteen turning, four to end."""
    size,reach=144,66; rows_=4; spin=16; total=3+spin+4; out=S(size*total,size*rows_)
    def draw(a,c,sg):
        # sg: which way round he turns in this picture. The left side is a mirror image.
        turning=3<=c<3+spin; p=Pose(size,a,bob=(1 if turning else [1,2,2][c] if c<3 else [2,2,1,0][c-3-spin]),lean=2 if turning else 0)
        if dress: dress(p)
        r=7.; x=p.ox+math.cos(a)*r+p.lean/2; y=p.oy+math.sin(a)*r*.85+p.bob*.5-.5; main=-1 if p.view=="down" else 1
        grip=(x-math.cos(a)*2.5,y-math.sin(a)*2.5)
        p.arm(-main if p.view!="side" else 0,*grip); p.sword(x,y,a,28); p.arm(main,x,y)
        f=p.f; X,Y=f.x-p.ox+.5,f.y-p.oy+.5; rr=np.hypot(X,Y); b=np.tile(BAY,(size//4,size//4)); g=noise(size,size,5,c)
        grow=[.3,.6,.9][c] if c<3 else 1. if turning else [.75,.5,.25,0][c-3-spin]
        behind=((a-np.arctan2(Y,X))*sg)%(2*math.pi)            # how long ago the blade passed here
        if turning or c<3+spin+3:
            length=min((c-2)*math.pi/4,1.5*math.pi) if turning else 1.5*math.pi; fade=1. if turning else [.7,.45,.22][c-3-spin] if c>=3 else 0.
            t=1-behind/length; inner=reach*(.95-.62*np.clip(t,0,1)**1.2); m=(t>0)&(rr<=reach)&(rr>=inner)
            edge=np.clip((rr-inner)/np.maximum(reach-inner,1),0,1); v=(t*.62+edge*.42+(g-.5)*.5)*fade
            k=np.clip((v+b*.26)*4,0,3.99).astype(int); al=np.array([0,95,165,235])[k]; m&=(al>0)&~p.body.a
            p.glow[m]=np.dstack([np.array(light)[k],al]).astype(np.uint8)[m]
        # the long blade of light around the steel one
        ux,uy=math.cos(a),math.sin(a); u=(f.x-x)*ux+(f.y-y)*uy; v=np.abs(-(f.x-x)*uy+(f.y-y)*ux); tip=26+(reach-r-27)*grow
        if grow>0:
            w=np.where(u>tip-9,3.4*(tip-u)/9,3.4)
            for lim,q,al in((1.,1,200),(.62,2,235),(.3,3,255)):
                m=(u>3)&(u<=tip)&(v<=w*lim)&~p.body.a&~((v<1.3)&(u<28)); p.glow[m]=(*light[q],al)
        return finish(p)
    for row in range(rows_):
        for c in range(total):
            turn=(c-3)*math.pi/4 if 3<=c<3+spin else -math.radians([20,45,60][c]) if c<3 else spin*math.pi/4-math.pi/4+math.radians([14,20,22,22][c-3-spin])
            a=row*math.pi/2+turn; a=(a+math.pi)%(2*math.pi)-math.pi; mirror=view_of(a)=="side" and math.cos(a)<0
            f=draw(math.pi-a if mirror else a,c,-1 if mirror else 1)
            if mirror: f=flip(f)
            q=(slice(row*size,(row+1)*size),slice(c*size,(c+1)*size))
            for k in("c","a","n","e"): getattr(out,k)[q]=getattr(f,k)
    out.save(name,"characters")

def draw_arrow(s,x,y,a,length=14):
    ux,uy=math.cos(a),math.sin(a); u=(s.x-x)*ux+(s.y-y)*uy; v=-(s.x-x)*uy+(s.y-y)*ux
    s.ramp((u>=0)&(u<=length)&(np.abs(v)<=.6),hx("80503a c79a5b"),.8,0)
    s.ramp((u>=-1)&(u<3.5)&(np.abs(v)<=1.5),hx("8e2f38 eef0ee"),.2+.6*(v<0),0)
    s.ramp((u>length-3)&(u<=length+1)&(np.abs(v)<=(length+1-u)*.45+.3),STEEL,.75,0)
def shoot(name,moments,high=False,wood_ramp="6e4430 b97d42 d9a35e",light=GREENS[3]):
    """moments: how far the string is pulled, arrow on the string, bow lowered, bob, glint.
    high: he aims into the air, and the arrow is made of green light."""
    def draw(a,c):
        pull,arrow,low,bob,glint=moments[c//4]; p=Pose(48,a,walk=c%4,bob=bob,bare=True); s=S(48,48)
        aim=max(a,min(a+.6,1.0)) if low and p.view=="side" else a
        if high and p.view=="side": aim=-.75+a*.25
        ux,uy=math.cos(aim),math.sin(aim); reach=dict(side=10.5,down=7,up=9)[p.view]; gx,gy=p.ox+ux*reach,p.oy+uy*reach-.5+low*2
        bend=3+3.5*pull; half=9.5-1.2*pull; pts=[]
        for i in range(21):
            t=i/10-1; b=-bend*t*t; pts.append((gx-uy*t*half+ux*b,gy+ux*t*half+uy*b))
        back=5+pull*(6.5 if p.view=="side" else 4.5); nx,ny=gx-ux*back,gy-uy*back
        mid=(nx,ny) if pull>0 or arrow else ((pts[0][0]+pts[-1][0])/2,(pts[0][1]+pts[-1][1])/2)
        wood=S(48,48)
        for q,r in zip(pts,pts[1:]):
            m=wood.line(*q,*r,2); wood.ramp(m,hx(wood_ramp),.55+.3*(wood.y<(q[1]+gy)/2),0)
        grip=wood.line(gx,gy,gx,gy,2.6); wood.ramp(grip,hx("4b2b2e"),.5,0); wood.outline()
        for q in(pts[0],pts[-1]): s.ramp(s.line(*q,*mid,1.15),hx("e8dcc0"),.5,0)
        main=-1 if p.view=="down" else 1; free=(nx,ny) if arrow or pull else (p.ox-ux*3-main*(0 if p.view=="side" else 5),p.oy+2)
        p.arm(-main,gx,gy); p.parts+=[s,wood]
        if arrow: q=S(48,48); draw_arrow(q,nx,ny,aim); m=q.a.copy(); q.outline(); p.parts.append(q)
        if arrow and high: p.glow[m]=(*light,255)
        fist=S(48,48); fist.c[grip]=col("f"); fist.a|=grip; p.parts.append(fist); p.arm(main,*free)
        if p.view=="side" and math.sin(aim)<-.3: p.far=p.parts[:-1]; p.parts=p.parts[-1:]   # keeps the face free
        if glint: p.star(nx+ux*14,ny+uy*14,glint,light if high else SHINE)
        return p.done()
    sheet(name,48,draw,len(moments)*4)
def bow_light():
    shoot("hunter_bow_light",[(0,1,1,0,0),(.35,1,0,0,0),(.75,1,0,0,0),(1,1,0,0,0),(0,0,0,0,0),(0,0,0,0,0),(0,0,1,0,0)])
def bow_heavy():
    shoot("hunter_bow_heavy",[(0,1,1,0,0),(.3,1,0,1,0),(.6,1,0,1,0),(.85,1,0,1,0),(1,1,0,1,1),(1,1,0,1,3),(0,0,0,0,0),(0,0,0,1,0),(0,0,1,0,0)])
def bow_volley():
    """The power of the bow: one arrow after the other into the air."""
    shoot("hunter_bow_volley",[(0,1,0,0,0),(.5,1,0,1,0),(1,1,0,1,2),(0,0,0,0,0),(1,1,0,1,1),(0,0,0,0,0),(1,1,0,1,1),(0,0,0,0,0),(1,1,0,1,1),(0,0,0,0,0),(0,0,1,0,0)],high=True)

def guard():
    """Four steps with the moment that parries, then four steps of plain blocking."""
    def draw(a,c):
        parry=c<4; p=Pose(48,a,walk=c%4,bob=0); ux,uy=math.cos(a),math.sin(a)
        cx,cy=p.ox+ux*8,p.oy+uy*7+p.bob*.5-1
        side=1 if p.view=="side" else (-1 if p.view=="down" else 1)   # where the grip is
        gx,gy=(-uy*side,ux*side) if p.view!="up" else (-uy,ux)
        tilt=.25; across=math.atan2(-gy,-gx)+tilt*(1 if p.view=="side" else -1)*(1 if p.view!="up" else -1)
        x,y=cx+gx*7,cy+gy*7
        if p.view!="side": p.arm(1 if gx<0 else -1,cx-gx*4,cy-gy*4)
        p.sword(x,y,across,18,(255,236,150) if parry else None)
        p.arm(-1 if gx<0 else 1,x,y)
        if parry:
            X,Y=p.f.x-p.ox,p.f.y-p.oy; d=np.abs((np.arctan2(Y,X)-a+math.pi)%(2*math.pi)-math.pi); r=np.hypot(X,Y)
            m=(np.abs(r-16)<.7)&(d<1.1); p.glow[m]=(*AMBER,230); m=(np.abs(r-17.2)<.7)&(d<.6); p.glow[m]=(*SHINE,140)
        return p.done()
    sheet("hunter_guard",48,draw,8)
def roll():
    """A rolled up hunter as a bundle of balls: back, hood, knees and boots, turned in the direction of the dodge."""
    n=6; k=math.sqrt(.5); GREEN=hx("1b2b33 25443a 3f6e54 6c9c6c"); HAIR=hx("2e1c1c 573628 8a6040")
    # forward, up, sideways, size, colours
    balls=[(-.6,.4,0,5.2,GREEN),(2.4,2.9,0,4.3,HAIR),(3.0,-1.6,1.7,2.9,hx("2c1d2a 353046 534d66")),(3.0,-1.6,-1.7,2.9,hx("2c1d2a 353046 534d66")),
        (1.0,-4.4,1.7,2.2,hx("30202a 5e3e38 80503a")),(1.0,-4.4,-1.7,2.2,hx("30202a 5e3e38 80503a")),
        (1.6,-.2,4.2,2.1,hx("543230 80503a b37e4e")),(1.6,-.2,-4.2,2.1,hx("543230 80503a b37e4e")),(4.9,1.9,0,2.3,hx("b8765c e6ae7e"))]
    for i in range(5): balls.append((-5.0+abs(i-2)*.5,-2.6+i*1.5,-2+i,1.3,hx("6e4430 b97d42 d9a35e") if i<4 else hx("8e2f38 eef0ee")))
    def draw(a,c):
        s=S(32,32); turn=(c+.25)/n*2*math.pi; deep=np.full((32,32),-99.); hop=[0,1,2,2,1,0][c]
        for f,u,l,r,ramp in balls:
            f,u=f*math.cos(turn)+u*math.sin(turn),u*math.cos(turn)-f*math.sin(turn)
            x=f*math.cos(a)-l*math.sin(a); g=f*math.sin(a)+l*math.cos(a)
            cx,cy,cz=15.5+x,20.5-hop+(g-u)*k,(g+u)*k; dx,dy=(s.x-cx)/r,(s.y-cy)/r
            z=np.sqrt(np.clip(1-dx*dx-dy*dy,0,1)); m=(np.hypot(dx,dy)<=1)&(cz+z*r>deep); deep[m]=(cz+z*r)[m]
            s.ramp(m,ramp,.56-dy*.34-dx*.1,.2,np.dstack([dx,dy,z+.3]))
        s.outline(); return s
    sheet("hunter_roll",32,draw,n)
def arrow():
    """One row with 32 directions."""
    n,w=32,24; out=S(w*n,w)
    for d in range(n):
        a=d*2*math.pi/n; s=S(w,w); draw_arrow(s,w/2-.5-math.cos(a)*10,w/2-.5-math.sin(a)*10,a,13); s.outline()
        for k in("c","a","n"): getattr(out,k)[:,d*w:d*w+w]=getattr(s,k)
    out.save("arrow","effects")
PARTS=dict(sword_light=sword_light,sword_heavy=sword_heavy,bow_light=bow_light,bow_heavy=bow_heavy,sword_spin=sword_spin,bow_volley=bow_volley,guard=guard,roll=roll,arrow=arrow)
if __name__=="__main__":
    for name in (sys.argv[1:] or PARTS): PARTS[name]()
