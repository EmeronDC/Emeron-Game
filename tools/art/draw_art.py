"""Draws the game's pictures in code. Run from the project folder, with Pillow, numpy and scipy installed:

    python3 tools/art/draw_art.py            # everything
    python3 tools/art/draw_art.py wolf well  # only these

Each picture gets up to three files: name.png (colour), name_n.png (which way each pixel
faces, so that light falls on it as if it had volume) and name_e.png (the parts that glow).
The ground of the village is painted from village_ground.png, where one pixel is one tile:
green is grass, brown is road, grey is ash.
village_green.png is the same village before the attack, without the ash.
The ground of Greyford comes from greyford_ground.png in the same way. Blue is water, light grey is paving.
The hunter's attacks, guard and roll are in draw_actions.py.
"""
import numpy as np, math, os, sys
from PIL import Image
from scipy import ndimage as nd
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = ROOT + "/art/props"
def hx(s): return [tuple(int(c[i:i+2],16) for i in (0,2,4)) for c in s.split()]
GRASS=hx("1d3438 264a3c 356243 4c7c48 6f9a4e a0b85c")
DIRT =hx("3f2a35 5b3c3f 7a5348 99704f b88f5f d3b078")
STONE=hx("28283e 3e4059 5b5f78 7d8292 a5a7a8 cfcbb9")
WOOD =hx("23172a 3c2530 5c3835 80503e a8744c cf9f66")
ROOF =hx("2b1b33 4d2938 78393c a35542 c67d50 e3ab6a")
CHAR =hx("0e0b15 181320 261e2b 382c36 50404a")
PLAS =hx("54465a 7f6b70 a8917f ccb594 e8d7ae f6ebc8")
LEAF =hx("41203a 72293c a8403a d36a3a eb9a48 f8cc6a")
PINE =hx("0f202d 173339 234b40 366848 568a50 8bb060")
OUTL =(24,17,32)
def noise(h,w,s,seed,oct=3):
    r=np.random.RandomState(seed); o=np.zeros((h,w)); a=1;t=0
    for i in range(oct):
        g=r.rand(int(h/s)+3,int(w/s)+3); y,x=np.mgrid[0:h,0:w]/s
        o+=a*nd.map_coordinates(g,[y,x],order=1);t+=a;a*=.5;s=max(s/2,1)
    return o/t
BAY=np.array([[0,8,2,10],[12,4,14,6],[3,11,1,9],[15,7,13,5]])/16-.47
class S:
    def __init__(s,w,h):
        s.w,s.h=w,h; s.c=np.zeros((h,w,3)); s.a=np.zeros((h,w),bool)
        s.n=np.zeros((h,w,3)); s.n[...,2]=1; s.e=np.zeros((h,w,4),np.uint8)
        s.y,s.x=np.mgrid[0:h,0:w]
    def ramp(s,m,ramp,v,dither=.5,n=None):
        """Paint mask m with a colour ramp; v is brightness 0..1."""
        v=np.broadcast_to(v,(s.h,s.w)); b=np.tile(BAY,(s.h//4+1,s.w//4+1))[:s.h,:s.w]
        i=np.clip(v*len(ramp)+b*dither,0,len(ramp)-1).astype(int)
        s.c[m]=np.array(ramp)[i][m]; s.a|=m
        if n is not None: s.n[m]=(np.broadcast_to(n,(s.h,s.w,3)))[m]
    def rect(s,x,y,w,h): return (s.x>=x)&(s.x<x+w)&(s.y>=y)&(s.y<y+h)
    def line(s,x0,y0,x1,y1,t):
        dx,dy=x1-x0,y1-y0;L=dx*dx+dy*dy+1e-6
        k=np.clip(((s.x-x0)*dx+(s.y-y0)*dy)/L,0,1)
        return np.hypot(s.x-x0-k*dx,s.y-y0-k*dy)<=t/2
    def beam(s,x0,y0,x1,y1,t,ramp=WOOD,base=.5,seed=0):
        m=s.line(x0,y0,x1,y1,t); g=noise(s.h,s.w,5,seed)
        up=m&~np.roll(m,1,0)
        s.ramp(m,ramp,base+(g-.5)*.5,n=(0,.25,.97)); s.ramp(up,ramp,base+.25,0)
    def glow(s,m,col,al=255): s.e[m]=(*col,al)
    def outline(s,col=OUTL):
        o=nd.binary_dilation(s.a)&~s.a; s.c[o]=col; s.a|=o; s.n[o]=(0,0,1)
    def bump(s,k=1.0):
        """Adds small relief from brightness so bricks and planks catch light."""
        l=s.c.mean(2)/255; gx=np.gradient(l,axis=1);gy=np.gradient(l,axis=0)
        s.n[...,0]-=gx*k; s.n[...,1]-=gy*k
    def bulge(s,r=5,k=.9):
        d=np.minimum(nd.distance_transform_edt(np.pad(s.a,1))[1:-1,1:-1],r)/r
        d=nd.gaussian_filter(np.sin(d*math.pi/2),1.0)
        s.n[...,0]-=np.gradient(d,axis=1)*r*k; s.n[...,1]-=np.gradient(d,axis=0)*r*k
    def save(s,name,folder=None):
        OUT=f"{ROOT}/art/{folder or 'props'}"
        Image.fromarray(np.dstack([s.c.clip(0,255),s.a*255]).astype(np.uint8)).save(f"{OUT}/{name}.png")
        n=s.n/np.linalg.norm(s.n,axis=2,keepdims=True); n=n*[1,-1,1]  # picture y runs down, normal maps run up
        Image.fromarray(np.dstack([(n*.5+.5)*255,s.a*255]).astype(np.uint8)).save(f"{OUT}/{name}_n.png")
        if s.e[...,3].any(): Image.fromarray(s.e).save(f"{OUT}/{name}_e.png")
SOUTH=np.array([0,.8,.6]); SLOPE=np.array([0,.5,.86])

def stones(s,m,seed,cw=9,ch=6,base=.55,n=SOUTH,ramp=STONE):
    """Rows of uneven hewn stones."""
    r=np.random.RandomState(seed); y=0; v=np.zeros((s.h,s.w)); nn=np.broadcast_to(n,(s.h,s.w,3)).copy()
    while y<s.h:
        h=ch+r.randint(-1,2); x=-r.randint(0,cw)
        while x<s.w:
            w=cw+r.randint(-3,4); b=base+r.uniform(-.13,.13)
            q=s.rect(x,y,w,h); v[q]=b
            v[s.rect(x,y,w-1,1)]=b+.17; v[s.rect(x,y,1,h-1)]=b+.08
            v[s.rect(x,y+h-2,w-1,1)]=b-.1; v[s.rect(x,y+h-1,w,1)]=.14; v[s.rect(x+w-1,y,1,h)]=.14
            nn[s.rect(x,y,w-1,2)]+=[0,-.5,0]; nn[s.rect(x,y,2,h)]+=[-.45,0,0]; nn[s.rect(x+w-3,y,2,h)]+=[.45,0,0]
            x+=w
        y+=h
    v=v+(noise(s.h,s.w,3,seed+1)-.5)*.22
    s.ramp(m,ramp,v,.35,nn)
def shingles(s,m,seed,y0,y1,ramp=ROOF):
    r=np.random.RandomState(seed); v=np.zeros((s.h,s.w)); nn=np.broadcast_to(SLOPE,(s.h,s.w,3)).copy()
    for k,y in enumerate(range(y0,y1,5)):
        x=-(k%2)*4-r.randint(0,2)
        while x<s.w:
            w=r.choice([6,7,8]); d=r.randint(0,2); b=.62-.22*(y-y0)/(y1-y0)+r.uniform(-.12,.12)
            q=s.rect(x,y,w,5+d); v[q]=b; v[s.rect(x,y+3+d,w-1,1)]=b+.14
            v[s.rect(x,y+4+d,w,1)]=.1; v[s.rect(x+w-1,y,1,5)]=.16; v[s.rect(x,y,w,1)]=b-.16
            t=r.uniform(-.3,.3); nn[q]+=[t,r.uniform(-.1,.25),0]
            x+=w
    s.ramp(m,ramp,v+(noise(s.h,s.w,3,seed+5)-.5)*.16,.3,nn)
    moss=m&(noise(s.h,s.w,9,seed+9)>.66); s.ramp(moss,GRASS,v*.8,.4)
def window(s,x,y,w=11,h=13,lit=True,fire=hx("7a2030 c24a2a f08c35 ffd070")):
    s.ramp(s.rect(x-2,y-2,w+4,h+4),WOOD,.34,0); s.ramp(s.rect(x-2,y-2,w+4,1),WOOD,.75,0)
    g=s.rect(x,y,w,h)
    if lit:
        v=1-(np.hypot(s.x-x-w/2,(s.y-y-h*.8))/h)
        s.ramp(g,fire,v,.6); im=s.c.astype(np.uint8); s.e[g]=np.dstack([im,np.full((s.h,s.w),255,np.uint8)])[g]
    else: s.ramp(g,CHAR,.35-(s.y-y)/h*.3)
    bars=s.rect(x+w//2,y,1,h)|s.rect(x,y+h//2,w,1); s.ramp(bars,WOOD,.15,0); s.e[bars]=0
    s.ramp(s.rect(x-3,y+h+2,w+6,2),STONE,.75,0)
def timber_wall(s,x,y,w,h,seed,burn=.5):
    m=s.rect(x,y,w,h); v=.62+(noise(s.h,s.w,12,seed)-.5)*.5-np.clip((y+9-s.y)/12,0,.4)
    s.ramp(m,PLAS,v,.5,SOUTH)
    for t in noise_cracks(s,m,seed): s.ramp(t,STONE,.5,.3)
    def b(*q): s.beam(*q,base=.42,seed=seed); 
    for i in range(6):
        bx=x+2+round(i*(w-5)/5); b(bx,y,bx,y+h-4,4)
    b(x,y+2,x+w,y+2,4); b(x,y+h*.55,x+w,y+h*.55,3)
    b(x+4,y+h*.5,x+w/5,y+4,2); b(x+w-5,y+h*.5,x+w*.8,y+4,2)
    so=m&(noise(s.h,s.w,11,seed+3)+np.clip((y+h*.5-s.y)/h,-.5,.5)*.5>1.06-burn*.55)
    s.c[so]=s.c[so]*.38+np.array(CHAR[2])*.5
    stones(s,s.rect(x-1,y+h-9,w+2,9),seed+4,8,5,.5)
def noise_cracks(s,m,seed):
    yield m&(noise(s.h,s.w,6,seed+11)>.74)
def door(s,cx,yb,w=17,h=27,ajar=True):
    m=s.rect(cx-w//2-2,yb-h-2,w+4,h+2); s.ramp(m,STONE,.6,.4,SOUTH); s.ramp(s.rect(cx-w//2,yb-h,w,h),CHAR,.1,0)
    d=s.rect(cx-w//2,yb-h,w-(6 if ajar else 0),h); s.ramp(d,WOOD,.45+((s.x-cx)%4==0)*-.3+(noise(s.h,s.w,4,3)-.5)*.3,.3,SOUTH)
    for yy in (yb-h+5,yb-8): s.ramp(d&(s.y==yy),STONE,.45,0)
    s.ramp(s.rect(cx+1,yb-h//2,2,2),STONE,.9,0)
def house_burning():
    s=S(132,128); W=116;x=8; rt,rb=14,72; wt,wb=68,122
    timber_wall(s,x+5,wt,W-10,wb-wt,21,.75); door(s,66,wb); window(s,28,86); window(s,93,86)
    s.c[s.rect(x,wt,W,8)]*=.5
    roof=s.rect(x-3,rt,W+6,rb-rt); shingles(s,roof,5,rt,rb)
    d=np.minimum(np.hypot((s.x-86)/30,(s.y-36)/19),np.hypot((s.x-63)/15,(s.y-24)/11))+(noise(s.h,s.w,7,8)-.5)*.9
    hole=roof&(d<1); rim=roof&(d<1.35)&~hole
    s.c[rim]=s.c[rim]*.3+np.array(CHAR[2])*.6
    s.ramp(hole,CHAR,.25+(s.y-rt)/90.,.6,(0,0,1))
    gl=hole&(s.y>34+noise(s.h,s.w,5,6)*16); s.ramp(gl,hx("2a1018 5a1a20 a03322 e0702c"),(s.y-34)/26.,.8)
    em=np.zeros((s.h,s.w,4),np.uint8); em[gl]=[230,90,35,0]; em[...,3]=np.clip((s.y-34)*7,0,170)*gl; s.e[gl]=em[gl]
    for i in range(7):
        bx=58+i*9; m=s.line(bx,rt,bx+2,rb-4,2.6)&hole; s.ramp(m,CHAR,.55+.3*(~np.roll(m,1,1)),0,(0,.3,1)); s.e[m]=0
    for q in((54,30,112,40),(60,46,116,42)): m=s.line(*q,3)&(hole|rim); s.ramp(m,CHAR,.8,.5,(0,.3,1)); s.e[m]=0
    er=rim&nd.binary_dilation(hole)&(noise(s.h,s.w,3,4)>.45); s.glow(er,(255,130,50)); s.c[er]=(255,150,60)
    for sx in(x-3,x+W): s.ramp(s.rect(sx,rt,3,rb-rt+2),WOOD,.5-.0*s.y,.5,SLOPE)
    rid=s.rect(x-4,rt-3,W+8,4)&~((s.x>58)&(s.x<104)); s.ramp(rid,ROOF,.72-(s.y-rt+3)*.15+((s.x%9)==0)*-.5,0,(0,-.3,.9))
    s.a[(s.y<rt)&(s.x>60)&(s.x<102)]=False
    ch=s.rect(24,2,16,24); stones(s,ch,31,6,5,.55); s.ramp(s.rect(22,2,20,3),STONE,.85,.3); s.ramp(s.rect(26,2,12,1),CHAR,.1,0)
    s.outline(); s.bump(1.6); s.save("house_burning")
def house_broken():
    s=S(140,124); x,W=12,112; wt,wb=62,116
    back=s.rect(x+8,40,W-12,50)&(s.y>50+noise(1,s.w,8,2)[0]*34-12); stones(s,back,40,9,6,.3)   # wall at the back
    s.ramp(s.rect(x+8,74,W-12,20),CHAR,.3+(noise(s.h,s.w,5,3)-.5)*.5)
    f=S(s.w,s.h); timber_wall(f,x+3,wt,W-6,wb-wt,33,.8); door(f,54,wb,ajar=True); window(f,26,80,lit=False); window(f,80,84,lit=False)
    top=np.where(np.arange(s.w)<74,0,64+(np.arange(s.w)-74)*.55+(noise(1,s.w,5,5)[0]-.5)*22)
    keep=f.a&(f.y>top); edge=keep&~nd.binary_erosion(keep,iterations=2)&(f.x>72); f.c[edge&(f.y<108)]=np.array(CHAR[3])
    roof=f.rect(x-4,14,W,54); rag=70+(noise(s.h,1,6,8)[:,0]-.5)*26
    shingles(f,roof,15,14,68); r2=roof&(f.x<rag[:,None]); near=roof&(f.x<rag[:,None])&(f.x>rag[:,None]-7); f.c[near]=f.c[near]*.35+np.array(CHAR[1])*.5
    hl=r2&(np.hypot((f.x-36)/9,(f.y-42)/7)+(noise(s.h,s.w,5,12)-.5)*.8<1); f.ramp(hl,CHAR,.2)
    f.ramp(f.rect(x-5,11,60,4)&(f.x<rag[:,None]),ROOF,.7-((f.x%9)==0)*.5,0)
    f.ramp(f.rect(x-4,14,3,56),WOOD,.5,.5,SLOPE)
    use=(keep&~roof)|r2|(f.rect(0,8,70,8)&f.a)
    s.c[use]=f.c[use];s.n[use]=f.n[use];s.a|=use
    for q in((68,18,104,54,4),(66,32,98,74,3),(72,50,120,92,3),(104,54,112,100,4),(70,20,70,66,4)): s.beam(*q,ramp=CHAR,base=.7)
    ch=s.rect(106,20,18,92)&(s.y>24+noise(1,s.w,4,9)[0]*9); stones(s,ch,52,7,6,.56)
    r=np.random.RandomState(4)
    for i in range(46):
        cx,cy=r.normal(108,13),116-abs(r.normal(0,7)); rad=r.uniform(1.5,4.5); m=np.hypot(s.x-cx,(s.y-cy)*1.3)<rad
        s.ramp(m,STONE if r.rand()<.7 else ROOF,.55-((s.x-cx)+(s.y-cy)*1.5)/rad*.14,.3,(0,.4,.9))
    s.outline(); s.bump(1.6); s.save("house_broken")
def chapel():
    s=S(150,132); b=s.rect(6,10,138,118)
    prof=14+np.abs(np.arange(150)-75)*.62+(noise(1,150,9,3)[0]-.5)*34; prof[:26]=34+noise(1,150,5,4)[0][:26]*10; prof[124:]=58+noise(1,150,5,5)[0][124:]*14
    m=b&(s.y>prof); stones(s,m,71,12,8,.56)
    def arch(cx,yt,yb,r,g=0): return (np.abs(s.x-cx)<=r+g)&(s.y<=yb)&((s.y>=yt+r)|(np.hypot(s.x-cx,s.y-yt-r)<=r+g))
    for cx,yt,yb,r in((75,36,84,13),(37,58,88,6),(113,64,92,6)):
        ring=arch(cx,yt,yb,r,4)&m; s.ramp(ring,STONE,.8-.25*((np.floor(np.degrees(np.arctan2(s.y-yt-r,s.x-cx))/16)%2)==0),.3,SOUTH)
        h=arch(cx,yt,yb,r); s.a[h]=False; s.ramp(s.rect(cx-r-5,yb,2*r+11,4)&m,STONE,.9,.3)
        if r>8:
            tr=h&((s.x==cx)|(s.x==cx+1)|(np.abs(np.hypot(s.x-cx,s.y-yt-r)-7)<.9)); tr&=~((s.x>cx)&(s.y>62)); s.ramp(tr,STONE,.5,.3,SOUTH)
    dr=arch(75,97,128,11); s.ramp(arch(75,97,128,11,4)&m,STONE,.78,.5,SOUTH); s.ramp(dr,CHAR,.35-(s.y-97)/90.,.5)
    for bx in(20,124):  # buttresses
        q=s.rect(bx-6,66,14,62); stones(s,q,80+bx,8,7,.66); s.ramp(s.rect(bx-7,64,16,3),STONE,.92,.2,(0,-.3,.9))
    iv=m&(noise(s.h,s.w,13,77)+np.clip((s.y-80)/160,-.2,.25)>.70)&s.a&~arch(75,97,128,11,4); s.ramp(iv,GRASS,.45+(noise(s.h,s.w,2,7)-.5)*.7,.3)
    s.outline(); s.bump(1.6); s.save("chapel")
def sphere_cluster(s,pts,ramp,seed,leaf=2.2):
    """Leaves as overlapping balls, so a crown has real volume under the light."""
    nz=noise(s.h,s.w,leaf,seed,1)
    for cx,cy,r,b in pts:
        dx,dy=(s.x-cx)/r,(s.y-cy)/r; d=np.hypot(dx,dy)+(nz-.5)*.45; m=d<1
        z=np.sqrt(np.clip(1-d*d,0,1)); v=b+.34*(-dx*.55-dy*.8)+.2*z+(nz-.5)*.5-.12
        s.ramp(m,ramp,v,.35,np.dstack([dx,dy,z*.8+.25]))
def oak(name,ramp,seed):
    s=S(72,86); r=np.random.RandomState(seed)
    for q in((36,84,35,44,9),(36,62,22,42,5),(36,58,52,40,5)): s.beam(*q,base=.38,seed=seed)
    for dx in(-7,7,-3): s.beam(36,80,36+dx,85,4,base=.3)
    p=[(36+r.uniform(-20,20),32+r.uniform(-14,16),r.uniform(10,15)) for _ in range(15)]
    p.sort(key=lambda q:-q[1]); p=[(a,b,c,.46-(b-20)/95) for a,b,c in p]+[(28,20,12,.52),(42,17,11,.52)]
    sphere_cluster(s,p,ramp,seed); s.outline(); s.save(name)
def pine(name,seed,h=92):
    s=S(54,h+4); r=np.random.RandomState(seed); s.beam(27,h-14,27,h+1,6,base=.35)
    n=7; nz=noise(s.h,s.w,2.2,seed,1)
    for i in range(n-1,-1,-1):
        top=2+i*(h-22)/n; hh=(h-10)/n*1.9; w=7+i*2.9; t=(s.y-top)/hh
        wave=np.abs(((s.x-27)/4.2)%2-1)*.18
        m=(t>=0)&(t+wave<1.06)&(np.abs(s.x-27)<w*np.clip(t,0,1)**.8+nz*2)
        v=.62-t*.5-(s.x-27)/w*.16+(nz-.5)*.5+.1*(t<.2)
        s.ramp(m,PINE,v,.35,np.dstack([(s.x-27)/w,.25+.3*t,np.full_like(t,.7)]))
    s.outline((12,18,30)); s.save(name)
def dead_tree():
    s=S(64,84); r=np.random.RandomState(12)
    def br(x,y,a,l,t):
        x2,y2=x+math.cos(a)*l,y+math.sin(a)*l; s.beam(x,y,x2,y2,t,ramp=CHAR,base=.62)
        if t>1.4:
            for k in(-1,1): br(x2,y2,a+k*r.uniform(.3,.75),l*r.uniform(.6,.8),t*.62)
    br(32,82,-1.62,27,8); em=s.a&(noise(s.h,s.w,3,3)>.72)&(s.y>45); s.glow(em,(255,110,40)); s.c[em]=(240,110,50)
    s.outline(); s.bulge(3); s.save("dead_tree")
def small():
    s=S(44,42)  # well
    el=lambda cx,cy,a,b:((s.x-cx)/a)**2+((s.y-cy)/b)**2<1
    stones(s,el(22,31,15,8)|s.rect(7,22,30,9)|el(22,22,15,7),91,7,5,.55); s.n[s.a]+=np.dstack([(s.x-22)/15.,0*s.x,0*s.x])[s.a]
    s.ramp(el(22,22,15,7),STONE,.85,.4,(0,0,1)); s.ramp(el(22,22.5,11,4.5),CHAR,.2,0)
    for bx in(8,35): s.beam(bx,24,bx,6,3)
    s.ramp((s.y>2)&(s.y<11)&(np.abs(s.x-22)<12+(s.y-2)),ROOF,.75-(s.y-2)*.05-((s.x+s.y//3*3)%6==0)*.35-(s.y%3==0)*.15,.3,SLOPE)
    s.beam(22,11,22,20,1); s.outline(); s.bump(); s.save("well")
    s=S(16,20)  # barrel
    s.ramp((np.abs(s.x-7.5)<5+1.6*np.sin(np.clip((s.y-3)/14,0,1)*3.14))&(s.y>2)&(s.y<18),WOOD,.66-(s.x-4)*.045-((s.x%3)==0)*.16,.3,np.dstack([(s.x-7.5)/7,s.x*0+.5,s.x*0+.7]))
    s.ramp(s.a&((s.y==6)|(s.y==14)),STONE,.6-(s.x-4)*.04,0); s.ramp(((s.x-7.5)/5.2)**2+((s.y-3.5)/2)**2<1,WOOD,.72,.4,(0,-.2,1)); s.outline(); s.save("barrel")
    s=S(18,19); q=s.rect(2,2,14,15)  # crate
    s.ramp(q,WOOD,.5-((s.y%4)==0)*.2,.3,SOUTH); s.ramp(s.rect(2,2,14,5),WOOD,.78-((s.x%4)==0)*.2,.3,(0,-.1,1))
    s.beam(3,15,14,8,2,base=.6); [s.ramp(s.rect(a,7,2,10),WOOD,.66,0) for a in(2,14)]; s.outline(); s.save("crate")
    s=S(34,54)  # king's banner
    s.beam(8,52,8,3,2.4,base=.5); s.beam(5,7,28,7,2,base=.6)
    RED=hx("3a1026 64162c 961f30 c83a38 e8694a"); hem=44-np.abs(((s.x-18)%7)-3)*1.6-(noise(1,34,3,2)[0]*6)
    cl=(s.x>10)&(s.x<27)&(s.y>7)&(s.y<hem); w=np.sin(s.x*.8+s.y*.12); s.ramp(cl,RED,.55+w*.2-(s.y-8)/110,.5,np.dstack([w*.6,s.x*0+.4,s.x*0+.7]))
    tr=cl&((s.x<13)|(s.x>24)); s.ramp(tr,LEAF,.7+w*.12,.3)
    for row,t in enumerate(["#..#..#","#.###.#","#######",".#####.","#######"]):   # crown
        for i,c in enumerate(t):
            if c=="#": s.ramp(s.rect(15+i,18+row,1,1),LEAF,.93,0)
    s.ramp(s.rect(7,0,3,4),LEAF,.9,0); s.a[cl&(np.hypot(s.x-22,s.y-33)<2.6)]=False; s.outline(); s.save("banner")
    for name,br in(("fence",0),("fence_broken",1)):
        s=S(34,20)
        for bx in(4,16,28): s.beam(bx,18,bx+(br and bx==16)*3,4+(br and bx==28)*6,4,base=.55)
        s.beam(0,8,33 if not br else 17,8,2.4,base=.62); s.beam(0 if not br else 14,13 if not br else 17,33,13 if not br else 12,2.4,base=.55); s.outline(); s.bump(); s.save(name)
    s=S(20,24)  # grave
    s.ramp((s.x>4)&(s.x<15)&(s.y<21)&((s.y>8)|(np.hypot(s.x-9.5,s.y-8)<5.6)),STONE,.62-(s.x-5)*.02+(noise(24,20,4,2)-.5)*.3,.4,SOUTH)
    s.ramp(s.rect(9,7,2,8)|s.rect(7,9,6,2),STONE,.25,0); s.ramp(s.rect(3,19,14,3),GRASS,.5+(noise(24,20,2,1)-.5),.3); s.outline(); s.bulge(3); s.save("grave")
    for k,(w,h) in enumerate(((22,18),(34,26))):  # rocks
        s=S(w,h); m=np.hypot((s.x-w/2)/(w/2-2),(s.y-h*.58)/(h*.4))+(noise(h,w,5,k+5)-.5)*.35<1
        s.ramp(m,STONE,.62-(s.x-w/2)/w*.45-(s.y-h*.45)/h*.75+(noise(h,w,4,k)-.5)*.35,.4); s.bulge(7,1.1); s.ramp(m&(s.y<h*.4)&(noise(h,w,4,k+3)>.5),GRASS,.6,.5); s.outline(); s.save(f"rock{k+1}")
    s=S(58,40)  # broken cart
    def wheel(cx,cy,r):
        d=np.hypot(s.x-cx,s.y-cy); s.ramp(np.abs(d-r)<1.5,WOOD,.55-(s.y-cy)/r*.2,.3); s.ramp(d<2,WOOD,.8,0)
        for a in range(4): s.beam(cx-math.cos(a*.785)*r,cy-math.sin(a*.785)*r,cx+math.cos(a*.785)*r,cy+math.sin(a*.785)*r,1.2,base=.5)
    wheel(40,20,8); q=(s.y>12+(s.x*.16))&(s.y<25+s.x*.16)&(s.x>7)&(s.x<46); s.ramp(q,WOOD,.55-(((s.y-s.x*.16).astype(int)%5)==0)*.3+(noise(40,58,6,2)-.5)*.3,.3,SOUTH)
    s.ramp(q&(s.y<15+s.x*.16),WOOD,.8,.3); s.beam(44,28,57,36,2.5); wheel(15,28,9); s.outline(); s.bump(); s.save("cart")
    s=S(22,40)  # lantern post
    s.beam(6,38,6,5,3,base=.5); s.beam(5,7,16,7,2,base=.6); s.ramp(s.rect(12,10,8,10),STONE,.25,0); g=s.rect(13,12,6,7); s.ramp(g,hx("f0a040 ffd878 fff4c8"),1-np.hypot(s.x-15.5,s.y-15)/5,.3); s.glow(g,(255,205,110)); s.ramp(s.rect(13,9,6,1),STONE,.5,0); s.outline(); s.save("lantern")
    s=S(18,16)  # pumpkin
    for cx,b in((5,.55),(12,.45),(8.5,.66)): m=((s.x-cx)/4.2)**2+((s.y-9)/5)**2<1; s.ramp(m,LEAF,b-(s.y-9)*.05,.4,np.dstack([(s.x-8.5)/8,(s.y-9)/8,s.x*0+.7]))
    s.beam(9,4,10,1,2,ramp=GRASS,base=.6); s.outline((60,24,40)); s.save("pumpkin")
    for k in range(3):  # tall grass
        s=S(18,14); r=np.random.RandomState(k+4)
        for i in range(11): x=r.uniform(4,14); s.ramp(s.line(x,13,x+r.uniform(-4,4),r.uniform(2,8),1.3),GRASS,r.uniform(.3,.85)+(8-s.y)*.02,0,(0,.2,.9))
        if k==2:
            for i in range(4): s.ramp(s.rect(r.randint(3,14),r.randint(2,7),2,2),hx("e8d7ae fff4d8"),.8,0)
        s.save(f"tuft{k+1}")
def fire():
    n,w,h=12,24,34; F=hx("7a1c2c b83426 e8642a f89a38 ffcf62 fff3b8"); sh=Image.new("RGBA",(w*n,h)); r=np.random.RandomState(3)
    nz=np.zeros((48,24))   # noise that repeats, so the flame loops without a jump
    for c,a_ in((6,1),(12,.5)): g=np.pad(r.rand(c,5*c//6),((2,3),(2,3)),mode="wrap"); yy,xx=np.mgrid[0:48,0:24]; nz+=a_*nd.map_coordinates(g,[yy*c/48+2,xx*(5*c//6)/24*.9+2],order=1)
    nz/=1.5; y,x=np.mgrid[0:h,0:w]; u=(h-1-y)/(h-1.)
    for t in range(n):
        k=nz[(y+t*4)%48,x]; bend=np.sin(u*5-t/n*6.283)*2.2*u
        wide=7.5*np.clip(u*5+.55,0,1)*(1-u)**.75+.01; d=1-np.abs(x-11.5-bend)/wide
        v=np.clip(d*.75+.55-u*.75+(k-.5)*1.3*(.35+u),0,1)*(d>-.25); i=np.clip(v*6.6,0,5).astype(int)
        im=np.dstack([np.array(F)[i],(v>.2)*255]).astype(np.uint8); sh.paste(Image.fromarray(im),(t*w,0))
    sh.save(f"{ROOT}/art/atmosphere/fire.png")
    g=np.mgrid[0:256,0:256]/127.5-1; q=np.clip(1-np.hypot(*g),0,1); q=q*q*(3-2*q)
    Image.fromarray(np.dstack([np.full((256,256,3),255.),q*255]).astype(np.uint8)).save(f"{ROOT}/art/atmosphere/soft.png")
    nz=np.zeros((256,256)); r=np.random.RandomState(1)
    for c,a in((4,1),(8,.5),(16,.25),(32,.12)): gg=np.pad(r.rand(c,c),2,mode="wrap"); yy,xx=np.mgrid[0:256,0:256]*c/256.+2; nz+=a*nd.map_coordinates(gg,[yy,xx],order=3)
    nz=(nz-nz.min())/np.ptp(nz); Image.fromarray((nz*255).astype(np.uint8)).save(f"{ROOT}/art/atmosphere/noise.png")
PAL=dict(k="1a1422",h="234238",H="39664a",i="689653",f="e6ae7e",F="b8765c",e="1a1422",b="4b2b2e",l="543230",L="80503a",m="b37e4e",s="2c1d2a",g="a9b2c2",G="eef0ee",t="353046",T="534d66",o="30202a",O="5e3e38",y="b97d42",Y="6e4430",r="8e2f38")
FRONT="""................
.....kkkkkk.....
....kHHiiHHk....
...kHHiiiiHHk...
...khHHHHHHhk...
...khbbbbbbhk...
...khbffffbhk...
...khfeffefhk...
...khffffFFhk...
....kbbFFbbk....
...kkhbbbbhkk...
..kHHhhbbhhHHk..
.kLHiHhhhhHiHLk.
.kLmlHHhhHHlmLk.
.kLlkLsLLmLklLk.
.kLlkLLsLmLklLk.
.kffkLLmsLLkffk.
..kkkssGgssskk..
...klLLLLLLlk..."""
BACK="""................
.....kkkkkk.....
....kHHiiHHk....
...kHHiiiiHHk...
...kHHHiiHHHk...
...khHHHHHHhk...
...khHHHHHHhk.k.
...khhHHHHhhkkyk
...khhhHHhhhkyYk
....khhhhhhkyYk.
...kkkhhhhkgyYk.
..kHHHhhhkgGyYk.
.kLHiHHHkrGgykk.
.kLHHHHkrrgkyYk.
.kLhHHkYykHkyYk.
.kLhHkYykHHhkyk.
.kfhkYykHHHhkfk.
..kkhkkHHHHhkk..
...khhHHHHHhk..."""
SIDE="""................
.....kkkkkk.....
....kHiiHHHk....
...kHHiiiHHHk...
...kHHHHHHHbk...
...khHHHbbbbk...
...khHHbffffk...
...khHhbffefk...
.k.khhhbfffFFk..
kyk.khhbbbbbk...
kYykkhhhbbbk....
.kYkHHHhhhk.....
.kykHiHHLLLk....
.kykHHHLmmLk....
.kykhHHLlmLk....
.kYkhHHLlmLk....
.kYkhhHLlffk....
.kyykksssGsk....
.kkykhlLLLLk...."""
L_F=["""...kllLkkLllk...
...ktTtkktTtk...
...ktTtkktTtk...
...koOokkoOok...
...kkkkk.kkkkk..""","""...kllLkkLllk...
...ktTtkktTtk...
...ktTtkkoOok...
...koOok.kkkk...
...kkkkk........""","""...kllLkkLllk...
...ktTtkktTtk...
...koOokktTtk...
...kkkk.koOok...
........kkkkk..."""]
L_S=["""....kklLLLlk....
.....ktTTtk.....
.....ktTTtk.....
.....koOOOk.....
.....kkkkkk.....""","""....kklLLLlk....
....ktTtktTtk...
...ktTtk.ktTtk..
..koOok..koOOk..
..kkkk...kkkkk..""","""....kklLLLlk....
.....ktTtTk.....
....ktTkTtk.....
....kokkoOOk....
.....k..kkkk...."""]
def ruin(name,w,seed):
    """Only the stone shell is left. w is its width."""
    s=S(w,76); m=w//2; r=np.random.RandomState(seed)
    stones(s,s.rect(8,10,w-16,40)&(s.y>16+noise(1,w,9,seed)[0]*30-10),101+seed,10,6,.36); s.ramp(s.rect(10,44,w-20,26),CHAR,.45+(noise(76,w,5,seed+2)-.5)*.5)
    col=np.arange(w); low=34+np.clip(np.abs(col-w*.3)*.24,0,18)*(col<w*.75)+(noise(1,w,6,seed+6)[0]-.5)*14
    stones(s,s.rect(4,34,w-8,38)&(s.y>low),103+seed,10,7,.58); s.a[s.rect(m-8,52,17,24)]=False; s.ramp(s.rect(m-8,44,17,28),CHAR,.3)
    for i in range(w//28): x=r.randint(14,w-40); s.beam(x,r.randint(12,24),x+r.randint(14,28),r.randint(52,64),3+i%2,ramp=CHAR,base=.7)
    em=s.rect(12,46,w-24,20)&(noise(76,w,2.5,9+seed,1)>.84); s.glow(em,(255,120,45)); s.c[em]=(250,130,60); s.outline(); s.bump(1.5); s.save(name)
def mirror(name,new):
    for e in("","_n","_e"):
        f=f"{ROOT}/art/props/{name}{e}.png"
        if not os.path.exists(f): continue
        a=np.array(Image.open(f))[:,::-1].copy()
        if e=="_n": a[...,0]=255-a[...,0]
        Image.fromarray(a).save(f"{ROOT}/art/props/{new}{e}.png")
def cliff(): den(False)
def den(cave=True):
    """The rock wall with the wolf's cave, or only the rock."""
    s=S(160,78); pts=[]; r=np.random.RandomState(5)
    for i in range(34): pts.append((r.uniform(24,136),r.uniform(22,62),r.uniform(10,18)))
    pts.sort(key=lambda q:q[1]); nz=noise(78,160,3,4)
    for cx,cy,q in pts:
        dx,dy=(s.x-cx)/q,(s.y-cy)/(q*.85); d=np.maximum(np.abs(dx*.8+dy*.35),np.abs(dy*.9-dx*.3))+(nz-.5)*.3; m=(d<1)&(s.y<74)
        s.ramp(m,STONE,.56-dx*.1-dy*.26+(nz-.5)*.34+(d>.86)*-.28,.4,np.dstack([dx*.7,dy*.5+.45,s.x*0+.7]))
    s.ramp(s.rect(8,56,144,18),STONE,.4+(nz-.5)*.5-(s.y-56)*.008,.4,SOUTH)
    mo=s.a&(noise(78,160,12,9)+(30-s.y)/70.>.55); s.ramp(mo,GRASS,.5+(noise(78,160,2,7)-.5)*.6,.3)
    if cave:
        cv=(np.abs(s.x-80)<=13)&(s.y<74)&((s.y>52)|(np.hypot(s.x-80,(s.y-52)*.8)<13)); rim=nd.binary_dilation(cv,iterations=3)&s.a&~cv
        s.c[rim]*=.55; s.ramp(cv,CHAR,.22-(s.y-40)*.003,.4,(0,0,1))
    s.outline(); s.bump(1.4); s.save("den" if cave else "cliff")
FUR=hx("15151f 2a2a3a 424459 62667a 8c909c bdbcb8"); EYE=(255,196,70)
def wolf_frame(view,step,FUR=FUR):
    s=S(32,24); nz=noise(24,32,2,3,1); b=1 if step in(1,3) else 0
    def ball(cx,cy,rx,ry,v):
        dx,dy=(s.x-cx)/rx,(s.y-cy)/ry; d=np.hypot(dx,dy); m=d+(nz-.5)*.25<1; z=np.sqrt(np.clip(1-d*d,0,1))
        s.ramp(m,FUR,v-dy*.24-dx*.06+(nz-.5)*.3,.2,np.dstack([dx,dy,z+.3]))
    def leg(x,y,x2,v): s.ramp(s.line(x,y,x2,21.6,2.2),FUR,v,0,(0,.4,.9))
    w=[0,2,0,-2][step]
    if view=="side":
        s.ramp(s.line(6,10+b,2,13-b,3.4),FUR,.42,.3,(0,-.2,1)); s.ramp(s.line(2,13-b,1,16-b,2),FUR,.3,0)
        leg(9,15,8-w,.22); leg(20,15,21+w,.22)
        ball(12,12+b,8.5,4.6,.5); ball(19,11+b,5.6,5.6,.58); leg(11,15,11+w,.46); leg(22,15,23-w,.46)
        ball(23,8+b,4.4,4,.56); ball(27.4,9.6+b,3.3,1.9,.62)
        for ex in(21,24): s.ramp((np.abs(s.x-ex)<=(s.y-1-b)*.5)&(s.y>=1+b)&(s.y<6+b),FUR,.34+(ex==24)*.14,0,(0,-.3,1))
        s.ramp(s.rect(30,8+b,1,2),FUR,0,0); s.ramp(s.rect(26,11+b,4,1),FUR,.08,0); s.ramp(s.rect(27,11+b,1,1)|s.rect(29,11+b,1,1),FUR,.99,0); eyes=[(25,7+b)]
    elif view=="down":
        for x,o in((11,w),(20,-w)): s.ramp(s.rect(x-1,15,3,6+(o>0)),FUR,.44,0,(0,.4,.9))
        ball(15.5,13+b,6.6,6,.5); ball(15.5,14+b,4,4,.66); ball(15.5,8+b,5.6,4.8,.55)
        for ex in(11,20): s.ramp((np.abs(s.x-ex)<=(s.y-1-b)*.5)&(s.y>=1+b)&(s.y<6+b),FUR,.36,0,(0,-.3,1))
        ball(15.5,11.4+b,2.7,2.6,.74); s.ramp(s.rect(15,10+b,2,1),FUR,0,0); s.ramp(s.rect(14,13+b,4,1),FUR,.05,0); s.ramp(s.rect(14,13+b,1,1)|s.rect(17,13+b,1,1),FUR,.99,0); eyes=[(12,8+b),(13,8+b),(18,8+b),(19,8+b)]
    else:
        for x,o in((11,w),(20,-w)): s.ramp(s.rect(x-1,15,3,6+(o>0)),FUR,.36,0,(0,.4,.9))
        ball(15.5,7+b,5,4.4,.5)
        for ex in(11,20): s.ramp((np.abs(s.x-ex)<=(s.y-0-b)*.5)&(s.y>=0+b)&(s.y<5+b),FUR,.34,0,(0,-.3,1))
        ball(15.5,12+b,6.6,6.2,.48); s.ramp(s.line(15.5,11+b,15.5+w*.7,19,3.6),FUR,.64,.4,(0,.2,1)); eyes=[]
    s.outline((14,12,22))
    for x,y in eyes: s.c[y,x]=EYE; s.glow(s.rect(x,y,1,1),EYE)
    return s
def flip(f):
    for a in("c","a","n","e"): setattr(f,a,getattr(f,a)[:,::-1].copy())
    f.n[...,0]*=-1; return f
def sheet(name,rows,w,h):
    """Joins single pictures into one. Rows: facing down, up, right, left. Columns: stand, step, pass, step."""
    sh=S(w*len(rows[0]),h*len(rows))
    for r,row in enumerate(rows):
        for c,f in enumerate(row):
            q=(slice(r*h,r*h+h),slice(c*w,c*w+w))
            for a in("c","a","n","e"): getattr(sh,a)[q]=getattr(f,a)
    sh.save(name,"characters")
def wolf(name="wolf",fur=FUR):
    F=lambda v:[wolf_frame(v,i,fur) for i in range(4)]; sheet(name,[F("down"),F("up"),F("side"),[flip(f) for f in F("side")]],32,24)
def person(body,legs,bob,pal=PAL):
    f=S(16,24); rows=[(y+19,l,pal) for y,l in enumerate(legs.split("\n"))]+[(y+bob,l,pal) for y,l in enumerate(body.split("\n"))]
    for y,l,p in rows:
        for x,c in enumerate(l[:16]):
            if c!="." and y<24: f.c[y,x]=hx(p[c] if isinstance(p[c],str) else p[c][y>10])[0]; f.a[y,x]=True
    f.bulge(4,.9); return f
def hunter():
    from looks import EIRAN, EIRAN_FULL as E
    def row(body,legs,order): return [person(body,legs[i],b,EIRAN["pal"]) for i,b in order]
    walk=((0,0),(1,1),(0,0),(2,1)); side=((0,0),(1,1),(2,0),(1,1))
    sheet("hunter",[row(E["down"],L_F,walk),row(E["up"],L_F,walk),row(E["side"],L_S,side),[flip(f) for f in row(E["side"],L_S,side)]],16,24)
def survivor():
    p=dict(PAL,h=("7c7a86","3c2850"),H=("a9a7ad","5c3d74"),i=("d6d2cc","7d5796"),b=("a9a7ad","a9a7ad"),l="3a2a48",L="54406a",m="73598a",s="2a1d36",G="c79a52",g="c79a52")
    sk="""...kllLLLLllk...
..kllLLmLLLllk..
..kllLLmLLLllk..
..kllLmLLLLllk..
..kkkkkkkkkkkk.."""
    face="\n".join(l if i<7 else l.replace("b","f") for i,l in enumerate(FRONT.split("\n")))
    sheet("survivor",[[person(face,sk,0,p),person(face,sk,1,p)]],16,24)
def decals():
    """Small marks on the ground, one tile each: paw prints, bones, embers, dry grass."""
    s=S(64,16)
    for cx,cy in((4,12),(11,5)): s.ramp(s.rect(cx-1,cy,4,3)|s.rect(cx-2,cy-2,1,2)|s.rect(cx,cy-3,1,2)|s.rect(cx+2,cy-3,1,2)|s.rect(cx+4,cy-2,1,2),DIRT,0,0)
    s.ramp(s.line(18,11,26,9,1.6)|s.rect(17,10,2,3)|s.rect(26,8,2,3)|s.rect(25,3,4,3),PLAS,.9,0); s.ramp(s.rect(26,4,1,1)|s.rect(28,4,1,1),CHAR,.1,0)
    r=np.random.RandomState(3)
    for i in range(7): x,y=r.randint(33,46),r.randint(1,14); q=s.rect(x,y,1,1); s.ramp(q,LEAF,r.uniform(.5,.9),0); s.glow(q,(255,130,50))
    for i in range(6): x,y=r.randint(50,61),r.randint(8,15); s.ramp(s.line(x,y,x+r.randint(-2,3),y-r.randint(3,6),1),DIRT,r.uniform(.6,.95),0)
    s.save("decals","ground")
WATER=hx("12263a 1a3a52 24566c 3c7c88 74aca8 c4e0d4")
def ground(name="village",burnt_earth=True,plan="village_ground",pebbles=1.,more=1,sea=False):
    lay=np.array(Image.open(f"{ROOT}/tools/art/{plan}.png").convert("RGB")).astype(int); H,W=lay.shape[0]*16,lay.shape[1]*16; s=S(W,H)
    kind=np.argmin(np.stack([np.abs(lay-np.array(c)).sum(2) for c in((80,140,70),(160,115,75),(70,62,62),(60,110,160),(150,150,165))]),0)
    if not burnt_earth: kind[kind==2]=0
    def dist(m):   # distance to the edge of an area, below zero inside it, with an uneven rim
        m=np.kron(m,np.ones((16,16)))>0; d=nd.distance_transform_edt(~m)-nd.distance_transform_edt(m); d=nd.gaussian_filter(d,7)
        return d+(noise(H,W,14,2)-.5)*16+(noise(H,W,4,3)-.5)*6
    road,ash=dist(kind==1),dist(kind==2)
    g=noise(H,W,46,11); f=noise(H,W,3,12,1); b=np.tile(BAY,(H//4,W//4))
    s.ramp(s.rect(0,0,W,H),GRASS,.40+(g-.5)*.5+(f-.5)*.13,.28); r=np.random.RandomState(8)
    for i in range(13000*more):
        x,y=r.randint(2,W-3),r.randint(3,H-2)
        if road[y,x]<2: continue
        q=.45+(g[y,x]-.5)*.7+r.uniform(0,.2); c=GRASS[int(np.clip(q*6,1,5))]; dk=GRASS[max(0,int(q*6)-2)]
        s.c[y-1,x]=c; s.c[y-2,x+r.choice([-1,1])]=c; s.c[y-1,x+1]=c; s.c[y,x]=dk; s.c[y,x+1]=dk
    # Ash: patches of burnt earth with living grass between them, thicker towards the middle
    k=np.clip(-ash/70,-.3,.55)+(noise(H,W,26,31)-.5)*1.5+(noise(H,W,7,32)-.5)*.5; burnt=(k+b*.3>.26)&(ash<4)
    s.ramp(burnt,hx("211c2b 322b38 463b42 5c4c4b 75604f"),.42+(noise(H,W,16,33)-.5)*.5+(f-.5)*.25-np.clip(k-.3,0,.3)*.4,.35)
    near=(k+b*.3>.1)&(ash<8)&~burnt; s.c[near]=s.c[near]*.62+np.array((70,52,44))*.3
    p=road<0; s.ramp(p,DIRT,.52+(noise(H,W,20,5)-.5)*.35+(noise(H,W,2.5,6,1)-.5)*.16,.3)
    s.ramp((road>=0)&(road<1.6),GRASS,.16,0); s.ramp((road<0)&(road>-2),DIRT,.3,0); taken=np.zeros((H,W),bool)
    for i in range(26000*more):
        x,y=r.randint(8,W-9),r.randint(8,H-9); rr=r.uniform(2.2,4.6)
        if road[y,x]>-5 or taken[y-3:y+4,x-4:x+5].any() or r.rand()*np.clip((x-560)/260,.1,1)>.3 or (pebbles<1 and r.rand()>pebbles): continue
        taken[y-3:y+4,x-4:x+5]=True; yy,xx=np.mgrid[y-6:y+7,x-7:x+8]; q=np.hypot((xx-x)/1.25,yy-y)
        t=q<rr; s.c[yy[t],xx[t]]=DIRT[1]; t=q<rr-1; v=r.uniform(.5,.72); vv=np.clip((v-(xx-x)*.02-(yy-y)*.055)*6,0,5).astype(int); s.c[yy[t],xx[t]]=(np.array(STONE)*.72+np.array(DIRT)*.28)[vv[t]]
        s.n[yy[t],xx[t],0]+=(xx[t]-x)/rr*.5; s.n[yy[t],xx[t],1]+=(yy[t]-y)/rr*.5
    if (kind==4).any():   # a paved square
        sq=dist(kind==4)
        # Laid on a small picture first, because stone by stone on the whole map is slow.
        t=S(192,132); stones(t,t.rect(0,0,192,132),71,15,11,.5,(0,0,1.)); rep=lambda q:np.tile(q,(H//132+1,W//192+1,1))[:H,:W]
        s.c[sq<0]=rep(t.c)[sq<0]; s.n[sq<0]=rep(t.n)[sq<0]; s.c[(sq>=0)&(sq<1.6)]=np.array(DIRT[1])
        moss=(sq<0)&(noise(H,W,20,72)>.62)&(noise(H,W,2.5,73,1)>.5); s.ramp(moss,GRASS,.45,.4)
    if (kind==3).any():   # a river that flows down the picture
        wa=dist(kind==3); m=wa<0; bank=(wa>=0)&(wa<7); s.ramp(bank,DIRT,.28+wa*.05+(f-.5)*.3,.4); s.ramp((wa>=7)&(wa<8.5),GRASS,.12,0)
        st=nd.gaussian_filter(np.random.RandomState(74).rand(H,W),(1.6,9) if sea else (9,1.6),mode="wrap"); st=(st-st.min())/np.ptp(st)
        s.ramp(m,WATER,.40-np.clip(-wa/40,0,.22)+(st-.5)*.5,.35); s.ramp((wa<0)&(wa>-2.2),WATER,.72+(f-.5)*.5,.4); s.n[m]=(0,0,1)
        Image.fromarray(np.dstack([np.full((H,W,3),255),m*255]).astype(np.uint8)).save(f"{ROOT}/art/ground/{name}_water.png")
    for i in range(1500*more*more):
        x,y=int(r.uniform(2,W-3)),int(r.uniform(2,H-2)); 
        if noise_at(x,y)>.5 and kind[y//16,x//16]!=3: s.c[y,x]=LEAF[r.randint(2,6)]; s.c[y,x+1]=LEAF[r.randint(2,5)]
    s.bump(.7); s.save(name,"ground")
def noise_at(x,y): return .5+.5*math.sin(x*.021+1)*math.cos(y*.027)
# ---- The village before the attack
BLUE=hx("1d2238 2c3a58 42587c 5f7fa0 8aa8bb bccdcb"); STRAW=hx("3a2a30 6a4a38 96713f bf9650 dcbb6c f2dc9a")
def cottage(name,roof_ramp,seed,w=132,smoke=True):
    """A whole house. w is the picture's width."""
    s=S(w,128); x=8; W=w-16; m=w//2; rt,rb=14,72; wt,wb=68,122
    timber_wall(s,x+5,wt,W-10,wb-wt,seed,0); door(s,m,wb,ajar=False); window(s,m-38,86); window(s,m+27,86)
    if w>150: window(s,m-62,86); window(s,m+51,86)
    s.c[s.rect(x,wt,W,8)]*=.55
    shingles(s,s.rect(x-3,rt,W+6,rb-rt),seed,rt,rb,roof_ramp)
    for sx in(x-3,x+W): s.ramp(s.rect(sx,rt,3,rb-rt+2),WOOD,.5-.0*s.y,.5,SLOPE)
    s.ramp(s.rect(x-4,rt-3,W+8,4),roof_ramp,.75-(s.y-rt+3)*.15+((s.x%9)==0)*-.5,0,(0,-.3,.9))
    # A window in the roof
    dx=m+14; g=s.rect(dx-9,34,20,24); s.ramp(g,PLAS,.6,.4,SOUTH); window(s,dx-4,42,10,11)
    s.ramp((s.y>24)&(s.y<38)&(np.abs(s.x-dx-.5)<(s.y-22)*1.0),roof_ramp,.72-((s.x+s.y)%5==0)*.3-np.abs(s.x-dx)*.015,.3,SLOPE)
    ch=s.rect(24,2,16,24); stones(s,ch,31+seed,6,5,.55); s.ramp(s.rect(22,2,20,3),STONE,.85,.3); s.ramp(s.rect(26,2,12,1),CHAR,.1,0)
    for fx in(m-38,m+27):   # flower boxes
        s.ramp(s.rect(fx-2,101,15,4),WOOD,.5,.3); fl=s.rect(fx-2,97,15,5)&(noise(s.h,s.w,2,seed+fx,1)>.45); s.ramp(fl,GRASS,.6,.5)
        s.ramp(fl&(noise(s.h,s.w,1.5,seed+fx+1,1)>.6),LEAF if seed%2 else hx("8e4a86 d48ac0 f4d0e0"),.8,.5)
    s.outline(); s.bump(1.6); s.save(name)
def church():
    """The chapel whose ruin stands in the burned village."""
    s=S(150,168); roof=s.rect(4,52,142,46)
    stones(s,s.rect(10,92,130,72),71,12,8,.58); shingles(s,roof,23,52,98,BLUE)
    s.ramp(s.rect(3,49,144,4),BLUE,.85-((s.x%9)==0)*.5,0,(0,-.3,.9))
    tw=s.rect(54,40,42,124); stones(s,tw,75,11,8,.66); s.ramp(s.rect(52,90,46,3),STONE,.92,.2,(0,-.3,.9))
    sp=(s.y>=4)&(s.y<42)&(np.abs(s.x-75)<(s.y-3)*.62); shingles(s,sp,29,4,42,BLUE); s.ramp(s.rect(51,40,48,3),BLUE,.9,.2)
    s.ramp(s.rect(74,0,2,9)|s.rect(72,2,6,2),LEAF,.93,0)
    def arch(cx,yt,yb,r,g=0): return (np.abs(s.x-cx)<=r+g)&(s.y<=yb)&((s.y>=yt+r)|(np.hypot(s.x-cx,s.y-yt-r)<=r+g))
    for cx,yt,yb,r in((75,50,70,6),(31,106,134,7),(119,106,134,7)):
        s.ramp(arch(cx,yt,yb,r,3),STONE,.85,.3,SOUTH); g=arch(cx,yt,yb,r)
        s.ramp(g,hx("7a2030 c24a2a f08c35 ffd070") if r>6 else CHAR,1-(np.abs(s.x-cx)+np.abs(s.y-yb+8)*.6)/22,.6)
        if r>6: e=np.dstack([s.c.astype(np.uint8),np.full((s.h,s.w),230,np.uint8)]); s.e[g]=e[g]
        b=g&((s.x==cx)|(s.y%8==0)); s.ramp(b,STONE,.3,0); s.e[b]=0
    s.ramp(s.rect(73,58,5,7),LEAF,.8-(s.y-58)*.05,0)   # bell
    dr=arch(75,128,163,10); s.ramp(arch(75,128,163,10,4),STONE,.82,.5,SOUTH); s.ramp(dr,WOOD,.5-((s.x%4)==0)*.3,.3,SOUTH); s.ramp(dr&((s.y==140)|(s.y==155)),STONE,.5,0)
    for bx in(12,138): q=s.rect(bx-7,100,14,64); stones(s,q,80+bx,8,7,.68); s.ramp(s.rect(bx-8,98,16,3),STONE,.92,.2,(0,-.3,.9))
    iv=s.rect(10,92,130,72)&(noise(s.h,s.w,13,77)+np.clip((s.y-120)/160,-.2,.25)>.74)&~arch(75,128,163,10,4)&(s.e[...,3]==0); s.ramp(iv,GRASS,.5+(noise(s.h,s.w,2,7)-.5)*.7,.3)
    s.outline(); s.bump(1.6); s.save("church")
def home():
    """Inside Eiran's house, one picture of 480 x 270. The room is the part from 96,62 to 384,222."""
    s=S(480,270); s.ramp(s.rect(0,0,480,270),CHAR,.02,0)
    fl=s.rect(96,94,288,128); r=np.random.RandomState(9); v=np.zeros((270,480))
    for k,y in enumerate(range(94,222,9)):
        x=96-r.randint(0,40)
        while x<384:
            w=r.randint(40,74); b=.55+r.uniform(-.09,.09); v[s.rect(x,y,w,9)]=b; v[s.rect(x,y,w,1)]=b+.1; v[s.rect(x,y+8,w,1)]=.2; v[s.rect(x+w-1,y,1,9)]=.2; x+=w
    s.ramp(fl,WOOD,v+(noise(270,480,5,2)-.5)*.3,.3)
    wl=s.rect(96,48,288,46); s.ramp(wl,PLAS,.5+(noise(270,480,14,3)-.5)*.4-(s.y<54)*.25,.5,SOUTH); stones(s,s.rect(96,84,288,10),12,9,5,.45)
    for bx in range(98,384,47): s.beam(bx,48,bx,84,4,base=.42)
    s.beam(96,50,384,50,5,base=.45)
    for x in(88,384): s.ramp(s.rect(x,44,8,182),WOOD,.3-((s.y%23)==0)*.2,.3)
    s.ramp(s.rect(88,222,304,8)&~s.rect(226,222,28,8),WOOD,.3,.3); s.ramp(s.rect(226,222,28,9),STONE,.55-(s.y-222)*.03,.4)
    s.ramp(s.rect(88,40,304,5),WOOD,.55,.3)
    for wx in(160,300): window(s,wx,58,16,17,True,hx("8a9ab0 b8c8cc e8e0c0 fff4d0"))
    # Light from the windows on the floor
    for wx in(160,300):
        q=(np.abs(s.x-wx-16-(s.y-94)*.35)<11)&(s.y>100)&(s.y<140); s.c[q]=np.minimum(s.c[q]*1.3+np.array((26,16,4)),255)
    # Rug
    d=((s.x-240)/56)**2+((s.y-166)/24)**2; RUG=hx("3a1a30 6a2434 a03a3a cc7044 ecc078")
    s.ramp(d<1,RUG,.45+(np.floor(d*6)%2)*.25+(noise(270,480,2,8,1)-.5)*.2,.3)
    # Bed
    s.ramp(s.rect(102,86,38,62),WOOD,.5,.4,(0,.3,.9)); s.ramp(s.rect(102,82,38,6),WOOD,.8,.3); s.ramp(s.rect(105,92,32,50),PLAS,.55,.4,(0,.1,1))
    s.ramp(s.rect(109,94,24,11),PLAS,.7,.2,(0,-.3,1)); bl=s.rect(104,110,34,34); s.ramp(bl,GRASS,.52+np.sin(s.x*.5+s.y*.15)*.1-(s.y-110)*.004,.5); s.ramp(s.rect(104,110,34,4),GRASS,.85,.3); s.ramp(s.rect(102,143,38,7),WOOD,.6,.3,SOUTH)
    # Chest at the foot of the bed
    s.ramp(s.rect(106,158,30,20),STRAW,.36-((s.y%6)==0)*.2,.3,SOUTH); s.ramp(s.rect(106,158,30,8),STRAW,.62-((s.x%8)==0)*.15,.3,(0,-.2,1))
    for bx in(110,129): s.ramp(s.rect(bx,158,3,20),STONE,.6,.3)
    s.ramp(s.rect(119,165,4,5),LEAF,.9,0)
    # Weapon rack on the back wall
    bd=s.rect(212,54,64,29); s.ramp(bd,WOOD,.3-((s.y%7)==0)*.15,.3,SOUTH); o=bd&~s.rect(213,55,62,27); s.c[o]=OUTL
    def hung(m,ramp,v):   # a thing with a dark line around it
        o=m.copy()
        for dy,dx in((0,1),(1,0),(0,-1),(-1,0)): o|=np.roll(m,(dy,dx),(0,1))
        s.c[o]=OUTL; s.ramp(m,ramp,v,.1)
    hung(s.rect(220,57,3,16),STONE,.95); hung(s.rect(217,73,9,2),STRAW,.9); hung(s.rect(220,75,3,5),WOOD,.6)
    t=np.hypot((s.x-236)*1.5,s.y-68); hung((np.abs(t-11)<1.5)&(s.x>=237),STRAW,.9); s.ramp(s.rect(237,58,1,21),PLAS,.95,0)
    hung(s.rect(258,57,3,23),STRAW,.7); hung((s.x>260)&(s.x<269)&(np.abs(s.y-63)<(s.x-256)*.5),STONE,.9)
    # Hearth
    stones(s,s.rect(330,46,46,54),44,9,6,.55); s.ramp(s.rect(326,64,54,4),STONE,.9,.3); s.ramp(s.rect(340,74,26,26),CHAR,.1,.3)
    # Table with bread and a candle, and a stool
    s.ramp(s.rect(326,150,46,20),WOOD,.75-((s.y%6)==0)*.15,.3,(0,-.1,1)); s.ramp(s.rect(326,170,46,6),WOOD,.4,.3,SOUTH)
    for bx in(328,367): s.ramp(s.rect(bx,174,4,8),WOOD,.35,0)
    s.ramp(((s.x-340)/7)**2+((s.y-158)/4)**2<1,STRAW,.75-(s.y-158)*.06,.4); s.ramp(s.rect(357,151,3,8),PLAS,.9,0); q=s.rect(357,148,2,3); s.ramp(q,hx("ffcf62 fff3b8"),.8,0); s.glow(q,(255,215,120))
    s.ramp(((s.x-312)/8)**2+((s.y-168)/5)**2<1,WOOD,.72,.3)
    for sh in(s.rect(102,149,40,3),s.rect(104,178,34,3),s.rect(328,182,46,3),s.rect(304,173,17,3),s.rect(96,94,288,4)): s.c[sh&fl]*=.55
    for q in((101,81,40,70),(105,157,32,22),(325,149,48,28),(326,45,54,56)):   # dark lines around the furniture
        o=s.rect(*q)&~s.rect(q[0]+1,q[1]+1,q[2]-2,q[3]-2); s.c[o]=OUTL
    s.bump(1.2); s.save("home","ground")
DEER=hx("2a1a24 4d2f30 7d4d38 a8714a cf9c68 ecd0a0")
def deer_frame(view,step):
    s=S(32,32); nz=noise(32,32,2,3,1); b=1 if step in(1,3) else 0; w=[0,3,0,-3][step]
    def ball(cx,cy,rx,ry,v):
        dx,dy=(s.x-cx)/rx,(s.y-cy)/ry; d=np.hypot(dx,dy); z=np.sqrt(np.clip(1-d*d,0,1)); s.ramp(d+(nz-.5)*.12<1,DEER,v-dy*.24-dx*.05+(nz-.5)*.15,.2,np.dstack([dx,dy,z+.3]))
    def leg(x,y,x2,v): s.ramp(s.line(x,y,x2,29.5,1.8),DEER,v,0,(0,.4,.9)); s.ramp(s.rect(round(x2)-1,29,2,1),DEER,0,0)
    def horn(*q): s.ramp(s.line(*q,1.2),STRAW,.8,0)
    if view=="side":
        leg(8,20,7-w,.3); leg(19,20,20+w,.3); ball(13,17+b,8.5,4.6,.56); leg(9,20,9+w,.5); leg(20,20,21-w,.5)
        s.ramp(s.line(19,16+b,24,9+b,4.4),DEER,.58,.3,(.2,0,1)); ball(25.5,8+b,3.6,2.7,.62); ball(28.4,9+b,2.2,1.5,.72)
        s.ramp(s.line(23,6+b,20.5,5+b,1.6),DEER,.45,0); ball(5,15+b,1.8,2,.95); s.ramp(s.rect(10,20+b,8,1),DEER,.9,0)
        horn(24,6+b,22,1+b); horn(23,3.4+b,26,1+b); horn(22,1+b,19.5,1+b)
        s.ramp(s.rect(30,8+b,1,1),DEER,0,0); s.ramp(s.rect(26,7+b,1,1),DEER,0,0)
        for a,c in((10,15),(13,14),(16,16),(8,17)): s.ramp(s.rect(a,c+b,1,1),DEER,.95,0)
    else:
        back=view=="up"
        for x,o in((12,w),(19,-w)): s.ramp(s.rect(x,20,2,9+(o>0)),DEER,.42,0,(0,.4,.9)); s.ramp(s.rect(x,29,2,1),DEER,0,0)
        ball(15.5,18+b,5,5.6,.54)
        if back: ball(15.5,9+b,3,3.4,.5); ball(15.5,18+b,2,2.6,.96)
        else: ball(15.5,19+b,2.6,3.4,.85); s.ramp(s.line(15.5,15+b,15.5,10+b,4.4),DEER,.6,.3); ball(15.5,9+b,3.1,3.6,.62); ball(15.5,12+b,1.8,1.5,.78); s.ramp(s.rect(15,12+b,2,1),DEER,0,0); s.ramp(s.rect(13,8+b,1,1)|s.rect(18,8+b,1,1),DEER,0,0)
        for k in(-1,1):
            s.ramp(s.line(15.5+k*3,7+b,15.5+k*6,6+b,1.8),DEER,.5,0); horn(15.5+k*1.5,6+b,15.5+k*4,1+b); horn(15.5+k*3,3.4+b,15.5+k*6.5,2+b)
    s.outline((20,13,22)); return s
def deer():
    F=lambda v:[deer_frame(v,i) for i in range(4)]; sheet("deer",[F("down"),F("up"),F("side"),[flip(f) for f in F("side")]],32,32)
def villagers():
    """People made from the hunter's and the survivor's drawings in other colours."""
    face="\n".join(l if i<7 else l.replace("b","f") for i,l in enumerate(FRONT.split("\n")))
    sk="""...kllLLLLllk...
..kllLLmLLLllk..
..kllLLmLLLllk..
..kllLmLLLLllk..
..kkkkkkkkkkkk.."""
    beard="\n".join(l.replace("FF","ff").replace("b","B") if i in(9,10) else (l.replace("F","B").replace("f","B") if i==8 else l) for i,l in enumerate(face.split("\n")))
    def two(name,body,legs,p): sheet(name,[[person(body,legs,0,p),person(body,legs,1,p)]],16,24)
    white=dict(h=("8d8a93","23304c"),H=("bdbabd","33486c"),i=("e4e0dc","4c6a92"),B="dcd8d4",b="dcd8d4")
    two("chief",beard,sk,dict(PAL,**white,l="22304a",L="33486c",m="c79a52",s="1a2030",G="f2d078",g="c79a52"))
    two("smith",FRONT,L_F[0],dict(PAL,h=("3a2622","5a2c26"),H=("5b3a2c","7c3d30"),i=("7a5038","a05a40"),b="5b3a2c",l="2e2a34",L="4a4450",m="6a6470"))
    two("villager",face,sk,dict(PAL,h=("6b3a22","2c4c40"),H=("94552e","3c6c56"),i=("c07c40","5c9070"),b="94552e",l="6a5040",L="a08060",m="c8a880",s="3c2c2a",G="c79a52",g="c79a52"))
    two("farmer",FRONT,L_F[0],dict(PAL,h=("8a6a30","4a5a70"),H=("c09a48","64788e"),i=("e6c870","88a0b0"),b="a07840",l="4c3a2c",L="745840",m="94744e"))
def greyford():
    """What only the village at the river has: houses with slate roofs, the inn, the mill wheel, the bridge and the scaffold."""
    SLATE=hx("1e2030 343a50 505a70 6f7b8c 94a0a8 c0c8c4")
    cottage("house_slate",SLATE,52); cottage("inn",hx("2a1626 4a2034 742c3c 9c4444 c06a54 e0a070"),63,180)
    s=S(40,56)   # water wheel, seen from the side of the house
    d=np.hypot((s.x-19.5)/.62,s.y-28); s.ramp(np.abs(d-23)<2.4,WOOD,.55-(s.y-28)*.012,.3); s.ramp(np.abs(d-16)<1.2,WOOD,.45,.3)
    for a in range(10): s.beam(19.5,28,19.5+math.cos(a*.628)*26*.62,28+math.sin(a*.628)*26,1.8,base=.55); s.beam(19.5+math.cos(a*.628)*20*.62-3,28+math.sin(a*.628)*20,19.5+math.cos(a*.628)*26*.62+3,28+math.sin(a*.628)*26,3,base=.7)
    s.ramp(d<4,STONE,.6,.3); s.outline(); s.bump(); s.save("water_wheel")
    s=S(144,76)  # bridge, lying on the ground
    for k,x in enumerate(range(4,140,7)):
        v=.55+(noise(1,40,1,5,1)[0,k]-.5)*.3; m=s.rect(x,12,7,54); s.ramp(m,WOOD,v+(noise(76,144,6,k)-.5)*.25,.3); s.ramp(s.rect(x,12,1,54),WOOD,.12,0); s.ramp(s.rect(x+3,16,1,1)|s.rect(x+3,61,1,1),STONE,.7,0)
    for y in(8,64):
        s.beam(2,y,141,y,4,base=.68)
        for x in(6,38,70,102,136): s.beam(x,y+5,x,y-6,5,base=.55); s.ramp(s.rect(x-2,y-8,5,2),WOOD,.95,0)
    s.ramp(s.rect(4,13,136,3),CHAR,.35,0); s.outline(); s.bump(); s.save("bridge")
    s=S(112,62)  # scaffold: a wooden stage with a block
    s.ramp(s.rect(4,14,104,26),WOOD,.62-((s.y%6)==0)*.25+(noise(62,112,9,3)-.5)*.25,.3,(0,-.1,1)); s.ramp(s.rect(4,40,104,18),WOOD,.34-((s.x%9)==0)*.2+(noise(62,112,5,4)-.5)*.2,.3,SOUTH)
    s.ramp(s.rect(4,39,104,2),WOOD,.85,0)
    for x in(6,54,102): s.beam(x,58,x,38,5,base=.5)
    for k in range(3): s.ramp(s.rect(20,44+k*5,20,5),WOOD,.75-k*.12,.2); s.ramp(s.rect(20,48+k*5,20,1),CHAR,.2,0)
    s.ramp(((s.x-70)/9)**2+((s.y-28)/5)**2<1,WOOD,.4,.3); s.ramp(s.rect(61,18,19,10),WOOD,.5-(s.x-61)*.015,.3,SOUTH); s.ramp(((s.x-70)/9.5)**2+((s.y-18)/4)**2<1,WOOD,.82,.3)
    for x in(8,100): s.beam(x,38,x,4,3,base=.55)
    s.beam(8,6,26,6,2,base=.5); s.ramp((s.x>12)&(s.x<24)&(s.y>7)&(s.y<24-np.abs((s.x%4)-2)),hx("3a1026 64162c 961f30 c83a38"),.55+np.sin(s.x*.8)*.2,.3)
    s.outline(); s.bump(); s.save("scaffold")
def captives():
    """People on their knees with a rope around them, and the same people on their feet. Also the people of Greyford."""
    face="\n".join(l if i<7 else l.replace("b","f") for i,l in enumerate(FRONT.split("\n")))
    sk="""...kllLLLLllk...
..kllLLmLLLllk..
..kllLLmLLLllk..
..kllLmLLLLllk..
..kkkkkkkkkkkk.."""
    knees="""..ktTTTTTTTTtk..
..ktTTtkktTTtk..
..kkkkkkkkkkkk.."""
    def two(name,body,legs,p): sheet(name,[[person(body,legs,0,p),person(body,legs,1,p)]],16,24)
    def both(name,body,legs,p):
        two(name,body,legs,p); b=body.split("\n"); b[13]=".krrrrrrrrrrrrk."; b[15]=".krrrrrrrrrrrrk."; f=[]
        for bob in(3,3):
            g=S(16,24); q=person("\n".join(b[:18]),knees,bob,dict(p,r="c9a468")); low=person("\n".join(["."*16]*2),knees,0,p)
            g.c,g.a,g.n=q.c,q.a,q.n; g.c[21:24]=low.c[19:22]; g.a[21:24]=low.a[19:22]; g.n[21:24]=low.n[19:22]; f.append(g)
        sheet(name+"_captive",[f],16,24)
    both("rowan",FRONT,L_F[0],dict(PAL,h=("4a2c20","2f4a5a"),H=("6e4028","44687a"),i=("985c34","6890a0"),b="6e4028",l="3a3040",L="5a4c5c",m="7c6c78"))
    both("wenna",face,sk,dict(PAL,h=("2a2230","6a3a4a"),H=("3e3244","8c5060"),i=("5c4a60","b07080"),b="3e3244",l="54344a",L="7a4c64",m="a07088",s="3c2c2a",G="c79a52",g="c79a52"))
    both("garrick",FRONT,L_F[0],dict(PAL,h=("77747c","5a4a30"),H=("a09ca2","7c6844"),i=("ccc8c8","a08c60"),b="a09ca2",l="4a4030",L="6c5e48",m="8c7c60"))
    two("finn",FRONT,L_F[0],dict(PAL,h=("2a2230","3c4434"),H=("3e3244","5c6648"),i=("5c4a60","808c64"),b="3e3244",l="3c322c",L="5c4c40",m="7c6a58"))
    two("maud",face,sk,dict(PAL,h=("8a8890","3a4450"),H=("b4b2b6","56646f"),i=("dcdad8","7c8c94"),b="b4b2b6",l="30363e",L="4a545e",m="6a7680",s="2a2c34",G="c79a52",g="c79a52"))
    two("bram",FRONT,L_F[0],dict(PAL,h=("7a3a1c","4c2c24"),H=("a85428","70443a"),i=("d07a3c","986454"),b="a85428",l="2e2c34",L="46444e",m="646070"))
    two("miller",FRONT,L_F[0],dict(PAL,h=("b8b0a4","8a8478"),H=("dcd4c4","b4ac9c"),i=("f4ecdc","d8d0c0"),b="6e4a30",l="6a6258",L="948a7c",m="b8ae9c"))
    two("innkeeper",face,sk,dict(PAL,h=("8a3a20","7a2c34"),H=("b85428","a04048"),i=("e07c3c","c86860"),b="b85428",l="c8bca8",L="e4dac4",m="f4eedc",s="3c2c2a",G="c79a52",g="c79a52"))
    two("emmet",face,sk.replace("m","L"),dict(PAL,h=("4a2e1c","8a8272"),H=("7a5030","b8b09c"),i=("a87848","dcd6c4"),b="7a5030",l="2c2e3a",L="444858",m="5c6274",s="3c2c2a",G="8a8c94",g="8a8c94"))   # a deserter, without the king's colours
    two("reed",FRONT,L_F[0],dict(PAL,h=("2c2420","4c5a34"),H=("443830","68783e"),i=("64544a","8c9c58"),b="443830",l="4c3a2c",L="745840",m="94744e"))
def outpost():
    """The soldiers' camp in the hills: walls of tree trunks, towers, tents, cages, and the stone hall with the green light."""
    PALE=hx("23172a 3f2a30 614038 8a5c40 b48450 d8ac70"); CANVAS=hx("3a1a28 64242e 96363a b85a4c d88c6c"); SAND=hx("4a3a40 766058 a48c74 ccb48e e8d6ac"); IRON_=hx("1e202c 3a3f52 646b80 aeb6c4")
    GREEN=hx("0c3024 167048 2cc070 90f0a0 e8ffd8")
    def log(s,x,y,h,seed,w=8):
        """One trunk with a point, standing on y+h."""
        u=(s.x-x-w/2+.5)/(w/2); m=(np.abs(u)<1)&(s.y>=y+np.abs(u)*6)&(s.y<y+h); v=.62-u*.22-((s.x*7+s.y//5*3+seed)%11==0)*.16+(noise(s.h,s.w,5,seed)-.5)*.3-(s.y-y)/h*.18
        s.ramp(m,PALE,v,.3,np.dstack([u*.8,s.x*0+.3,s.x*0+.7])); s.ramp(m&(s.y<y+np.abs(u)*6+2),PALE,.95,0); e=m&((s.x<=x)|(s.x>=x+w-1)); s.c[e]=np.array(PALE[0])
    def rope(s,x,y,w): s.ramp(s.rect(x,y,w,3)&s.a,SAND,.5-((s.x+s.y)%3==0)*.25,0)
    s=S(34,50)
    for k in range(4): log(s,1+k*8,[2,4,1,3][k],46-[0,2,-1,1][k],k+3)
    rope(s,0,15,34); rope(s,0,36,34); s.outline(); s.bump(); s.save("palisade")
    for name,long in(("palisade_side_a",144),("palisade_side_b",224)):
        s=S(14,long+48)
        for k in range(long//8): log(s,1,2+k*8+(k*5%3),44,k,12)
        s.outline(); s.bump(); s.save(name)
    s=S(18,120)   # the gate inside the camp, closed, from the side
    for k in range(9): log(s,3,4+k*8,46,k,12)
    for y in(18,46,74,100): s.ramp(s.rect(2,y,14,4)&s.a,IRON_,.7-(s.y-y)*.12,0)
    s.outline(); s.bump(); s.save("camp_gate")
    s=S(58,112)   # tower
    for q in((10,108,14,50),(48,108,44,50),(12,100,46,62),(46,100,12,62)): s.beam(*q,4,ramp=PALE,base=.5)
    s.ramp(s.rect(5,46,48,8),PALE,.5-((s.x%6)==0)*.25,.3,SOUTH); s.ramp(s.rect(5,44,48,3),PALE,.9,0)
    s.ramp(s.rect(9,20,40,24),CHAR,.35-(s.y-20)*.006,.3); 
    for x in(8,48): s.beam(x,46,x,16,4,ramp=PALE,base=.55)
    s.ramp(s.rect(6,33,46,12),PALE,.66-((s.x%8)==0)*.35+(noise(112,58,5,8)-.5)*.3,.3,SOUTH); s.ramp(s.rect(5,32,48,2),PALE,.95,0)
    s.ramp((s.y>=3)&(s.y<20)&(np.abs(s.x-28.5)<6+(s.y-3)*1.25),CANVAS,.85-(s.y-3)*.03-((s.x+s.y*0)%7==0)*.25,.4,SLOPE)
    g=s.rect(26,24,5,6); s.ramp(g,hx("f0a040 ffd878 fff4c8"),.8,0); s.glow(g,(255,205,110)); s.outline(); s.bump(); s.save("watchtower")
    for name,C in(("tent",CANVAS),("tent_plain",SAND)):
        s=S(80,62); u=np.abs(s.x-39.5); m=(s.y>=4)&(s.y<58)&(u<(s.y-2)*.68+1); fold=np.sin((s.x-39.5)/np.maximum(s.y-2,1)*26)
        s.ramp(m,C,.66-(s.x-39)*.005+fold*.13-(s.y-4)*.003+(noise(62,80,9,4)-.5)*.3,.4,np.dstack([(s.x-39.5)/50,s.x*0+.5,s.x*0+.7]))
        d=(s.y>=20)&(s.y<58)&(u<(s.y-18)*.26); s.ramp(d,CHAR,.3-(s.y-20)*.004,.3); s.ramp((s.y>=18)&(s.y<58)&(np.abs(u-(s.y-16)*.27)<1.3),C,.97,0)
        s.ramp(m&(s.y>=53)&~d,C,.3,0); s.beam(39.5,10,39.5,0,2); s.outline(); s.bump(); s.save(name)
    for name in("cage","cage_open"):
        s=S(44,50); s.ramp(s.rect(3,40,38,7),PALE,.45-((s.x%6)==0)*.2,.3,SOUTH); s.ramp(s.rect(3,39,38,2),PALE,.85,0)
        for x in(5,39): s.beam(x,46,x,8,4,ramp=PALE,base=.5)
        s.ramp(s.rect(2,5,40,8),PALE,.75-((s.x%7)==0)*.25-(s.y-5)*.03,.3,(0,-.1,1)); s.ramp(s.rect(2,12,40,2),PALE,.25,0)
        s.outline(); s.bump()
        if name=="cage":   # after the outline, so that the prisoner can be seen between the bars
            for x in(11,17,26,32): s.ramp(s.rect(x,14,1,25),IRON_,.9,0); s.ramp(s.rect(x+1,14,1,25),IRON_,.1,0)
            s.ramp(s.rect(35,24,6,7),CHAR,0,0); s.ramp(s.rect(36,25,4,5),STRAW,.9-(s.y-25)*.08,0); s.ramp(s.rect(37,27,2,2),CHAR,0,0)
        s.save(name)
    s=S(40,26)   # chests and sacks: what the army stole
    s.ramp(((s.x-30)/8)**2+((s.y-17)/7)**2<1,SAND,.7-(s.y-17)*.05,.4); s.ramp(s.rect(4,11,21,12),WOOD,.5-((s.y%5)==0)*.2,.3,SOUTH); s.ramp(s.rect(4,5,21,7),WOOD,.75-((s.x%7)==0)*.2,.3,(0,-.3,1))
    for x in(6,21): s.ramp(s.rect(x,5,2,18),IRON_,.7,0)
    s.ramp(s.rect(13,10,4,5),LEAF,.9,0); s.ramp(s.rect(27,9,5,2),STRAW,.9,0); s.outline(); s.bump(); s.save("loot")
    s=S(212,156)   # the hall
    stones(s,s.rect(8,44,196,106),91,13,9,.5); stones(s,s.rect(60,14,92,136),93,13,9,.62)
    for a,b,y in((8,60,34),(152,204,34),(60,152,4)):
        for x in range(a,b-6,14): stones(s,s.rect(x,y,9,12),95+x,9,6,.7)
    s.ramp(s.rect(58,16,96,3)|s.rect(6,46,54,3)|s.rect(152,46,54,3),STONE,.95,.2,(0,-.3,.9))
    def arch(cx,yt,yb,r,g=0): return (np.abs(s.x-cx)<=r+g)&(s.y<=yb)&((s.y>=yt+r)|(np.hypot(s.x-cx,s.y-yt-r)<=r+g))
    for cx,yt,yb in((32,74,98),(180,74,98),(86,36,62),(126,36,62)):
        s.ramp(arch(cx,yt,yb,6,3),STONE,.85,.3,SOUTH); g=arch(cx,yt,yb,6); s.ramp(g,GREEN,.35+(s.y-yt)/40,.6); e=np.dstack([s.c.astype(np.uint8),np.full((s.h,s.w),230,np.uint8)]); s.e[g]=e[g]
        b=g&((s.x==cx)|(s.y%8==0)); s.ramp(b,STONE,.1,0); s.e[b]=0
    s.ramp(arch(106,98,150,17,5),STONE,.85-.25*((np.floor(np.degrees(np.arctan2(s.y-115,s.x-106))/15)%2)==0),.3,SOUTH); d=arch(106,98,150,17)
    s.ramp(d,IRON_,.42-((s.x-106)%9==0)*.2+(noise(156,212,7,6)-.5)*.2,.3,SOUTH)
    for y in(112,128,143): s.ramp(d&(np.abs(s.y-y)<2),IRON_,.75,0); s.ramp(d&(s.y==y)&(s.x%5==0),IRON_,.99,0)
    sl=d&(np.abs(s.x-106)<=1); s.ramp(sl,GREEN,.8,0); s.glow(sl,(120,240,150)); f=s.rect(90,148,33,2); s.ramp(f,GREEN,.6,0); s.glow(f,(60,200,120))
    s.ramp(s.rect(110,126,4,6),LEAF,.8,0)
    CR=hx("3a1026 64162c 961f30 c83a38")
    for cx in(72,140):
        m=(np.abs(s.x-cx)<7)&(s.y>=70)&(s.y<124-np.abs((s.x-cx)%7-3)*2); s.ramp(m,CR,.6+np.sin(s.x*.9)*.18-(s.y-70)/220,.4); s.ramp(s.rect(cx-9,68,19,3),STRAW,.8,0)
        for row,t in enumerate(["#..#..#","#.###.#","#######","#######"]):
            for i,c in enumerate(t):
                if c=="#": s.ramp(s.rect(cx-3+i,84+row,1,1),LEAF,.93,0)
    iv=(s.a&(noise(156,212,13,7)+np.clip((s.y-110)/160,-.2,.25)>.76)&~arch(106,98,150,17,5)&(s.e[...,3]==0)); s.ramp(iv,GRASS,.45+(noise(156,212,2,7)-.5)*.7,.3)
    s.outline(); s.bump(1.6); s.save("keep")
def outpost_ground():
    """Writes the plan first: one pixel for each tile of the map."""
    G,D,P=(80,140,70),(160,115,75),(150,150,165); a=np.zeros((46,100,3),np.uint8); a[:]=G
    a[23:27,0:36]=D; a[24:28,8:14]=D; a[15:41,36:68]=D; a[23:27,66:72]=D; a[19:38,71:91]=P; a[13:16,40:60]=D
    Image.fromarray(a).save(f"{ROOT}/tools/art/outpost_ground.png"); ground("outpost",plan="outpost_ground")
SPECTRE=hx("06100e 0c3024 167048 2cc070 90f0a0 e8ffd8")
def hall():
    """Inside the hall of the outpost, one picture of 640 x 368. The room is the part from 64,96 to 576,336."""
    W,H=640,368; s=S(W,H); s.ramp(s.rect(0,0,W,H),CHAR,.02,0); fl=s.rect(64,96,512,240)
    t=S(128,96); stones(t,t.rect(0,0,128,96),31,22,16,.42,(0,0,1.)); rep=lambda q:np.tile(q,(H//96+1,W//128+1,1))[:H,:W]; s.c[fl]=rep(t.c)[fl]; s.n[fl]=rep(t.n)[fl]; s.a|=fl
    wl=s.rect(64,34,512,62); stones(s,wl,32,15,10,.5); s.ramp(s.rect(64,90,512,6),STONE,.3,.3,SOUTH); s.ramp(s.rect(60,30,520,5),STONE,.9,.2)
    for x in(54,576): stones(s,s.rect(x,30,10,312),x,9,12,.32)
    stones(s,s.rect(54,336,532,10)&~s.rect(302,336,36,10),34,14,9,.4); s.ramp(s.rect(302,336,36,11),STONE,.55-(s.y-336)*.03,.4)
    for x in(140,244,396,500):   # half pillars
        stones(s,s.rect(x-9,34,18,64),x,10,9,.66); s.ramp(s.rect(x-12,34,24,5)|s.rect(x-12,94,24,5),STONE,.92,.2)
    RUG=hx("2a0c18 4c1420 7c1f2a a8323a d8a050")
    c=s.rect(300,170,40,166); s.ramp(c,RUG,.5+(noise(H,W,3,8,1)-.5)*.25,.3); s.ramp(c&((s.x<303)|(s.x>336)),RUG,.95,0); s.ramp(c&((s.x==304)|(s.x==335)),RUG,.05,0)
    for k,(a,b) in enumerate(((52,26),(40,20))):   # round steps
        d=((s.x-320)/a)**2+((s.y-164+k*4)/b)**2; s.ramp(((s.x-320)/a)**2+((s.y-168+k*4)/b)**2<1,STONE,.22,.3); s.ramp(d<1,STONE,.55+k*.12+(noise(H,W,6,9)-.5)*.25,.3); s.ramp((d<1)&(d>.9),STONE,.9,0)
    for a in range(12): x,y=320+math.cos(a*.5236)*34,160+math.sin(a*.5236)*16; q=s.rect(int(x),int(y),2,2); s.ramp(q,SPECTRE,.7,0); s.glow(q,(60,210,120))
    gold=hx("4a2a24 8a5228 c48a34 f0c452 fff0a0"); nz=noise(H,W,2.2,5,1)
    for cx,cy,a,b in((112,128,44,22),(528,124,42,20),(100,286,32,22),(545,300,30,24),(190,112,30,12),(452,112,32,12)):   # heaps of coins
        d=((s.x-cx)/a)**2+((s.y-cy)/b)**2+(nz-.5)*.3; m=(d<1)&fl; s.c[(((s.x-cx)/a)**2+((s.y-cy-4)/b)**2<1)&fl]*=.45
        s.ramp(m,gold,.72-d*.3-(s.y-cy)/b*.22+(nz-.5)*.7,.3,np.dstack([(s.x-cx)/a*.7,(s.y-cy)/b*.5,s.x*0+.7]))
        r=np.random.RandomState(cx)
        for i in range(7): x,y=int(r.normal(cx,a*.45)),int(r.normal(cy,b*.4)); q=s.rect(x,y,2,2)&m; s.ramp(q,[gold,hx("2a4a8a 5a8ad0 b0d8f8"),hx("7a1c2c c83a48 f08c8c"),PLAS][r.randint(4)],.9,0)
    for x,C in((192,("2a3a6a 4a6aa8 8ab0d8")),(448,("6a4a2a a87a42 e0b878")),(320,("3a1026 7c1f2a b83a38"))):   # pictures and cloth from the villages
        q=s.rect(x-17,44,34,30); s.ramp(q,STRAW,.8,.2); q=s.rect(x-14,47,28,24); s.ramp(q,hx(C),.3+noise(H,W,7,x)*.6,.5)
    for wx in(92,548): s.ramp(s.rect(wx-2,50,5,12),WOOD,.5,0); q=s.rect(wx-1,45,3,5); s.ramp(q,hx("e8642a ffcf62 fff3b8"),.8,0); s.glow(q,(255,190,100))
    s.c[s.rect(64,96,512,5)]*=.6; s.bump(1.2); s.save("hall","ground")
def crystal():
    """Eight moments of the hovering crystal with its green and black aura, the block it hovers over, and the table with the book."""
    n,w,h=8,48,64; sh=S(w*n,h); nz=noise(h*2,w,5,3); nz=np.vstack([nz[:h]*.5+nz[h:][::-1]*.5]*2)
    for t in range(n):
        s=S(w,h); cy=27+round(math.sin(t/n*6.283)*1.6); X,Y=s.x-23.5,s.y-cy
        for k in range(26):   # shreds of aura that rise around it
            r=np.random.RandomState(k); a=r.uniform(0,6.28)+t/n*6.283*(1 if k%2 else -1)*.5; f=(r.uniform()+t/n)%1; x=23.5+math.cos(a)*(8+r.uniform(0,7)); y=cy+16-f*36
            m=np.hypot(s.x-x,(s.y-y)*.6)<(1-f)*2.6+.3; dark=k%3==0; s.ramp(m,SPECTRE,.05 if dark else .45+.3*(1-f),0)
            if not dark: s.glow(m,(40,190,105),int(200*(1-f)))
            else: s.e[m]=0
        d=np.abs(X)/8.5+np.abs(Y)/16; m=d<1; v=.62-X*.045-Y*.012+((X>-2)&(X<1))*.2-((X>=1)&(Y>0))*.2; s.ramp(m,SPECTRE[1:],v,.15,np.dstack([np.sign(X)*.6,np.sign(Y)*.3,s.x*0+.7]))
        e=np.dstack([s.c.astype(np.uint8),np.full((h,w),235,np.uint8)]); s.e[m]=e[m]; o=nd.binary_dilation(m)&~m; s.c[o]=(6,16,14); s.a|=o; s.e[o]=0
        for a_ in("c","a","n","e"): getattr(sh,a_)[:,t*w:t*w+w]=getattr(s,a_)
    sh.save("crystal","props")
    s=S(36,26); stones(s,s.rect(6,8,24,15),61,8,6,.55); s.ramp(s.rect(3,4,30,6),STONE,.85-((s.x+s.y)%7==0)*.2,.3,(0,-.3,.9)); s.ramp(s.rect(4,21,28,4),STONE,.6,.3); q=s.rect(8,14,20,1); s.ramp(q,SPECTRE,.6,0); s.glow(q,(50,200,110)); s.outline(); s.bump(); s.save("pedestal")
    s=S(56,40); s.ramp(s.rect(3,12,50,14),WOOD,.72-((s.y%5)==0)*.15,.3,(0,-.1,1)); s.ramp(s.rect(3,26,50,5),WOOD,.35,.3,SOUTH)
    for x in(5,47): s.ramp(s.rect(x,31,4,7),WOOD,.35,0)
    s.ramp(s.rect(17,10,22,12),hx("2a1820 5a2a30 8a4038"),.5,0); s.ramp(s.rect(18,9,20,11),PLAS,.85-((s.y%3)==0)*.2-np.abs(s.x-27.5)*.008,0); s.ramp(s.rect(27,9,1,11),PLAS,.1,0)
    s.ramp(s.rect(44,7,4,8),PLAS,.9,0); q=s.rect(45,3,2,4); s.ramp(q,hx("ffcf62 fff3b8"),.8,0); s.glow(q,(255,215,120)); s.ramp(s.rect(7,14,6,7),PLAS,.7,.3); s.outline(); s.bump(); s.save("book_table")
    s=S(30,34)   # a bell from a village church
    u=np.abs(s.x-14.5); m=(s.y>=5)&(s.y<29)&(u<5+np.clip(s.y-5,0,8)*.5+np.clip(s.y-22,0,7)*.6); s.ramp(m,hx("3a2420 6e4a2c a87a3c dcb25c fbe8a0"),.72-(s.x-14)*.045-((s.y==9)|(s.y==23))*.3,.3,np.dstack([(s.x-14.5)/11,s.x*0+.2,s.x*0+.7])); s.ramp(s.rect(12,1,6,5),WOOD,.6,.3); s.ramp(s.rect(12,29,5,3),CHAR,.6,0); s.outline(); s.save("bell")
    s=S(28,36)   # a shield with a blue sign
    X,Y=s.x-13.5,s.y-14; m=(Y>-12)&(np.abs(X)<11*np.sqrt(np.clip(1-(np.clip(Y,0,18)/18)**2,0,1))); s.ramp(m,hx("16203c 24407c 3c6cb8 7cb0e8"),.6-X*.03,.3); e=m&~nd.binary_erosion(m,iterations=2); s.ramp(e,STONE,.85-X*.03,.2)
    s.ramp(m&((np.abs(X)+np.abs(Y+1)<6)&(np.abs(X)+np.abs(Y+1)>3)|(np.abs(X)<1)&(np.abs(Y)<9)),STONE,.97,0); s.outline(); s.bulge(5); s.save("blue_shield")
    s=S(32,24)   # a box with toys and a silver comb
    s.ramp(s.rect(3,10,26,11),WOOD,.55-((s.y%4)==0)*.2,.3,SOUTH); s.ramp(s.rect(3,8,26,3),WOOD,.85,0); s.ramp(s.rect(7,3,9,5)|s.rect(6,1,3,4)|s.rect(7,7,2,3)|s.rect(14,7,2,3),STRAW,.75,.2); s.ramp(s.rect(20,4,4,6),hx("7a2c34 c86860"),.6,0); s.ramp(s.rect(20,2,4,3),PLAS,.7,0); s.outline(); s.save("toy_box")
    s=S(26,42)   # straw man
    s.beam(12.5,40,12.5,14,3); s.beam(2,19,23,19,2.4); ST=hx("5a3e26 8e6a34 c09a48 e2c26c f6e29a"); m=((s.x-12.5)/6)**2+((s.y-23)/8.5)**2<1; s.ramp(m,ST,.6-(s.x-12)*.05+(noise(42,26,2,4,1)-.5)*.5,.3,np.dstack([(s.x-12.5)/6,s.x*0,s.x*0+.7]))
    m=np.hypot(s.x-12.5,s.y-9)<5.6; s.ramp(m,ST,.72-(s.x-12)*.05+(noise(42,26,2,6,1)-.5)*.4,.3,np.dstack([(s.x-12.5)/6,(s.y-9)/6,s.x*0+.7])); s.ramp(s.rect(7,26,12,2)|s.rect(9,14,8,2),WOOD,.4,0); s.ramp(s.rect(10,8,1,2)|s.rect(14,8,1,2),CHAR,0,0)
    for x in(2,22): s.ramp(s.rect(x,17,3,5),ST,.9,.3)
    s.outline(); s.save("straw_man","characters")
def hunter_eyes():
    """Only the eyes of the walking pictures. They glow once he has the power."""
    from looks import EIRAN_FULL as E
    sh=Image.new("RGBA",(64,96)); walk=(0,1,0,1); side=(0,1,0,1)
    for row,(k,bobs) in enumerate((("down",walk),("up",walk),("side",side),("side",side))):
        for c,b in enumerate(bobs):
            for y,l in enumerate(E[k].split("\n")):
                for x,q in enumerate(l[:16]):
                    if q=="e" and y<11: sh.putpixel((c*16+(15-x if row==3 else x),row*24+y+b),(128,255,170,255))
    sh.save(f"{ROOT}/art/characters/hunter_eyes.png")
def wilds_ground():
    G,D,R=(80,140,70),(160,115,75),(60,110,160); a=np.zeros((46,80,3),np.uint8); a[:]=G
    a[23:26,0:28]=D; a[18:30,27:50]=D; a[20:28,49:54]=D
    for y in range(46): x=60+round(2.5*math.sin(y*.17)); a[y,x:x+7]=R
    Image.fromarray(a).save(f"{ROOT}/tools/art/wilds_ground.png"); ground("wilds",plan="wilds_ground",pebbles=.05)
def meadows_ground():
    """The Long Meadows: 160 x 92 tiles. A road from west to east, a crossroads, and paths to everything worth finding."""
    G,D,R,P=(80,140,70),(160,115,75),(60,110,160),(150,150,165); a=np.zeros((92,160,3),np.uint8); a[:]=G
    def path(pts,w=3):
        for (x0,y0),(x1,y1) in zip(pts,pts[1:]):
            n=int(max(abs(x1-x0),abs(y1-y0)))*2+1
            for i in range(n+1):
                x,y=x0+(x1-x0)*i/n,y0+(y1-y0)*i/n; a[round(y-w/2):round(y+w/2),round(x-w/2):round(x+w/2)]=D
    path([(0,46),(42,46),(52,40),(62,39),(72,43),(84,44),(100,42),(122,45),(160,45)]); path([(82,44),(81,30),(80,16)],2)          # to the stones
    path([(82,45),(80,58),(84,74)]); path([(50,75),(66,76),(84,74),(110,76),(134,73),(160,74)])                                # the king's road in the south
    path([(50,75),(46,68)],2); path([(104,42),(112,32),(120,24),(127,17)],2); path([(44,45),(44,30)],2)                        # farm, hidden camp, mill
    Y,X=np.mgrid[0:92,0:160]
    for y0,y1,x0,x1 in((9,23,119,141),(59,70,37,55),(8,20,72,90),(69,81,110,130),(39,51,137,153),(24,33,38,52)): a[np.abs((X-(x0+x1-1)/2)/((x1-x0)/2))**2.6+np.abs((Y-(y0+y1-1)/2)/((y1-y0)/2))**2.6<1]=D
    for y in range(92): x=29+round(2.5*math.sin(y*.13)+1.2*math.sin(y*.31)); a[y,x:x+7]=R
    Image.fromarray(a).save(f"{ROOT}/tools/art/meadows_ground.png"); ground("meadows",plan="meadows_ground",pebbles=.07,more=3)
def fenwood_icons():
    """Pictures of what can be found in the Fenwood: a ring, a wolf hood and trousers."""
    q=np.array(Image.open(f"{ROOT}/art/ui/gear_icons.png").convert("RGBA")); new=np.concatenate([q[:20,140:160],q[:20,0:20],q[:20,40:60]],1).astype(float)
    for k,c in enumerate(((.75,.8,1.)  ,(1.5,1.2,1.35),(.7,1.15,1.05))): new[:,k*20:k*20+20,:3]=np.clip(new[:,k*20:k*20+20,:3]*c,0,255)
    Image.fromarray(new.astype(np.uint8)).save(f"{ROOT}/art/ui/gear_icons_3.png")
def burning():
    """Burned grass with embers, a horn and the general's seal."""
    for k,(w,h) in enumerate(((112,64),(76,46))):
        s=S(w,h); q=((s.x-w/2)/(w*.44))**2+((s.y-h/2)/(h*.42))**2+(noise(h,w,9,21+k,2)-.5)*1.1; m=(q<.85)|((q<1.15)&((s.x+s.y)%2==0))
        s.ramp(m,CHAR,.5+(noise(h,w,4,8+k)-.5)*.8,.25); e=(np.random.RandomState(k+2).rand(h,w)>.985)&(q<.8); s.ramp(e,hx("c23a18 ff8a3a ffd890"),.6,0); s.glow(e,(255,130,50),200); s.save(f"scorch{k+1}")
    q=np.array(Image.open(f"{ROOT}/art/ui/gear_icons.png").convert("RGBA")); new=np.concatenate([q[:20,80:100],q[:20,140:160]],1).astype(float)
    for k,c in enumerate(((1.1,.85,.55),(1.35,.6,.45))): new[:,k*20:k*20+20,:3]=np.clip(new[:,k*20:k*20+20,:3]*c,0,255)
    Image.fromarray(new.astype(np.uint8)).save(f"{ROOT}/art/ui/gear_icons_4.png")
def revolt():
    """Chapter 3: people who lost their villages, a child with a hen, the king's fallen statue, the broken bridge, and things to find."""
    face="\n".join(l if i<7 else l.replace("b","f") for i,l in enumerate(FRONT.split("\n"))); sk="...kllLLLLllk...\n..kllLLmLLLllk..\n..kllLLmLLLllk..\n..kllLmLLLLllk..\n..kkkkkkkkkkkk.."
    def two(name,body,legs,p,change=lambda f,i:f): sheet(name,[[change(person(body,legs,i,p),i) for i in(0,1)]],16,24)
    two("ysmay",face,sk,dict(PAL,h=("5c3a24","4a3a54"),H=("84583a","6a5478"),i=("ac7c54","8c749c"),b="84583a",l="3a2e44",L="54445e",m="74607c",s="2c2026",G="c79a52",g="c79a52"))
    two("odo",FRONT,L_F[0],dict(PAL,h=("9a98a0","4c4034"),H=("c8c6ca","6c5a46"),i=("ecebe8","8c765c"),b="d4d2d4",l="2e2a30",L="48424a",m="605860"))
    def small(f,i):
        g=S(16,24); keep=[y for y in range(24) if y not in(13,14,16,19,20)]   # the same person, five lines shorter
        for a in("c","a","n"): getattr(g,a)[5:]=getattr(f,a)[keep]
        for y,l in enumerate(("..ww.....","..www...w","ywwwwwww.","..wwwww..","...www...")):   # the hen
            for x,c in enumerate(l):
                if c!=".": g.c[15+y+i,4+x]=(226,218,204) if c=="w" else (224,150,60); g.a[15+y+i,4+x]=True
        g.c[14+i,6:8]=(190,50,44); g.c[16+i,6]=(20,16,24); return g
    two("pell",face,L_F[0],dict(PAL,h=("a06c34","5a3c34"),H=("c8944c","7c5846"),i=("e8bc74","9c765e"),b="c8944c",l="3a2c30",L="564248",m="705a5e"),small)
    q=Image.open(f"{OUT}/statue.png").convert("RGBA"); a=np.array(q); w,h=92,58; s=S(w,h)   # only the block still stands, the king lies beside it
    s.c[38:58,0:44]=a[38:58,:,:3]; s.a[38:58,0:44]=a[38:58,:,3]>0
    king=np.array(Image.fromarray(a[0:37,8:36]).rotate(-82,expand=True,resample=0)); kh,kw=king.shape[:2]; y0,x0=57-kh,91-kw; m=king[...,3]>0; m[:, kw-9:kw-6]=False
    s.c[y0:y0+kh,x0:x0+kw][m]=king[...,:3][m]; s.a[y0:y0+kh,x0:x0+kw]|=m; r=np.random.RandomState(5)
    for _ in range(9): x,y=r.randint(36,86),r.randint(48,56); s.ramp(s.rect(x,y,r.randint(2,5),r.randint(2,4)),STONE,r.uniform(.4,.8),.3)
    s.c,s.a=s.c[:,::-1].copy(),s.a[:,::-1].copy(); s.outline(); s.bulge(4,.8); s.bump(); s.save("statue_down")
    for e in("","_n"):   # the bridge without its middle
        b=np.array(Image.open(f"{OUT}/bridge{e}.png").convert("RGBA")); H,W=b.shape[:2]; Y,X=np.mgrid[0:H,0:W]; edge=noise(H,1,5,7,2)[:,0]*26+((np.arange(H)//7)%2)*7; gap=(X>30+edge[:,None])&(X<W-18-edge[::-1][:,None]*.7); b[gap]=0
        if e=="": burnt=(X>20+edge[:,None])&(X<W-8-edge[::-1][:,None]*.7)&(b[...,3]>0); b[burnt,:3]=(b[burnt,:3]*.45).astype(np.uint8)
        Image.fromarray(b).save(f"{OUT}/bridge_broken{e}.png")
    s=S(56,26); d=((s.x-28)/25)**2+((s.y-13)/10.5)**2+(noise(26,56,6,4)-.5)*.35; s.ramp(d<1,CHAR,.75-np.clip(1-d,0,1)*.7,.3); s.ramp((d<1)&(d>.72)&(s.y<14),DIRT,.5,.4)   # a hole that something from the sky has made
    for x,y in((24,15),(31,12),(29,17)): g=s.rect(x,y,3,2); s.ramp(g,SPECTRE,.75,0); s.glow(g,(70,225,130),210)
    s.save("crater")
    icons=np.array(Image.open(f"{ROOT}/art/ui/gear_icons.png").convert("RGBA")); s=S(40,20); t=np.hypot((s.x-9.5)*.95,(s.y-9.5)*1.15); ring=np.abs(t-6)<1.9   # a piece of rope, worn on a cord
    s.ramp(ring,STRAW,.72-((s.x+s.y)%3==0)*.35-(s.y-9)*.02,0); s.ramp(s.line(9,15,6,19,1.8)|s.line(10,15,13,19,1.8),STRAW,.6,0); s.outline(); legs=icons[:20,40:60].astype(float); legs[...,:3]*=(.75,.85,1.25)
    s.c[:,20:]=legs[...,:3].clip(0,255); s.a[:,20:]=legs[...,3]>0; s.save("gear_icons_5","ui")
def kingsfields_ground():
    """The Kingsfields: 144 x 92 tiles of golden farm land. A river, the king's road, and five places around it."""
    G,D,Q=(80,140,70),(160,115,75),(60,110,160); a=np.zeros((92,144,3),np.uint8); a[:]=G; Y,X=np.mgrid[0:92,0:144]
    def path(pts,w=3):
        for (x0,y0),(x1,y1) in zip(pts,pts[1:]):
            n=int(max(abs(x1-x0),abs(y1-y0)))*2+1
            for i in range(n+1): x,y=x0+(x1-x0)*i/n,y0+(y1-y0)*i/n; a[round(y-w/2):round(y+w/2),round(x-w/2):round(x+w/2)]=D
    def blob(c,x0,x1,y0,y1,p=2.6): a[np.abs((X-(x0+x1)/2)/((x1-x0)/2))**p+np.abs((Y-(y0+y1)/2)/((y1-y0)/2))**p<1]=c
    for p in((54,62,54,60),(88,96,22,28),(20,28,56,61),(122,132,72,79)): blob(Q,*p,2.)
    path([(0,46),(76,46),(92,44),(106,42),(143,42)]); path([(42,46),(44,36),(43,26)]); path([(32,46),(35,58),(36,68)]); path([(88,45),(88,62)]); path([(43,24),(28,20),(18,18)],2); path([(36,72),(50,80),(58,80)],2); path([(106,42),(104,26),(102,16)],2)
    for p in((34,54,13,27),(26,46,65,79),(79,100,58,71),(10,23,12,23),(53,64,75,85),(106,134,32,54),(95,109,8,18),(8,22,40,53)): blob(D,*p)
    for y in range(92): x=66+round(2.2*math.sin(y*.12)*(abs(y-46)>6)+1.2*math.sin(y*.27)*(abs(y-46)>6)); a[y,x:x+7]=Q
    Image.fromarray(a).save(f"{ROOT}/tools/art/kingsfields_ground.png"); ground("kingsfields",plan="kingsfields_ground",pebbles=.05,more=2)
    f=f"{ROOT}/art/ground/kingsfields.png"; q=np.array(Image.open(f).convert("RGBA")).astype(float); m=(q[...,1]>q[...,0]*1.02)&(q[...,1]>q[...,2]*1.05)   # late summer: the grass is turning to gold
    q[m,0]=q[m,0]*1.25+q[m,1]*.42; q[m,1]*=1.02; q[m,2]*=.72; Image.fromarray(q.clip(0,255).astype(np.uint8)).save(f)
def kingsfields():
    """What only the Kingsfields have: the windmill, whole and fallen, the granary, wheat, a scarecrow, beehives, and arrows from the sky."""
    for name in("windmill","windmill_fallen"):
        s=S(150,190); cx=75; fallen=name.endswith("fallen"); top=118 if fallen else 62; t=(s.y-top)/(184-top); half=(26 if not fallen else 32)+np.clip((s.y-62)/122,0,1)*12-(6 if fallen else 0); rim=noise(190,150,7,5)*16*fallen
        m=(s.y>=top+rim)&(s.y<184)&(np.abs(s.x-cx)<half); stones(s,m,41,10,6,.55-.18*fallen); s.n[m,0]+=((s.x-cx)/half)[m]; s.c[m]*=(1-np.clip((s.x-cx)/half,0,1)*.35)[m][:,None]
        for y in((104,)if not fallen else()):
            for x in(cx-16,cx+10): window(s,x,y,8,11)
        door(s,cx,184,19,30,ajar=fallen)
        if not fallen:
            cap=(s.y>34)&(s.y<=66)&(np.abs(s.x-cx)<(s.y-28)*.95); shingles(s,cap,12,30,66,ROOF); s.ramp(s.rect(cx-37,64,75,4),WOOD,.4,.3)
            for k in range(4):   # the sails
                a=math.radians(28+90*k); ux,uy=math.cos(a),math.sin(a); u=(s.x-cx)*ux+(s.y-56)*uy; v=-(s.x-cx)*uy+(s.y-56)*ux; cloth=(u>16)&(u<66)&(v>1)&(v<14); s.ramp(cloth,hx("6a5a50 a8947c d8c8a4 f4ead0"),.72-((u%9)<1.2)*.4-(v>12.6)*.35-((v%6)<1)*.2,.25); s.beam(cx,56,cx+ux*68,56+uy*68,3.4,base=.55)
            s.ramp(np.hypot(s.x-cx,s.y-56)<5,WOOD,.75,.3)
        else:
            for q in((40,120,70,182,5),(108,132,70,150,4),(118,182,140,160,5),(12,182,36,150,4),(60,110,92,140,4)): s.beam(*q,ramp=CHAR,base=.5)
            r=np.random.RandomState(6)
            for _ in range(40): x,y=r.randint(14,132),r.randint(172,184); s.ramp(s.rect(x,y,r.randint(3,7),r.randint(2,5)),STONE,r.uniform(.25,.7),.3)
        s.outline(); s.bump(1.3); s.save(name)
    cottage("granary",hx("2a1a1e 5a2e28 84463a a8644a c88a5c e8b87c"),77,180)
    s=S(40,26); r=np.random.RandomState(9); W_=hx("5c3e24 94682c c89638 ecc45c fce898")
    for i in range(34):
        x=r.randint(3,37); h=r.randint(13,21); y0=r.randint(20,25); lean=r.uniform(-2.5,2.5)
        s.ramp(s.line(x,y0,x+lean,y0-h,1.1),W_,.3+r.uniform(0,.3),0); s.ramp(((s.x-x-lean)/1.3)**2+((s.y-y0+h)/3.)**2<1,W_,.75+r.uniform(-.1,.2),0)
    s.bump(); s.save("wheat")
    s=S(34,46); s.beam(17,45,17,8,2.6); s.beam(3,18,31,18,2.2); s.ramp(s.rect(8,16,18,16)&(np.abs(s.x-17)<9-(s.y-16)*.15),hx("4a1a24 842c34 b0483c"),.6-((s.x+s.y)%7==0)*.3,.3); s.ramp(np.hypot((s.x-17)*1.1,s.y-9)<5.5,STRAW,.75-(s.x-17)*.03,.3); s.ramp(s.rect(10,3,15,2)|s.rect(13,0,9,4),WOOD,.45,.2)
    s.ramp(s.rect(14,8,2,2)|s.rect(18,8,2,2),CHAR,0,0); s.ramp((s.rect(2,16,5,5)|s.rect(28,16,5,5))&((s.x+s.y)%3>0),STRAW,.8,0); s.outline(); s.bump(); s.save("scarecrow")
    s=S(26,30)
    for k in range(5): w=[5,8,10,11,11][k]; s.ramp(((s.x-12.5)/w)**2+((s.y-7-k*4)/3.2)**2<1,STRAW,.8-k*.05-(s.x-12)*.02-((s.x+k*3)%5==0)*.2,.2)
    s.ramp(np.hypot(s.x-12.5,s.y-21)<2.2,CHAR,.1,0); s.ramp(s.rect(1,26,24,3),WOOD,.5,.2); s.outline(); s.bump(); s.save("beehive")
    sh=S(120,48); r=np.random.RandomState(4)   # arrows from the sky: falling, falling, stuck in the ground
    for f in range(3):
        for i in range(9):
            a=i*2.4; d=4+13*math.sqrt(i/9); x=f*40+20+math.cos(a)*d; y=38+math.sin(a)*d*.5-[17,6,0][f]; x1=x+4; y1=y-13
            sh.ramp(sh.line(x,y,x1,y1,1.3),WOOD,.75,0); sh.ramp(sh.line(x1-1,y1+3,x1,y1,2.6),hx("9c2833 cc4a46"),.6,0)
            if f<2: sh.ramp(sh.line(x-.5,y-1,x,y+1,1.8),STONE,.95,0)
    sh.outline(); sh.save("arrow_rain"); icons=np.array(Image.open(f"{ROOT}/art/ui/gear_icons.png").convert("RGBA")); new=np.concatenate([icons[:20,140:160],icons[:20,0:20],icons[:20,60:80]],1).astype(float)   # Vane's ring, a straw hat, boots
    grey=new[:,20:40,:3].mean(2,keepdims=True); new[:,20:40,:3]=grey*np.array((2.3,1.8,.95))   # straw, not green
    for k,c in enumerate(((1.2,1.15,1.35),(1.,1.,1.),(.9,.95,1.2))): new[:,k*20:k*20+20,:3]=np.clip(new[:,k*20:k*20+20,:3]*c,0,255)
    i=S(20,20); r=np.hypot(i.x-9.5,i.y-9.5); i.ramp(r<8,hx("1a2c4c 28508a 3c78b8 78b0dc"),.65-(i.x-9.5)*.03-(r>6)*.35,.2); i.ramp((np.abs(i.x-9.5)+np.abs(i.y-9.5)*.6<2.6)|(np.abs(i.y-9.5)+np.abs(i.x-9.5)*.6<2.6),STONE,.95,0); i.outline()   # a piece of Corvin's shield
    new=np.concatenate([new,np.dstack([i.c,i.a[...,None]*255 if i.a.ndim==2 else i.a*255]).astype(float)],1).clip(0,255)
    i=S(20,20); i.ramp(i.rect(3,4,14,12),hx("3a0c14 6a1620 9c2833 cc4a46"),.6-(i.x-9.5)*.02,.3); i.ramp(i.rect(4,15,12,2),STONE,.95,0); i.ramp(i.rect(5,4,1,12)|i.rect(9,8,4,4),hx("7a5a20 c8a040 f0d880"),.7,0); i.outline()   # the king's book
    new=np.concatenate([new,np.dstack([i.c,i.a[...,None]*255 if i.a.ndim==2 else i.a*255]).astype(float)],1).clip(0,255)
    Image.fromarray(new.astype(np.uint8)).save(f"{ROOT}/art/ui/gear_icons_6.png")
def coast_ground():
    """The Grey Coast: 144 x 92 tiles. Sand, pale grass, and the sea in the east and in the south."""
    G,D,Q=(80,140,70),(160,115,75),(60,110,160); a=np.zeros((92,144,3),np.uint8); a[:]=G; Y,X=np.mgrid[0:92,0:144]
    def path(pts,w=3):
        for (x0,y0),(x1,y1) in zip(pts,pts[1:]):
            n=int(max(abs(x1-x0),abs(y1-y0)))*2+1
            for i in range(n+1): x,y=x0+(x1-x0)*i/n,y0+(y1-y0)*i/n; a[round(y-w/2):round(y+w/2),round(x-w/2):round(x+w/2)]=D
    def blob(c,x0,x1,y0,y1,p=2.6): a[np.abs((X-(x0+x1)/2)/((x1-x0)/2))**p+np.abs((Y-(y0+y1)/2)/((y1-y0)/2))**p<1]=c
    east=119+2.5*np.sin(Y*.21)+1.5*np.sin(Y*.47)+14*np.clip((31-Y)/7,0,1)-np.clip(Y-58,0,40)*.35; south=82+2*np.sin(X*.13)+1.2*np.sin(X*.37); north=4+1.5*np.sin(X*.16)-6*(X<50)
    sea=(X>=east)|(Y>=south)|(Y<north); beach=(X>=east-4-2*np.sin(Y*.3))|(Y>=south-5-1.5*np.sin(X*.21)); a[beach&((Y>30)|(X<100))]=D
    path([(0,47),(40,47),(66,44),(92,47),(106,47)]); path([(40,47),(42,32),(38,20)],2); path([(66,44),(70,30),(76,20)],2); path([(60,45),(58,58),(60,68)],2); path([(92,47),(92,62),(96,70)],2); path([(108,42),(113,30),(116,20)]); path([(24,50),(30,62),(34,72)],2); path([(76,20),(60,12),(54,9)],2)
    for p in((6,25,39,54),(29,47,11,25),(65,87,12,27),(47,73,60,75),(83,109,62,79),(95,118,37,55),(103,130,9,28),(25,43,65,79)): blob(D,*p)
    for p in((49,55,62,66),(64,71,62,66),(49,56,70,74)): blob(Q,*p,3.)   # the salt pans
    a[sea]=Q; Image.fromarray(a).save(f"{ROOT}/tools/art/coast_ground.png"); ground("coast",plan="coast_ground",pebbles=.04,more=2,sea=True)
    f=f"{ROOT}/art/ground/coast.png"; q=np.array(Image.open(f).convert("RGBA")).astype(float); wet=np.array(Image.open(f"{ROOT}/art/ground/coast_water.png"))[...,3]>0
    g=(q[...,1]>q[...,0]*1.02)&(q[...,1]>q[...,2]*1.05)&~wet; grey=q[...,:3].mean(2)   # pale grass, and sand instead of earth
    for k,c in enumerate((138,140,108)): q[g,k]=q[g,k]*.72+grey[g]*.1+c*.27
    s=~g&~wet; 
    for k,c in enumerate((176,178,170)): q[s,k]=q[s,k]*.22+grey[s]*.34+c*.42
    d=nd.distance_transform_edt(wet); foam=wet&((d<2.2)|((np.abs(d-9-3*np.sin(np.mgrid[0:q.shape[0],0:q.shape[1]][1]*.05))<.9)&(noise(*wet.shape,12,7)>.5))); q[foam,:3]=(206,224,222)
    Image.fromarray(q.clip(0,255).astype(np.uint8)).save(f)
def coast():
    """What only the Grey Coast has: the lighthouse, boats, a wreck, the bones of a whale, the house of the doves, nets, salt."""
    PALE=hx("3a3a50 62647a 8e92a0 b8bcc0 dcdcd6 f6f2e6")
    s=S(110,200); cx=55; t=(s.y-52)/(192-52); half=15+np.clip(t,0,1)*13; m=(s.y>=52)&(s.y<192)&(np.abs(s.x-cx)<half)   # the lighthouse
    stones(s,m,61,11,7,.62,ramp=PALE); s.n[m,0]+=((s.x-cx)/half)[m]; band=m&(((s.y-52)//28)%2==1); s.ramp(band,hx("3c1420 6a2030 94343a b85448 d07c60"),.62+(noise(200,110,4,3)-.5)*.5,.4); s.c[m]*=(1-np.clip((s.x-cx)/half,0,1)*.38)[m][:,None]
    door(s,cx,192,19,30,ajar=False); window(s,cx-5,118,8,11,lit=False); window(s,cx-5,78,8,11,lit=False)
    s.ramp(s.rect(cx-21,48,42,5),WOOD,.55,.3); s.ramp(s.rect(cx-12,24,24,24),hx("1c2436 32445a 54708a"),.55-(s.x-cx)*.02,.3)
    for x in(-12,-4,4,11): s.ramp(s.rect(cx+x,24,1,24),STONE,.3,0)
    s.ramp(s.rect(cx-21,40,42,1)|((s.y>40)&(s.y<48)&(np.abs(s.x-cx)<21)&((s.x-cx)%5==0)),STONE,.35,0); s.ramp((s.y>10)&(s.y<=24)&(np.abs(s.x-cx)<(s.y-8)*1.0),ROOF,.6-(s.x-cx)*.015,.3); s.ramp(s.rect(cx-1,4,2,8),STONE,.5,0)
    s.ramp(s.rect(cx-27,57,8,2),WOOD,.5,0); bell=(s.y>=60)&(s.y<71)&(np.abs(s.x-(cx-23.5))<2.5+(s.y-60)*.35); s.ramp(bell,hx("4a3018 8a5e28 c8963c f0cc70"),.75-(s.x-cx+23)*.05,.2)   # the fog bell
    s.outline(); s.bump(1.1); s.save("lighthouse"); lamp=s.rect(cx-10,27,20,18); s.ramp(lamp,hx("ffcf62 fff3b8 fffbe8"),.9-np.hypot(s.x-cx,s.y-36)*.06,.3); s.glow(lamp,(255,232,160)); s.save("lighthouse_lit")
    s=S(70,34); hull=(s.y>12+np.abs(s.x-34)**2*.006*-1+((np.abs(s.x-34)/34)**2)*-8+4)&(s.y<30-((s.x-34)/34)**4*14)&(np.abs(s.x-34)<33)   # a fishing boat on the sand
    s.ramp(hull,WOOD,.62-((s.y%5)==0)*.25-(s.y-14)*.01,.3); top=hull&~np.roll(hull,2,0); s.ramp(top,hx("2a4a5c 447488 78a8b0"),.7,.2); s.beam(34,16,34,2,2); s.outline(); s.bump(); s.save("boat")
    s=S(170,96); r=np.random.RandomState(4)   # the wreck: half a ship, lying on its side
    hull=(s.y>40+((s.x-10)/150.)**2*-26+noise(96,170,9,3)*12)&(s.y<88)&(s.x>8+(88-s.y)*.25)&(s.x<160-(88-s.y)*.1); hole=hull&(((s.x-96)/22)**2+((s.y-66)/15)**2+(noise(96,170,7,8)-.5)<.9); s.ramp(hull,WOOD,.55-((s.y+s.x*.06)%7<1)*.3+(noise(96,170,14,2)-.5)*.4,.4); s.ramp(hole,CHAR,.35,.3)
    for k in range(7): x=22+k*20; s.beam(x,60-k*3,x+8,26-k*2+r.randint(0,8),3.2,base=.45)
    s.beam(60,60,38,4,4); s.beam(32,20,62,12,2.4); s.outline(); s.bump(1.2); s.save("wreck")
    s=S(140,74); BONE=hx("5a5668 8c8a92 bcb8b0 e0dccc f8f4e4")   # what is left of a whale
    for k in range(7):
        x=34+k*14; h=52-abs(k-2)*6
        for i in range(14): u=i/13*math.pi*.62; X,Y=x+math.sin(u)*13,66-h*(i/13)**.8; s.ramp(np.hypot(s.x-X,s.y-Y)<2.6-.1*i,BONE,.85-i*.02-(s.x-X)*.08,.2)
    s.beam(28,66,132,68,5,BONE,.7); m=((s.x-17)/16)**2+((s.y-60)/10)**2<1; s.ramp(m,BONE,.8-(s.y-54)*.04,.3); s.ramp(((s.x-15)/3.2)**2+((s.y-58)/2.6)**2<1,CHAR,.2,0); s.outline(); s.bulge(3,.7); s.save("whale")
    s=S(74,112); cx=37; m=(s.y>46)&(s.y<106)&(np.abs(s.x-cx)<24); stones(s,m,33,10,6,.6,ramp=PALE); s.n[m,0]+=((s.x-cx)/24)[m]; s.c[m]*=(1-np.clip((s.x-cx)/24,0,1)*.35)[m][:,None]; door(s,cx,106,15,24,ajar=False)   # the house of the doves, with a new roof
    for y in(54,66):
        for x in(-16,-6,4,14): q=s.rect(cx+x-1,y,5,6); s.ramp(q,CHAR,.2,0); s.ramp(s.rect(cx+x-2,y+6,7,1),WOOD,.8,0)
    roof=(s.y>10)&(s.y<=48)&(np.abs(s.x-cx)<(s.y-6)*.78); shingles(s,roof,14,8,48,hx("3c1a20 6e2c2a a44834 cc6c44 e89c60 f8cc88"))
    for x,y in((18,38),(49,30),(30,50),(56,62)): s.ramp(s.rect(x,y,5,3)|s.rect(x+4,y-2,2,3),PALE,.95,0); s.ramp(s.rect(x+6,y-1,1,1),LEAF,.8,0)
    s.outline(); s.bump(); s.save("dovecote")
    s=S(64,44)   # nets that dry in the wind
    for x in(6,32,58): s.beam(x,42,x,6,2.6)
    s.beam(4,8,60,8,2); net=(s.y>8)&(s.y<30+4*np.sin(s.x*.24))&(s.x>6)&(s.x<58)&(((s.x+s.y)%4==0)|((s.x-s.y)%4==0)); s.ramp(net,hx("2c4a50 4c7474 7ca09a"),.65,.2)
    for x in range(10,58,8): s.ramp(s.rect(x,29+round(4*math.sin(x*.24)),3,3),hx("a8502a d8823c"),.7,0)
    s.outline(); s.save("nets")
    s=S(40,24); m=(s.y>22-(18*np.clip(1-np.abs(s.x-19)/19.,0,1)**.8))&(s.y<22); s.ramp(m,hx("7c8498 a8b0bc d0d4d8 eceef0 ffffff"),.85-(s.x-19)*.025-(noise(24,40,3,2)-.5)*.3,.4); s.outline(); s.bulge(4,.8); s.save("salt")
    s=S(18,34); s.beam(9,3,9,24,3.4,hx("1e202c 3a3f52 646b80 aeb6c4"),.6); s.ramp(np.hypot(s.x-8.5,(s.y-26)*.8)<5,hx("1e202c 3a3f52 646b80 aeb6c4"),.75-(s.x-8)*.06,.2); s.ramp((np.abs(np.hypot(s.x-8.5,s.y-4)-3)<1),STONE,.7,0); s.outline(); s.save("bell_tongue")
    q=np.array(Image.open(f"{ROOT}/art/ui/gear_icons.png").convert("RGBA")); new=np.concatenate([q[:20,20:40],q[:20,0:20],q[:20,60:80],q[:20,80:100]],1).astype(float)   # the Listener's coat, an oilskin hood, sea boots, a dove whistle
    for k,c in enumerate(((1.1,1.2,1.35),(2.0,1.55,.5),(.6,.85,1.1),(1.2,1.25,1.3))):
        z=new[:,k*20:k*20+20]; g=z[...,:3].mean(2,keepdims=True); z[...,:3]=np.clip(g*np.array(c)*1.1,0,255)
    Image.fromarray(new.astype(np.uint8)).save(f"{ROOT}/art/ui/gear_icons_7.png")
def karrow_ground():
    """The land in front of the castle of Karrow: 112 x 92 tiles. A lake in the north, and one bridge."""
    G,D,B,Q,P=(80,140,70),(160,115,75),(70,62,62),(60,110,160),(150,150,165); a=np.zeros((92,112,3),np.uint8); a[:]=G; Y,X=np.mgrid[0:92,0:112]
    def path(pts,w=3):
        for (x0,y0),(x1,y1) in zip(pts,pts[1:]):
            n=int(max(abs(x1-x0),abs(y1-y0)))*2+1
            for i in range(n+1): x,y=x0+(x1-x0)*i/n,y0+(y1-y0)*i/n; a[round(y-w/2):round(y+w/2),round(x-w/2):round(x+w/2)]=D
    def blob(c,x0,x1,y0,y1,p=2.6): a[np.abs((X-(x0+x1)/2)/((x1-x0)/2))**p+np.abs((Y-(y0+y1)/2)/((y1-y0)/2))**p<1]=c
    path([(22,78),(56.5,78),(56.5,40)],4); path([(30,77),(26,60),(20,48)],2); path([(56,62),(40,58)],2); path([(57,66),(74,60),(90,52)],2); path([(57,44),(72,45)],2); path([(57,78),(86,77)],2); path([(20,48),(9,44)],2)
    for p in((9,36,68,88),(11,29,42,54),(32,47,50,63),(83,100,44,58),(66,80,41,51),(76,98,68,86),(46,68,38,48),(4,13,39,48)): blob(D,*p)
    for p in((77,86,69,77),(88,97,76,85),(62,70,54,60),(44,51,66,71)): blob(B,*p,2.)
    south=36.5+1.2*np.sin(X*.19)+.8*np.sin(X*.43)+3.5*np.clip((np.abs(X-56)-22)/30,0,1); a[(Y<south)&(Y>=18)]=Q; a[:18]=P; a[17:40,52:61]=P
    Image.fromarray(a).save(f"{ROOT}/tools/art/karrow_ground.png"); ground("karrow",plan="karrow_ground",pebbles=.5)
def karrow():
    """The castle of Karrow: the wall, a tower, the gate shut and open, the keep behind it, the parapet of the bridge. And what stands in front of it."""
    DARK=hx("1c1c2c 2e3044 474a60 666b80 888c9a acaeb0"); IRON_=hx("1e202c 3a3f52 646b80 aeb6c4"); CR=hx("3a1026 64162c 961f30 c83a38"); SL=hx("161a2a 242c42 36425c 50607c 7888a0")
    def teeth(s,x0,x1,y,seed,w=12,gap=8,h=13):
        for x in range(x0,x1-w+1,w+gap): stones(s,s.rect(x,y-h,w,h+1),seed+x,9,6,.66,ramp=DARK); s.ramp(s.rect(x,y-h,w,2),DARK,.95,0)
    def slit(s,cx,y,h=14): s.ramp(s.rect(cx-3,y-2,7,h+4),DARK,.8,0); s.ramp(s.rect(cx-1,y,3,h),CHAR,.1,0)
    def flag(s,cx,y,h):
        m=(np.abs(s.x-cx)<9)&(s.y>=y)&(s.y<y+h-np.abs((s.x-cx)%9-4)*2); s.ramp(m,CR,.62+np.sin(s.x*.8)*.16-(s.y-y)/h*.35,.4); s.ramp(s.rect(cx-11,y-2,23,3),STRAW,.8,0)
        for row,t in enumerate(["#..#..#","#.###.#","#######","#######"]):
            for i,c in enumerate(t):
                if c=="#": s.ramp(s.rect(cx-3+i,y+12+row,1,1),LEAF,.93,0)
    s=S(160,124); stones(s,s.rect(0,16,160,108),201,16,10,.5,ramp=DARK); teeth(s,4,160,16,202); s.ramp(s.rect(0,16,160,3),DARK,.95,.2); s.ramp(s.rect(0,32,160,3),DARK,.85,.2); s.ramp(s.rect(0,35,160,4),DARK,.2,.2)   # the wall
    for x in(20,140): slit(s,x,56)
    flag(s,80,44,46); wet=(s.y>100)&(noise(124,160,10,5)+(s.y-100)/40>.72); s.ramp(wet,GRASS,.3+(noise(124,160,2,7)-.5)*.5,.4); s.outline(); s.bump(1.2); s.save("castle_wall")
    s=S(84,196); cx=42; m=(s.y>=70)&(np.abs(s.x-cx)<32); stones(s,m,211,14,10,.56,ramp=DARK); s.n[m,0]+=((s.x-cx)/32)[m]; top=(s.y>=52)&(s.y<74)&(np.abs(s.x-cx)<37); stones(s,top,212,12,8,.66,ramp=DARK); s.ramp(top&(s.y<55),DARK,.95,0); s.ramp(top&(s.y>70),DARK,.2,0)   # a tower
    sh=m|top; s.c[sh]*=(1-np.clip((s.x-cx)/36,0,1)*.4)[sh][:,None]; roof=(s.y>4)&(s.y<=52)&(np.abs(s.x-cx)<(s.y-2)*.78); shingles(s,roof,213,4,52,SL); s.c[roof&(s.x>cx)]*=.8
    for y in(92,136): slit(s,cx,y)
    window(s,cx-4,57,9,10,lit=True); s.outline(); s.bump(1.2); s.save("castle_tower")
    for name,is_open in(("castle_gate",False),("castle_gate_open",True)):
        s=S(208,206); cx=104
        for x in(34,174): m=(s.y>=44)&(np.abs(s.x-x)<30); stones(s,m,221+x,14,10,.58,ramp=DARK); s.n[m,0]+=((s.x-x)/30)[m]; s.c[m]*=(1-np.clip((s.x-x)/30,0,1)*.35)[m][:,None]
        stones(s,s.rect(60,62,88,144),222,16,10,.54,ramp=DARK); teeth(s,62,150,62,223); teeth(s,4,66,44,224,11,7); teeth(s,144,206,44,225,11,7)
        s.ramp(s.rect(3,44,62,3)|s.rect(143,44,62,3)|s.rect(62,62,84,3),DARK,.95,.2)
        arch=lambda r,g=0,yt=104: (np.abs(s.x-cx)<=r+g)&((s.y>=yt+r)|(np.hypot(s.x-cx,s.y-yt-r)<=r+g))
        s.ramp(arch(34,7),DARK,.85-.3*((np.floor(np.degrees(np.arctan2(s.y-138,s.x-cx))/12)%2)==0),.3,SOUTH); d=arch(34); s.ramp(d,CHAR,.3,.2)
        if is_open:
            far=arch(25,0,118); s.ramp(far,hx("2a1a20 6a3424 b86a30 f0b050 ffe090"),.25+(s.y-118)/110+(noise(206,208,9,4)-.5)*.2,.5); e=np.dstack([s.c.astype(np.uint8),np.full((s.h,s.w),150,np.uint8)]); s.e[far]=e[far]
            steps=far&(s.y>186)&(s.y%5==0); s.ramp(steps,CHAR,.5,0)
        bars=d&(s.y<(126 if is_open else 206)); s.ramp(bars&(((s.x-cx)%11<3)|((s.y-104)%13<3)),IRON_,.6-((s.x-cx)%11==2)*.3,0); s.ramp(bars&((s.x-cx)%11<3)&((s.y-104)%13<3),IRON_,.95,0)
        if is_open: s.e[bars&(((s.x-cx)%11<3)|((s.y-104)%13<3))]=0
        flag(s,34,80,56); flag(s,174,80,56); window(s,cx-5,76,11,14,lit=True); s.outline(); s.bump(1.3); s.save(name)
    s=S(380,230)   # the keep behind the wall. Its highest tower sees everything.
    for x,w,y,seed in((20,90,120,231),(270,90,112,232),(96,190,88,233)):
        m=s.rect(x,y,w,230-y); stones(s,m,seed,15,10,.4,ramp=DARK); teeth(s,x+3,x+w,y,seed+5)
        for k in range(x+18,x+w-14,26):
            for yy in range(y+22,206,38): window(s,k,yy,7,11,lit=(k*7+yy)%3!=0)
    for x,r,y in((66,24,70),(316,24,62),(190,27,54)):
        m=(s.y>=y)&(np.abs(s.x-x)<r); stones(s,m,240+x,12,9,.5,ramp=DARK); s.c[m]*=(1-np.clip((s.x-x)/r,0,1)*.4)[m][:,None]; h=52; roof=(s.y>y-h)&(s.y<=y)&(np.abs(s.x-x)<(s.y-y+h)*.56); shingles(s,roof,250+x,y-h,y,SL); s.c[roof&(s.x>x)]*=.8; window(s,x-4,y+12,9,13,lit=True)
    s.outline(); s.bump(1.1); s.save("castle_keep")
    s=S(18,62)   # the parapet of the bridge, from above and a bit from the south
    stones(s,s.rect(3,14,12,48),261,12,9,.55,ramp=DARK); s.ramp(s.rect(3,14,12,34),DARK,.82-((s.y%16)==0)*.4+(noise(62,18,4,3)-.5)*.3,.3); s.ramp(s.rect(1,2,16,14),DARK,.95-(s.y-2)*.012,.3); s.ramp(s.rect(1,16,16,8),DARK,.5,.3); s.outline(); s.bump(); s.save("bridge_rail")
    PALE=hx("23172a 3f2a30 614038 8a5c40 b48450 d8ac70")
    for name,cut in(("bolt_thrower",False),("bolt_thrower_cut",True)):   # a bow as large as a cart
        s=S(76,56)
        for x in(18,58): s.ramp((np.abs(np.hypot(s.x-x,s.y-44)-7)<1.7)|((np.hypot(s.x-x,s.y-44)<7)&((np.abs(s.x-x)<1)|(np.abs(s.y-44)<1))),PALE,.55,0)
        s.beam(10,42,66,42,5,ramp=PALE); s.beam(38,48,38,10,6,ramp=PALE,base=.6); s.beam(24,46,38,30,3,ramp=PALE); s.beam(52,46,38,30,3,ramp=PALE)
        if cut:
            for q in((38,18,10,30),(38,18,62,34)): s.beam(*q,3.6,ramp=IRON_)
            s.ramp(s.line(10,30,14,46,1.2)|s.line(62,34,58,49,1.2),STRAW,.8,0)
        else:
            for k in(-1,1):
                q=(38,14)
                for dx,dy in((12,1),(11,5),(8,9)): r=(q[0]+k*dx,q[1]+dy); s.beam(*q,*r,4,ramp=IRON_); q=r
                s.ramp(s.line(*q,38,36,1.2),STRAW,.9,0)
            s.beam(38,36,38,1,2,ramp=STONE,base=.7); s.ramp((s.y<8)&(np.abs(s.x-38)<s.y*.5),STONE,.9,0)
        s.outline(); s.bump(); s.save(name)
    s=S(46,50)   # a rack full of spears
    for k in range(5): x=7+k*8; s.beam(x,46,x+2,10,2,ramp=PALE,base=.6); s.ramp((np.abs(s.x-x-2)<=np.clip((s.y-2)*.5,0,2))&(s.y>2)&(s.y<12),STONE,.9,0)
    s.beam(2,24,44,24,3,ramp=PALE); s.beam(2,42,44,42,3,ramp=PALE); s.outline(); s.bump(); s.save("spear_rack")
    q=np.array(Image.open(f"{ROOT}/art/ui/gear_icons.png").convert("RGBA")); new=np.concatenate([q[:20,20:40],q[:20,0:20],q[:20,60:80],q[:20,80:100]],1).astype(float)   # the mail of the gatekeeper, a straw-coloured hood, marsh boots, a penny
    for k,c in enumerate(((1.35,1.4,1.5),(1.3,1.0,.7),(.75,1.0,.7),(1.9,1.2,.7))):
        z=new[:,k*20:k*20+20]; g=z[...,:3].mean(2,keepdims=True); z[...,:3]=np.clip(g*np.array(c)*1.1,0,255)
    Image.fromarray(new.astype(np.uint8)).save(f"{ROOT}/art/ui/gear_icons_8.png")
ROOMS=[(496,1440,288,176),(608,1376,64,64),(320,960,640,416),(608,880,64,80),(480,752,320,128),(64,1056,192,176),(256,1136,64,48),(1024,1056,192,176),(960,1136,64,48),(192,736,208,144),(400,800,80,48),(880,736,208,144),(800,800,80,48),(608,688,64,64),(560,160,160,528)]
def castle_inside():
    """Inside Karrow, one picture of 1280 x 1664: the way in, the great hall, the kitchen, the room of the names, the crossing, two small rooms, the long gallery."""
    DARK=hx("1c1c2c 2e3044 474a60 666b80 888c9a acaeb0"); RUG=hx("2a0c18 4c1420 7c1f2a a8323a d8a050")
    W,H=1280,1664; s=S(W,H); s.ramp(s.rect(0,0,W,H),CHAR,.02,0); fl=np.zeros((H,W),bool); rep=lambda q:np.tile(q,(H//96+1,W//128+1,1))[:H,:W]
    for r in ROOMS: fl|=s.rect(*r)
    face=np.zeros((H,W),bool)
    for k in range(1,63): face[:-k]|=fl[k:]
    face&=~fl; top=nd.binary_dilation(fl|face,np.ones((21,21)))&~fl&~face
    t=S(128,96); stones(t,t.rect(0,0,128,96),31,22,16,.42,(0,0,1.)); w=S(128,96); stones(w,w.rect(0,0,128,96),32,15,10,.5,ramp=DARK); d=S(128,96); stones(d,d.rect(0,0,128,96),33,12,9,.3,ramp=DARK)
    for m,q in((fl,t),(face,w),(top,d)): s.c[m]=rep(q.c)[m]; s.n[m]=rep(q.n)[m]; s.a|=m
    down=nd.distance_transform_cdt(~fl,"chessboard"); s.ramp(face&np.roll(fl,-5,0),DARK,.25,.2,SOUTH); edge=face&~np.roll(face,4,0)&~fl; s.ramp(edge,DARK,.9,.2)
    # the kitchen has plain tiles, the two small rooms have boards
    k=s.rect(64,1056,192,176); s.ramp(k,hx("4a3a38 7a5c4c a07c60 c09c7c"),.5+(((s.x//16+s.y//16)%2)-.5)*.28+(noise(H,W,5,3)-.5)*.25,.3); s.ramp(k&((s.x%16==0)|(s.y%16==0)),CHAR,.25,0)
    for r in((192,736,208,144),(880,736,208,144)): m=s.rect(*r); s.ramp(m,WOOD,.48+(noise(H,W,3,9)-.5)*.3-((s.y%9)==0)*.3-(((s.x+(s.y//9)*37)%58)==0)*.25,.3)
    def carpet(x,y,w,h):
        m=s.rect(x,y,w,h); s.ramp(m,RUG,.5+(noise(H,W,3,8,1)-.5)*.25,.3); s.ramp(m&((s.x<x+3)|(s.x>=x+w-3)),RUG,.95,0); s.ramp(m&((s.x==x+4)|(s.x==x+w-5)),RUG,.05,0); s.ramp(m&(np.abs((s.x-x-w/2+.5))+np.abs((s.y%32)-16)<5),RUG,.8,0)
    carpet(620,1040,40,576); carpet(620,690,40,270); carpet(600,170,80,518)
    def cloth(x,y,C,kind):   # what hangs on the walls
        q=s.rect(x-16,y,32,44-np.abs((0))); m=q&(s.y<y+44-np.abs((s.x-x)%16-8)); s.ramp(m,hx(C),.55+np.sin(s.x*.7)*.14-(s.y-y)*.006,.4); s.ramp(s.rect(x-19,y-2,38,3),STRAW,.8,0)
        if kind:
            for row,l in enumerate(["#..#..#","#.###.#","#######","#######"]):
                for i,c in enumerate(l):
                    if c=="#": s.ramp(s.rect(x-7+i*2,y+12+row*2,2,2),LEAF,.93,0)
    def picture(x,y,C,seed):   # a village that is gone
        s.ramp(s.rect(x-17,y,34,26),STRAW,.8,.2); q=s.rect(x-14,y+3,28,20); s.ramp(q,hx(C),.35+noise(H,W,7,seed)*.6,.5); s.ramp(q&(s.y>y+14),GRASS,.6,.4)
        for i in(-8,1,7): s.ramp(s.rect(x+i,y+11,5,5),PLAS,.8,0); s.ramp(s.rect(x+i-1,y+9,7,2),ROOF,.6,0)
        s.ramp(s.rect(x-5,y+29,10,3),STRAW,.9,0)
    def glass(x,y):
        q=(np.abs(s.x-x)<9)&(s.y>y+8)&(s.y<y+40)|(np.hypot(s.x-x,s.y-y-9)<9); s.ramp(nd.binary_dilation(q,np.ones((5,5))),DARK,.85,.2); s.ramp(q,hx("2a4a7a 5a86b4 a0c4dc e8f0e8"),.5+((s.x-x)*.02+(y-s.y)*.008),.4); s.ramp(q&(((s.x-x)==0)|((s.y-y)%11==0)),DARK,.1,0); s.glow(q&((s.x-x)!=0)&((s.y-y)%11!=0),(150,190,220),120)
    CR="3a1026 64162c 961f30 c83a38"
    for x in(360,500,780,920): cloth(x,906,CR,1)
    for x in(430,850): glass(x,904)
    for x in(520,760): cloth(x,1386,CR,1)
    for i,x in enumerate((504,552,728,776)): picture(x,704,("3a5a8a 6a92b8 b0cce0","6a4a5a b07a6a e8b890","38506a 6a8890 a8c0b0","5a4a7a 9a80a8 e0b8c0")[i],60+i)
    for x in(592,688): cloth(x,106,CR,1)
    arch=(np.abs(s.x-640)<15)&(s.y>116)&(s.y<160)|(np.hypot(s.x-640,s.y-117)<15); s.ramp(nd.binary_dilation(arch,np.ones((9,9)))&(s.y<160),DARK,.85,.3); s.ramp(arch,CHAR,.15,.2); s.ramp(arch&(s.y>128)&((s.y-128)%7<3),DARK,.35+(s.y-128)*.012,.2)   # the stairs to the tower
    for x in(224,336): glass(x,682)
    for x in(930,1040): glass(x,682)
    gate=s.rect(604,1604,72,12); s.ramp(gate,hx("ffe8b0 fff6dc"),.5,.5)   # the daylight of the gate
    for x0,y0,w,h in ROOMS: m=s.rect(x0,y0,w,6)&np.roll(face,1,0)|s.rect(x0,y0,w,5)&np.roll(face,4,0); s.c[m&fl]*=.6
    s.bump(1.2); s.save("castle","ground"); Image.fromarray((fl[::16,::16]*255).astype(np.uint8)).save(f"{ROOT}/tools/art/castle_floor.png")
def castle_tower_top():
    """The top of the highest tower, 640 x 480. Far below: the lake, the bridge and the land of chapter 4, part 1. And a second picture: what comes over the hills."""
    DARK=hx("1c1c2c 2e3044 474a60 666b80 888c9a acaeb0"); W,H=640,480; s=S(W,H); s.a[:]=True
    far=Image.open(f"{ROOT}/art/ground/karrow.png").convert("RGB").crop((0,300,1792,1472)).transpose(Image.FLIP_TOP_BOTTOM).resize((W,300),Image.BOX); f=np.array(far).astype(float); haze=np.array((120,138,168.)); k=np.clip(1-np.arange(300)/300,0,1)[:,None,None]*.55+.12; s.c[:300]=f*(1-k)*.8+haze*k
    for x,y in np.random.RandomState(3).randint((0,0),(W,190),(520,2)):   # woods, as small as moss
        if noise_at(x*3,y*5)>.48 and s.c[y,x,1]>s.c[y,x,2]: s.c[y-1:y+1,x:x+3]=s.c[y-1:y+1,x:x+3]*.55+haze*.12
    low=s.rect(0,300,W,180); s.ramp(low,hx("161a2a 20263a 2c344c"),.5+(noise(H,W,9,4)-.5)*.5,.4); m=(s.y>286)&(s.y<300); s.ramp(m,DARK,.55,.3); s.ramp(m&(s.x%12<7)&(s.y<291),DARK,.75,.2)
    for x,w,y in((60,70,330),(560,80,322),(150,46,370),(480,50,380)):   # roofs of the castle
        r=(s.y>y)&(np.abs(s.x-x)<np.minimum((s.y-y)*.8,w/2)); s.ramp(r,hx("161a2a 242c42 36425c 50607c"),.55-(s.x-x)*.006-((s.y%5)==0)*.2,.3)
    cx,cy=320,236; wall=(np.abs(s.x-cx)<216)&(s.y>cy); q=S(128,96); stones(q,q.rect(0,0,128,96),51,14,10,.45,ramp=DARK); rep=lambda z:np.tile(z,(H//96+1,W//128+1,1))[:H,:W]; s.c[wall]=(rep(q.c)*(1-np.abs(s.x-cx)/216*.5)[...,None]*np.clip(1.25-(s.y-cy-60)/210,.25,1)[...,None])[wall]
    e=lambda a,b:((s.x-cx)/a)**2+((s.y-cy)/b)**2; rim=e(216,146)<1; s.ramp(rim,DARK,.72+(noise(H,W,5,6)-.5)*.3,.3); ang=np.arctan2((s.y-cy)/146,(s.x-cx)/216); teeth=rim&(e(204,135)>1)&((np.degrees(ang)%15)<9); s.ramp(teeth,DARK,.97,.2); s.ramp(np.roll(teeth,7,0)&~teeth&rim,DARK,.35,.2)
    fl=e(198,128)<1; t=S(128,96); stones(t,t.rect(0,0,128,96),31,20,14,.5,(0,0,1.)); s.c[fl]=rep(t.c)[fl]; s.n[fl]=rep(t.n)[fl]; s.c[fl&(e(190,121)>1)]*=.72
    for a in(.93,.5): m=fl&(np.abs(np.sqrt(e(198,128))-a+.06)<.008); s.ramp(m,DARK,.25,0)
    for i in range(8): b=i*math.pi/4; m=fl&(e(198,128)<.19)&(np.abs((s.x-cx)*math.sin(b)-(s.y-cy)*1.5*math.cos(b))<2.4-np.hypot(s.x-cx,(s.y-cy)*1.5)*.022); s.ramp(m,DARK,.18,.2)
    h=s.rect(302,326,36,24); s.ramp(h,CHAR,.15,.2); s.ramp(h&((s.y-326)%6<3),DARK,.5-(s.y-326)*-.01,.2); s.ramp((s.rect(299,323,42,30)&~h),WOOD,.55,.3)   # the stairs
    s.bump(1.1); s.save("castle_tower","ground"); ok=fl&(e(190,120)<1); Image.fromarray((ok[4::8,4::8]*255).astype(np.uint8)).save(f"{ROOT}/tools/art/castle_tower_floor.png")
    a=S(W,H); r=np.random.RandomState(9)
    for row in range(13):
        for x in range(4,W-4,2):
            y=34+row*11+10*math.sin(x*.011+row)+6*math.sin(x*.033); gap=abs(x-320)<26+row*10
            if (x//34+row)%3==0 or gap: continue
            a.ramp(a.rect(x,int(y),1,3),RED_FAR,r.uniform(.3,1),0)
            if x%34==8: a.ramp(a.rect(x,int(y)-6,1,7),CHAR,.3,0); a.ramp(a.rect(x+1,int(y)-6,4,3),RED_FAR,.95,0)
    for x,y in((70,60),(188,92),(470,74),(580,40)):
        a.ramp(a.rect(x,y,3,3),hx("ffcf62 fff3b8"),.8,0); a.glow(a.rect(x,y,3,3),(255,190,100))
    a.a&=~rim; a.e[rim]=0; a.save("castle_army","ground")
RED_FAR=hx("5a1824 8c2833 b83a40 d8585a")
def castle_things():
    """What stands inside Karrow: the tables of the feast, candles, pillars, a hearth, drawers full of names, small beds, a target, and the people who work there."""
    DARK=hx("1c1c2c 2e3044 474a60 666b80 888c9a acaeb0"); BLUE=hx("122a48 1e4270 2f5a9c 5a8acc"); CLOTH=hx("4c4658 787084 a09aa4 bcb4b4"); FL=hx("ffb040 ffe08a fff8d8"); r=np.random.RandomState(6)
    def candle(s,x,y,h=5): s.ramp(s.rect(x,y-h,2,h),CLOTH,.95,0); q=s.rect(x,y-h-3,2,3); s.ramp(q,FL,.7,0); s.glow(q,(255,214,130))
    def chair(s,x,y,coat,back=False):
        s.ramp(s.rect(x,y-14,10,15),WOOD,.5,.3); s.ramp(s.rect(x,y-14,10,2),WOOD,.85,0); s.ramp(s.rect(x+1,y+1,2,4)|s.rect(x+7,y+1,2,4),WOOD,.3,0)
        if coat: s.ramp(s.rect(x-1,y-13,12,12),BLUE,.62-(s.x-x)*.03+np.sin(s.x*1.4)*.1,.3); s.ramp(s.rect(x+4,y-10,2,2),CLOTH,.95,0)
    for name,dead in(("feast_table",(1,1,0,1,1,1,1,1,0,1)),("feast_table_b",(1,0,1,1,1,1,1,1,1,1))):   # coats hang over the chairs of those who died
        s=S(86,284)
        for i in range(10): chair(s,3,24+i*26,dead[i])
        for i in range(10): chair(s,73,24+i*26,dead[9-i])
        top=s.rect(16,12,54,254); s.ramp(top,CLOTH,.82+(noise(284,86,6,2)-.5)*.2-((s.x<18)|(s.x>67))*.25,.3); s.ramp(s.rect(16,266,54,9),CLOTH,.42+np.sin(s.x*.9)*.14,.3,SOUTH); s.ramp(s.rect(18,275,4,6)|s.rect(64,275,4,6),WOOD,.35,0); s.ramp(s.rect(38,12,10,263),hx("3a1026 7c1f2a b83a38"),.6,.3)
        for i in range(10):
            for x in(23,62): y=24+i*26; s.ramp(((s.x-x)/4.5)**2+((s.y-y)/3.2)**2<1,STONE,.95-(s.y-y)*.05,0); s.ramp(((s.x-x)/2.5)**2+((s.y-y)/1.6)**2<1,STONE,.7,0); s.ramp(s.rect(x+(6 if x<40 else -7),y-3,2,4),STRAW,.85,0)
            candle(s,42,20+i*26)
            if i%3==1: s.ramp(((s.x-43)/9.)**2+((s.y-34-i*26)/5)**2<1,hx("5a2c1c 94502c c8844a e8b878"),.8-(s.y-29-i*26)*.06,.3)
        s.outline(); s.bump(); s.save(name)
    s=S(190,74)   # the high table. Two places are laid.
    s.ramp(s.rect(70,2,24,40),hx("3a1026 64162c 961f30 c83a38"),.6-(s.x-82)*.01,.3); s.ramp((s.rect(67,0,30,3)|s.rect(67,0,3,42)|s.rect(94,0,3,42)),STRAW,.8,.2); s.ramp(s.rect(78,7,8,4),LEAF,.93,0); chair(s,108,38,0)
    s.ramp(s.rect(6,36,178,20),CLOTH,.84+(noise(74,190,6,2)-.5)*.2,.3); s.ramp(s.rect(6,56,178,10),CLOTH,.42+np.sin(s.x*.9)*.14,.3,SOUTH); s.ramp(s.rect(10,66,5,6)|s.rect(175,66,5,6),WOOD,.35,0)
    for x in(82,113): s.ramp(((s.x-x)/7)**2+((s.y-47)/4)**2<1,STRAW,.95-(s.y-47)*.06,0); s.ramp(((s.x-x)/4)**2+((s.y-47)/2)**2<1,STRAW,.6,0)
    for x in(14,30,46,62,128,144,160,174): candle(s,x,46+(x//16%2)*4,6)
    s.ramp(((s.x-97)/10)**2+((s.y-41)/4)**2<1,hx("5a2c1c 94502c c8844a e8b878"),.8-(s.y-38)*.08,.3); s.outline(); s.bump(); s.save("high_table")
    s=S(30,66); s.beam(15,62,15,18,3,IRON_C); s.ramp(s.rect(7,60,17,3),IRON_C,.6,.2)   # a tall stand with candles
    for x,y in((4,20),(10,15),(15,13),(20,15),(25,20)): s.ramp(s.line(15,26,x+.5,y,1.6),IRON_C,.6,0); candle(s,x-(x>14),y,5)
    s.outline(); s.bump(); s.save("candle_stand")
    s=S(38,104); m=s.rect(8,12,22,80); stones(s,m,81,12,10,.62,ramp=DARK); s.n[m,0]+=((s.x-19)/11)[m]; s.c[m]*=(1-np.clip((s.x-19)/11,0,1)*.4)[m][:,None]; stones(s,s.rect(3,2,32,11)|s.rect(3,90,32,12),82,16,6,.78,ramp=DARK); s.ramp(s.rect(3,2,32,2)|s.rect(3,90,32,2),DARK,.98,0); s.outline(); s.bump(1.1); s.save("stone_pillar")
    s=S(38,46); m=s.rect(8,8,22,28)&(s.y>12+np.sin(s.x*.5)*3+(s.x-19)*.2); stones(s,m,84,12,10,.62,ramp=DARK); s.n[m,0]+=((s.x-19)/11)[m]; s.c[m]*=(1-np.clip((s.x-19)/11,0,1)*.4)[m][:,None]; s.ramp(m&~np.roll(m,3,0),DARK,.95,.2); stones(s,s.rect(3,32,32,12),82,16,6,.78,ramp=DARK); s.ramp(s.rect(3,32,32,2),DARK,.98,0); s.outline(); s.bump(1.1); s.save("broken_pillar")
    s=S(84,78); stones(s,s.rect(4,4,76,70),83,13,9,.5); s.ramp(s.rect(1,2,82,5),STONE,.9,.2); hole=(np.abs(s.x-42)<26)&(s.y>30)&(s.y<74); s.ramp(hole,CHAR,.1,.2); fire=hole&(s.y>70-22*np.clip(1-np.abs(s.x-42)/20.,0,1)*(.6+noise(78,84,4,3)*.8)); s.ramp(fire,hx("a83020 e8642a ffb040 ffe08a"),.3+(74-s.y)*.03,.5); s.glow(fire,(255,170,80)); s.ramp((np.hypot(s.x-42,(s.y-48)*1.2)<10)&(s.y>43),CHAR,.5-(s.x-42)*.03,.2); s.ramp(s.rect(41,30,2,14)|s.rect(32,42,21,2),IRON_C,.5,0); s.outline(); s.bump(); s.save("kitchen_hearth")
    s=S(92,78); s.ramp(s.rect(2,2,88,72),WOOD,.35,.3)   # drawers, each with a small label
    for j in range(7):
        for i in range(8): q=s.rect(5+i*10+(i>3)*2,6+j*9+(j>3),9,8); s.ramp(q,WOOD,.62+r.uniform(-.12,.12)-(s.y-6-j*9)*.02,.2); s.ramp(s.rect(7+i*10+(i>3)*2,8+j*9+(j>3),5,2),PLAS if r.rand()>.25 else hx("7a1c2c a83038"),.9,0)
    s.ramp(s.rect(0,0,92,3),WOOD,.9,.2); s.outline(); s.bump(); s.save("name_drawers")
    s=S(28,44); s.ramp(s.rect(3,4,22,8),WOOD,.6,.2); s.ramp(s.rect(4,10,20,26),hx("3c3a48 5c5a6a 84828e a8a6ac"),.6+(noise(44,28,4,5)-.5)*.3,.4); s.ramp(s.rect(7,9,14,6),CLOTH,.9,.2); s.ramp(s.rect(3,36,22,4),WOOD,.4,.2); s.outline(); s.bump(); s.save("small_bed")
    s=S(38,52); s.beam(8,50,15,10,2.4); s.beam(30,50,23,10,2.4); d=np.hypot(s.x-19,s.y-20)   # a target, and every arrow in the same hole
    for R,C,v in((16,STRAW,.7),(12,CLOTH,.9),(8,hx("7a1c2c a83038 d05048"),.7),(4,STRAW,.95)): s.ramp(d<R,C,v-(s.x-19)*.01,.3)
    for a in range(7): s.ramp(s.line(19,20,26+a*.9,11+a*1.6,1),WOOD,.8,0); s.ramp(s.rect(round(25+a*.9),round(10+a*1.6),3,2),CLOTH,.5,0)
    s.outline(); s.bump(); s.save("target")
    s=S(66,80)   # iron bars that fall from the wall
    for x in range(3,64,10): s.beam(x,2,x,76,3,IRON_C)
    for y in(14,34,54): s.beam(2,y,64,y,3,IRON_C)
    s.outline(); s.bump(); s.save("iron_bars")
    s=S(76,40); s.ramp(s.rect(3,8,70,16),WOOD,.75-((s.y%5)==0)*.15,.3,(0,-.1,1)); s.ramp(s.rect(3,24,70,6),WOOD,.35,.3,SOUTH); s.ramp(s.rect(5,30,4,8)|s.rect(67,30,4,8),WOOD,.35,0)
    for x,c in((14,"a83020 d8583a f09068"),(22,"3a5a2a 6a9440 a8c868"),(30,"c8a040 f0d880 fff0b0")): s.ramp(np.hypot(s.x-x,s.y-13)<3.6,hx(c),.8-(s.x-x)*.06,.2)
    s.ramp(((s.x-52)/12)**2+((s.y-14)/5)**2<1,STONE,.95-(s.y-14)*.04,.2); s.ramp(((s.x-52)/8)**2+((s.y-13)/3.6)**2<1,hx("5a2c1c 94502c c8844a e8b878"),.8,.3); s.outline(); s.bump(); s.save("kitchen_table")
    face="\n".join(l if i<7 else l.replace("b","f") for i,l in enumerate(FRONT.split("\n"))); sk="...kllLLLLllk...\n..kllLLmLLLllk..\n..kllLLmLLLllk..\n..kllLmLLLLllk..\n..kkkkkkkkkkkk.."
    def two(name,body,legs,p): sheet(name,[[person(body,legs,i,p) for i in(0,1)]],16,24)
    two("cook",face,sk,dict(PAL,h=("8c8890","b0a8a8"),H=("b8b4b8","d8d0cc"),i=("e0dcdc","f4f0ec"),b="b8b4b8",l="a8a09c",L="d8d0c8",m="f4f0ec",s="5a4a48",G="a8a09c",g="a8a09c"))
    two("clerk",FRONT,L_F[0],dict(PAL,h=("a8a4ac","2a2430"),H=("ccc8cc","3e3646"),i=("ece8e8","5a5064"),b="dcd8d8",l="1e1a24",L="322c3a",m="463e50",G="8a3038",g="8a3038"))
    q=np.array(Image.open(f"{ROOT}/art/ui/gear_icons.png").convert("RGBA")); new=np.concatenate([q[:20,20:40],q[:20,0:20],q[:20,60:80],q[:20,80:100]],1).astype(float)   # a feathered coat, a hood, silent shoes, a stub of candle on a cord
    for k,c in enumerate(((.75,.8,.95),(.65,.9,1.5),(1.5,1.4,1.3),(2.0,1.7,.8))):
        z=new[:,k*20:k*20+20]; g=z[...,:3].mean(2,keepdims=True); z[...,:3]=np.clip(g*np.array(c)*1.1,0,255)
    Image.fromarray(new.astype(np.uint8)).save(f"{ROOT}/art/ui/gear_icons_9.png")
IRON_C=hx("1e202c 3a3f52 646b80 aeb6c4")
YARD=[(96,176,768,640),(432,816,96,112),(432,928,96,288)]
def castle_yard():
    """The yard of Karrow, one picture of 960 x 1216: the front of the castle with its door, the yard, the gate and the first part of the bridge. And the fountain."""
    DARK=hx("1c1c2c 2e3044 474a60 666b80 888c9a acaeb0"); RUG=hx("2a0c18 4c1420 7c1f2a a8323a d8a050")
    W,H=960,1216; s=S(W,H); s.a[:]=True; fl=np.zeros((H,W),bool); rep=lambda q:np.tile(q,(H//96+1,W//128+1,1))[:H,:W]
    for r in YARD: fl|=s.rect(*r)
    t=S(128,96); stones(t,t.rect(0,0,128,96),71,26,18,.46,(0,0,1.)); w=S(128,96); stones(w,w.rect(0,0,128,96),32,15,10,.5,ramp=DARK); d=S(128,96); stones(d,d.rect(0,0,128,96),33,12,9,.34,ramp=DARK)
    water=s.rect(0,928,W,288); s.ramp(water,WATER,.3+(noise(H,W,11,21)-.5)*.35+.06*np.sin(s.y*.6+noise(H,W,30,4)*9),.4)
    wall=s.rect(0,0,W,928)&~fl; s.c[wall]=rep(d.c)[wall]; s.n[wall]=rep(d.n)[wall]; roof=wall&((s.x<64)|(s.x>=W-64)); s.ramp(roof,hx("161a2a 242c42 36425c 50607c"),.45-((s.y%7)==0)*.2+(noise(H,W,5,8)-.5)*.2,.3)
    for x0 in(64,W-96): m=s.rect(x0,176,32,640); s.c[m]=rep(d.c)[m]*1.12; s.ramp(m&((s.y%22)<11)&((s.x<x0+7) if x0<400 else (s.x>=x0+25)),DARK,.85,.2)
    front=s.rect(64,0,W-128,176); s.c[front]=rep(w.c)[front]; s.n[front]=rep(w.n)[front]; s.c[front]*=np.clip(.62+s.y/320,0,1)[front][:,None]
    s.ramp(s.rect(64,62,W-128,5),DARK,.9,.2); s.ramp(s.rect(64,67,W-128,3),DARK,.15,0)
    def glass(x,y):
        q=(np.abs(s.x-x)<11)&(s.y>y+10)&(s.y<y+52)|(np.hypot(s.x-x,s.y-y-11)<11); s.ramp(nd.binary_dilation(q,np.ones((5,5))),DARK,.85,.2); s.ramp(q,hx("7c3a1c c8742c ffb858 ffe8b0"),.5+((s.x-x)*.02+(y-s.y)*.006),.4); s.ramp(q&(((s.x-x)==0)|((s.y-y)%12==0)),DARK,.1,0); s.glow(q&((s.x-x)!=0)&((s.y-y)%12!=0),(255,170,80),170)
    for x in(150,250,350,610,710,810): glass(x,84)
    for x in(150,250,350,480,610,710,810): glass(x,2)
    def cloth(x,y): m=s.rect(x-15,y,30,64)&(s.y<y+64-np.abs((s.x-x)%16-8)); s.ramp(m,hx("3a1026 64162c 961f30 c83a38"),.55+np.sin(s.x*.7)*.14-(s.y-y)*.005,.4); s.ramp(s.rect(x-18,y-2,36,3),STRAW,.8,0); [s.ramp(s.rect(x-7+i*2,y+18+row*2,2,2),LEAF,.93,0) for row,l in enumerate(["#..#..#","#.###.#","#######","#######"]) for i,c in enumerate(l) if c=="#"]
    for x in(300,660): cloth(x,82)
    door=(np.abs(s.x-480)<30)&(s.y>100)&(s.y<176)|(np.hypot(s.x-480,s.y-101)<30); s.ramp(nd.binary_dilation(door,np.ones((15,15)))&(s.y<176),DARK,.88,.3); s.ramp(door,hx("7c3a1c c8742c ffb858 ffe8b0"),.25+(s.y-70)*.006,.4); s.glow(door,(255,170,80),120)
    for a,x0 in((-1,436),(1,508)): m=s.rect(x0,92,16,84); s.ramp(m,WOOD,.45-((s.x-x0)%5==0)*.2,.3); s.ramp(m&((np.abs(s.y-108)<2)|(np.abs(s.y-150)<2)),IRON_C,.6,0)   # the door stands open
    face=fl&(s.y<816); s.c[fl]=rep(t.c)[fl]; s.n[fl]=rep(t.n)[fl]
    for k in range(4): m=s.rect(436-k*9,176+k*7,88+k*18,7); s.ramp(m,STONE,.92-k*.09-(s.y-176-k*7)*.07,.25)   # the steps
    m=s.rect(456,176,48,196)&(s.y<372-np.abs((s.x-456)%16-8)); s.ramp(m,RUG,.5+(noise(H,W,3,8,1)-.5)*.3-((s.y<204)&((s.y-176)%7>4))*.25,.3); s.ramp(m&((s.x<459)|(s.x>=501)),RUG,.95,0)
    r=np.hypot((s.x-480),(s.y-500)*1.25)
    for a,b,v in((150,156,.3),(142,145,.8),(96,100,.3)): s.ramp(face&(r>a)&(r<b),STONE,v,.3)
    for i in range(7): q=i*2*math.pi/7-math.pi/2; X,Y=s.x-480,(s.y-500)*1.25; u=X*math.cos(q)+Y*math.sin(q); v=-X*math.sin(q)+Y*math.cos(q); s.ramp(face&(u>100)&(u<142)&(np.abs(v)<(142-u)*.28),DARK,.3+.25*(v>0),.3)   # a star with seven points
    g=noise(H,W,26,77); s.c[fl]*=np.clip(1.06-np.clip(g-.55,0,1)*1.3,.55,1.1)[fl][:,None]
    for x,y,R in((220,420,34),(700,300,28),(600,700,36),(330,660,26),(480,1010,30),(250,250,22)): q=np.hypot(s.x-x,(s.y-y)*1.3)/R+(noise(H,W,6,int(x))-.5)*.8; m=fl&(q<1); s.c[m]*=np.clip(.35+q*.6,0,1)[m][:,None]
    for m in(s.rect(96,176,768,7)&~s.rect(432,176,96,7),s.rect(96,176,6,640),s.rect(858,176,6,640)): s.c[m&fl]*=.6
    gw=s.rect(384,816,48,100)|s.rect(528,816,48,100); s.c[gw]=rep(w.c)[gw]*.9; s.ramp(gw&(s.y<826)&((s.x%16)<9),DARK,.95,.2)
    for x0 in(420,528): m=s.rect(x0,928,12,288); s.c[m]=rep(w.c)[m]*1.35; s.n[m]=rep(w.n)[m]; s.ramp(m&((s.y%24)<4),DARK,.95,0)
    s.ramp(s.rect(408,928,12,288)|s.rect(540,928,12,288),hx("10121e 1c2030"),.4,.3)
    s.bump(1.1); s.save("castle_yard","ground"); Image.fromarray((fl[::16,::16]*255).astype(np.uint8)).save(f"{ROOT}/tools/art/castle_yard_floor.png")
    s=S(104,92); e=lambda a,b,cy:((s.x-52)/a)**2+((s.y-cy)/b)**2   # the fountain
    body=(e(48,24,62)<1)|(s.rect(4,50,96,14)&(np.abs(s.x-52)<48)); stones(s,body,91,13,8,.55); s.n[body,0]+=((s.x-52)/48)[body]; s.ramp(e(48,24,48)<1,STONE,.9,.3); s.ramp(e(41,19,48)<1,WATER,.45+(noise(92,104,5,3)-.5)*.5,.4); s.ramp((e(41,19,48)<1)&(e(41,19,51)>1),STONE,.25,.2)
    m=s.rect(46,18,13,34); stones(s,m,92,8,7,.7); s.ramp(e(18,7,22)<1,STONE,.92,.2); s.ramp(e(14,5,21)<1,WATER,.7,.3); s.ramp(s.rect(49,4,7,15),STONE,.8-(s.x-52)*.05,.3); s.ramp(np.hypot(s.x-52,s.y-5)<4,STONE,.95-(s.x-52)*.06,.2)
    for k in(-1,1):
        for i in range(24): x,y=52+k*(15+i*.35),22+i*1.1; q=s.rect(round(x),round(y),1,2); s.ramp(q,WATER,.85,.3)
    s.outline(); s.bump(); s.save("fountain")
def fenwood_ground():
    """The Fenwood: 128 x 92 tiles. A river, ponds, the road from the meadows, the mill and the quarry."""
    G,D,Q=(80,140,70),(160,115,75),(60,110,160); a=np.zeros((92,128,3),np.uint8); a[:]=G; Y,X=np.mgrid[0:92,0:128]
    def path(pts,w=3):
        for (x0,y0),(x1,y1) in zip(pts,pts[1:]):
            n=int(max(abs(x1-x0),abs(y1-y0)))*2+1
            for i in range(n+1): x,y=x0+(x1-x0)*i/n,y0+(y1-y0)*i/n; a[round(y-w/2):round(y+w/2),round(x-w/2):round(x+w/2)]=D
    def blob(c,x0,x1,y0,y1,p=2.6): a[np.abs((X-(x0+x1)/2)/((x1-x0)/2))**p+np.abs((Y-(y0+y1)/2)/((y1-y0)/2))**p<1]=c
    for p in((8,16,54,60),(30,40,60,68),(66,76,10,18),(86,97,60,68),(64,71,68,82),(88,95,72,86),(14,22,32,38),(74,86,26,34),(108,120,50,57),(56,62,8,13)): blob(Q,*p,2.)
    path([(0,46),(54,46),(62,44),(80,50),(96,46),(104,38)]); path([(62,44),(62,36)]); path([(26,46),(26,58),(22,70)],2); path([(24,46),(27,30),(22,20)],2); path([(80,50),(79,62),(79,74)],2); path([(92,48),(104,60),(112,70)],2)
    blob(D,53,71,26,39); blob(D,93,126,15,39,3.4); blob(D,14,31,67,78); blob(D,15,30,13,22); blob(D,72,87,70,83); blob(D,105,119,65,75)
    for y in range(92): x=44+round(1.6*math.sin(y*.16)*(abs(y-30)>9)); a[y,x:x+7]=Q
    Image.fromarray(a).save(f"{ROOT}/tools/art/fenwood_ground.png"); ground("fenwood",plan="fenwood_ground",pebbles=.05,more=2)
def blue(name,new):
    """A picture of the king's army in the blue of the Northstar."""
    for e in("","_n","_e"):
        p=f"{OUT}/{name}{e}.png"
        if not os.path.exists(p): continue
        q=np.array(Image.open(p).convert("RGBA")).astype(float)
        if e=="": m=(q[...,0]>q[...,1]*1.9)&(q[...,0]>q[...,2]*1.5)&(q[...,0]>70); r=q[...,0].copy(); q[m]=np.stack([r*.3,r*.58,np.minimum(r*1.08,255),q[...,3]],2)[m]
        Image.fromarray(q.astype(np.uint8)).save(f"{OUT}/{new}{e}.png")
def meadows():
    """Things for the Long Meadows: standing stones, a signpost, the covered wagon, the table with the map, a barrier."""
    for k,(w,h,lean) in enumerate(((26,58,.06),(24,46,-.08),(28,36,.03))):
        s=S(w,h); u=(s.x-w/2+.5)-(s.y-h)*-lean; half=w*.3+np.sin(s.y*.35+k)*1.2-np.clip(9-s.y,0,9)*.7; m=(np.abs(u)<half)&(s.y>3)&(s.y<h-2); g=noise(h,w,7,k,2)
        s.ramp(m,STONE,.62-u*.035+(g-.5)*.5,.3,np.dstack([u/half,s.x*0,s.x*0+.7])); s.ramp(m&(s.y>h-12)&(g>.5),GRASS,.45,.4)
        for y,t in((16,0),(23,1),(30,2)):
            if y<h-14: q=(s.rect(w//2-2,y,4,1)|s.rect(w//2-2+t,y,1,5)|s.rect(w//2+1-t,y+2,2,1))&m; s.ramp(q,SPECTRE,.75,0); s.glow(q,(70,225,130),210)
        s.outline(); s.bump(.6); s.save(f"stone{k+1}")
    s=S(40,42); s.beam(19,40,19,6,3.4)
    for x,y,d in((21,9,1),(17,16,-1),(21,23,1)): q=s.rect(x if d>0 else x-15,y,15,5)|(s.rect(x+15 if d>0 else x-17,y+1,2,3)); s.ramp(q,WOOD,.78-((s.y-y)>3)*.25,.2); s.ramp(s.rect(x+3 if d>0 else x-12,y+2,8,1),WOOD,.1,0)
    s.outline(); s.bump(); s.save("signpost")
    s=S(84,62); CL=hx("4a4048 7c6c68 b09c88 dccdb0 f4ead0"); X,Y=s.x-41.5,s.y-25
    s.ramp(s.rect(8,36,68,11),WOOD,.55-((s.y%4)==0)*.2,.3,SOUTH); m=(np.abs(X)<33)&(Y<12)&(Y>-22*np.sqrt(np.clip(1-(X/36)**2,0,1))); s.ramp(m,CL,.75-Y*.018-X*.004-((s.x%11)<1)*.25,.35,np.dstack([X/50,Y/22-.2,s.x*0+.7]))
    s.ramp(s.rect(37,14,9,20)&m,hx("5a1824 9c2833 cc4a46"),.6,.2)
    for cx in(20,64):
        r=np.hypot(s.x-cx,s.y-48); s.ramp((r<10)&(r>7),WOOD,.5-(s.y-48)*.03,.2); s.ramp((r<7)&((np.abs(s.x-cx)<1)|(np.abs(s.y-48)<1)|(r<2.4)),WOOD,.7,0)
    s.outline(); s.bump(.6); s.save("wagon")
    s=S(56,36); s.ramp(s.rect(3,10,50,14),WOOD,.72-((s.y%5)==0)*.15,.3,(0,-.1,1)); s.ramp(s.rect(3,24,50,5),WOOD,.35,.3,SOUTH)
    for x in(5,47): s.ramp(s.rect(x,29,4,6),WOOD,.35,0)
    s.ramp(s.rect(10,8,32,13),PLAS,.78-((s.x+s.y)%9==0)*.1,.2)
    for q,c in((s.line(12,17,24,12,1.5),DIRT),(s.line(24,12,40,15,1.5),DIRT),(s.rect(20,9,2,11),WATER),(s.rect(33,10,2,2),hx("c23a38 e25a50")),(s.rect(27,16,2,2),hx("2f5a9c 6fa4e0"))): s.ramp(q,c,.6,0)
    s.ramp(s.rect(45,4,4,7),PLAS,.9,0); q=s.rect(46,1,2,3); s.ramp(q,hx("ffcf62 fff3b8"),.8,0); s.glow(q,(255,215,120)); s.outline(); s.bump(); s.save("map_table")
    s=S(30,16); r=np.random.RandomState(3); m=((s.x-14.5)/12)**2+((s.y-8)/5.5)**2+(noise(16,30,4,2)-.5)*.9<1; s.ramp(m,CHAR,.55+(noise(16,30,3,5)-.5)*.9,.4)   # cold ashes of a fire
    for i in range(5): x,y=r.uniform(6,20),r.uniform(5,11); s.ramp(s.line(x,y,x+r.uniform(3,7),y+r.uniform(-3,3),1.6),CHAR,.15,.2)
    s.glow(s.rect(13,8,2,1)|s.rect(17,6,1,1),(255,120,50),170); s.save("ashes")
    blue("banner","banner_blue"); p=f"{OUT}/banner_blue.png"; q=Image.open(p).convert("RGBA"); a=np.array(q); m=(a[...,0]>170)&(a[...,1]>140)&(np.mgrid[0:a.shape[0],0:a.shape[1]][0]>12)   # the star instead of the king's crown
    ys,xs=np.nonzero(m); cx,cy=int(round(xs.mean())),int(round(ys.mean())); a[m]=a[cy+6,cx]
    for dy in range(-4,5):
        for dx in range(-4,5):
            if abs(dx)+abs(dy)<2 or (dx==0 or dy==0): a[cy+dy,cx+dx]=(236,242,255,255)
    Image.fromarray(a).save(p)
    q=np.array(Image.open(f"{ROOT}/art/ui/gear_icons.png").convert("RGBA")); new=np.concatenate([q[:20,60:80],q[:20,80:100],q[:20,20:40]],1).astype(float)   # goose-down boots, singing stone, blue jacket
    for k,(r_,g_,b_) in enumerate(((1.25,1.1,.95),(.55,1.15,.85),(.5,.85,1.75))): new[:,k*20:k*20+20,:3]=np.clip(new[:,k*20:k*20+20,:3]*(r_,g_,b_),0,255)
    Image.fromarray(new.astype(np.uint8)).save(f"{ROOT}/art/ui/gear_icons_2.png"); blue("tent","tent_blue")
def icons():
    """Small pictures for the gear screen, 20 x 20 each: hood, jacket, trousers, boots, amulet, sword, bow, ring."""
    sh=S(160,20); LE=hx("2b1b25 4b2b2e 6c4234 8f5c40 b37e4e d8a868"); CL=hx("16241f 234238 39664a 56885a 7fae68")
    q=lambda k,x,y,w,h: sh.rect(k*20+x,y,w,h); X=lambda k: sh.x-k*20
    m=(np.hypot(X(0)-9.5,sh.y-9)<7.5)&(sh.y<18)&(X(0)>=0)&(X(0)<20); sh.ramp(m,CL,.75-(sh.y-3)*.04-(X(0)-9)*.03,.4); sh.ramp(np.hypot((X(0)-9.5)/4,(sh.y-11)/5)<1,CL,0,0)
    sh.ramp(q(1,5,4,10,13)|q(1,2,4,3,9)|q(1,15,4,3,9),LE,.7-(sh.y-4)*.03-(X(1)-9)*.02,.4); sh.ramp(q(1,9,4,2,13),LE,.15,0); sh.ramp(q(1,5,12,10,2),LE,.95,0)
    sh.ramp(q(2,5,3,10,5)|q(2,5,8,4,9)|q(2,11,8,4,9),STONE,.5-(sh.y-3)*.015,.4); sh.ramp(q(2,5,3,10,2),LE,.8,0)
    for a in(2,11): sh.ramp(q(3,a,4,5,11)|q(3,a,13,7,4),LE,.6-(sh.y-4)*.02,.4); sh.ramp(q(3,a,4,5,2),LE,.95,0)
    t=np.hypot(X(4)-9.5,sh.y-7); sh.ramp((np.abs(t-6)<1)&(X(4)>=0),LE,.85,0); sh.ramp((sh.y>=11)&(sh.y<18)&(np.abs(X(4)-9.5)<(18-sh.y)*.5),PLAS,.9-(X(4)-9)*.08,.2)
    sh.ramp(sh.line(106,13,116,3,2.4),STONE,.9,.3); sh.ramp(sh.line(103,10,109,16,2),LEAF,.8,0); sh.ramp(sh.line(103,16,106,13,2.4),LE,.5,0)
    t=np.hypot((X(6)-5)*1.1,sh.y-9.5); sh.ramp((np.abs(t-8.5)<1.2)&(X(6)>=5),LE,.9,.2); sh.ramp(q(6,5,1,1,17),PLAS,.9,0)
    t=np.hypot(X(7)-9.5,(sh.y-11.5)*1.05); sh.ramp((np.abs(t-5)<1.3)&(X(7)>=0),STRAW,.85-(sh.y-6)*.04,.3); sh.ramp(q(7,7,3,6,5),hx("16241f 234238 39664a 56885a 7fae68 c8e8a0"),.9-(sh.y-3)*.13,.3)
    sh.outline(); sh.save("gear_icons","ui")
def own_chair():
    """Eiran's chair from his mother's kitchen. One side is burnt, and it wobbles."""
    s=S(18,24)
    for x0,y0,x1,y1 in((4,3,4,21),(12,3,12,20),(3,13,2,22),(14,13,14,22)): s.ramp(s.line(x0,y0,x1,y1,2.),WOOD,.62 if x0<8 else .4,.2)
    for y in(4,8): s.ramp(s.rect(4,y,9,2),WOOD,.72-.03*(s.x-4),.3)
    s.ramp(s.rect(2,12,13,3),WOOD,.85-.04*(s.x-2),.3,(0,-.3,.9)); s.ramp(s.rect(2,15,13,1),WOOD,.3,0)
    burnt=s.a&(s.x>10)&(noise(24,18,4,3)+(s.x-10)*.07>.52); s.ramp(burnt,CHAR,.45,.5); s.outline(); s.bulge(2,.6); s.bump(); s.save("chair")

PARTS=dict(own_chair=own_chair,karrow_ground=karrow_ground,karrow=karrow,coast_ground=coast_ground,coast=coast,burning=burning,revolt=revolt,kingsfields_ground=kingsfields_ground,kingsfields=kingsfields,house_burning=house_burning,house_broken=lambda:(house_broken(),mirror("house_broken","house_broken_b")),chapel=chapel,
 oaks=lambda:(oak("oak_red",LEAF,3),oak("oak_green",GRASS,7)),pines=lambda:(pine("pine1",1),pine("pine2",2,78)),dead_tree=dead_tree,small=small,
 ruins=lambda:(ruin("ruin_home",140,11),ruin("ruin_small",124,4)),den=den,fire=fire,hunter=hunter,wolf=wolf,survivor=survivor,decals=decals,ground=ground,
 cottages=lambda:(cottage("cottage",ROOF,21),cottage("cottage_straw",STRAW,34),cottage("chief_house",BLUE,47,164),cottage("home_outside",GRASS[:1]+PINE[1:]+GRASS[4:],18)),
 castle_inside=castle_inside,castle_tower_top=castle_tower_top,castle_things=castle_things,castle_yard=castle_yard,church=church,home=home,deer=deer,villagers=villagers,greyford=greyford,captives=captives,outpost=outpost,outpost_ground=outpost_ground,hall=hall,crystal=crystal,hunter_eyes=hunter_eyes,wilds_ground=wilds_ground,meadows_ground=meadows_ground,fenwood_ground=fenwood_ground,cliff=cliff,fenwood_icons=fenwood_icons,meadows=meadows,icons=icons,grey_wolf=lambda:wolf("grey_wolf",hx("1d1820 3a2f34 5e4f4c 83705f a8957c d0c0a0")),
 village_green=lambda:ground("village_green",False),greyford_ground=lambda:ground("greyford",plan="greyford_ground"))
if __name__=="__main__":
    for name in (sys.argv[1:] or PARTS): PARTS[name]()
