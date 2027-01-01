"""Draws the game's pictures in code. Run from the project folder, with Pillow, numpy and scipy installed:

    python3 tools/art/draw_art.py            # everything
    python3 tools/art/draw_art.py wolf well  # only these

Each picture gets up to three files: name.png (colour), name_n.png (which way each pixel
faces, so that light falls on it as if it had volume) and name_e.png (the parts that glow).
The ground of the village is painted from village_ground.png, where one pixel is one tile:
green is grass, brown is road, grey is ash.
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
def shingles(s,m,seed,y0,y1):
    r=np.random.RandomState(seed); v=np.zeros((s.h,s.w)); nn=np.broadcast_to(SLOPE,(s.h,s.w,3)).copy()
    for k,y in enumerate(range(y0,y1,5)):
        x=-(k%2)*4-r.randint(0,2)
        while x<s.w:
            w=r.choice([6,7,8]); d=r.randint(0,2); b=.62-.22*(y-y0)/(y1-y0)+r.uniform(-.12,.12)
            q=s.rect(x,y,w,5+d); v[q]=b; v[s.rect(x,y+3+d,w-1,1)]=b+.14
            v[s.rect(x,y+4+d,w,1)]=.1; v[s.rect(x+w-1,y,1,5)]=.16; v[s.rect(x,y,w,1)]=b-.16
            t=r.uniform(-.3,.3); nn[q]+=[t,r.uniform(-.1,.25),0]
            x+=w
    s.ramp(m,ROOF,v+(noise(s.h,s.w,3,seed+5)-.5)*.16,.3,nn)
    moss=m&(noise(s.h,s.w,9,seed+9)>.66); s.ramp(moss,GRASS,v*.8,.4)
def window(s,x,y,w=11,h=13,lit=True):
    s.ramp(s.rect(x-2,y-2,w+4,h+4),WOOD,.34,0); s.ramp(s.rect(x-2,y-2,w+4,1),WOOD,.75,0)
    g=s.rect(x,y,w,h)
    if lit:
        v=1-(np.hypot(s.x-x-w/2,(s.y-y-h*.8))/h); fire=hx("7a2030 c24a2a f08c35 ffd070")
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
def den():
    """The rock wall with the wolf's cave."""
    s=S(160,78); pts=[]; r=np.random.RandomState(5)
    for i in range(34): pts.append((r.uniform(24,136),r.uniform(22,62),r.uniform(10,18)))
    pts.sort(key=lambda q:q[1]); nz=noise(78,160,3,4)
    for cx,cy,q in pts:
        dx,dy=(s.x-cx)/q,(s.y-cy)/(q*.85); d=np.maximum(np.abs(dx*.8+dy*.35),np.abs(dy*.9-dx*.3))+(nz-.5)*.3; m=(d<1)&(s.y<74)
        s.ramp(m,STONE,.56-dx*.1-dy*.26+(nz-.5)*.34+(d>.86)*-.28,.4,np.dstack([dx*.7,dy*.5+.45,s.x*0+.7]))
    s.ramp(s.rect(8,56,144,18),STONE,.4+(nz-.5)*.5-(s.y-56)*.008,.4,SOUTH)
    mo=s.a&(noise(78,160,12,9)+(30-s.y)/70.>.55); s.ramp(mo,GRASS,.5+(noise(78,160,2,7)-.5)*.6,.3)
    cv=(np.abs(s.x-80)<=13)&(s.y<74)&((s.y>52)|(np.hypot(s.x-80,(s.y-52)*.8)<13)); rim=nd.binary_dilation(cv,iterations=3)&s.a&~cv
    s.c[rim]*=.55; s.ramp(cv,CHAR,.22-(s.y-40)*.003,.4,(0,0,1)); s.outline(); s.bump(1.4); s.save("den")
FUR=hx("15151f 2a2a3a 424459 62667a 8c909c bdbcb8"); EYE=(255,196,70)
def wolf_frame(view,step):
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
def wolf():
    F=lambda v:[wolf_frame(v,i) for i in range(4)]; sheet("wolf",[F("down"),F("up"),F("side"),[flip(f) for f in F("side")]],32,24)
def person(body,legs,bob,pal=PAL):
    f=S(16,24); rows=[(y+19,l,pal) for y,l in enumerate(legs.split("\n"))]+[(y+bob,l,pal) for y,l in enumerate(body.split("\n"))]
    for y,l,p in rows:
        for x,c in enumerate(l[:16]):
            if c!="." and y<24: f.c[y,x]=hx(p[c] if isinstance(p[c],str) else p[c][y>10])[0]; f.a[y,x]=True
    f.bulge(4,.9); return f
def hunter():
    def row(body,legs,order): return [person(body,legs[i],b) for i,b in order]
    walk=((0,0),(1,1),(0,0),(2,1)); side=((0,0),(1,1),(2,0),(1,1))
    sheet("hunter",[row(FRONT,L_F,walk),row(BACK,L_F,walk),row(SIDE,L_S,side),[flip(f) for f in row(SIDE,L_S,side)]],16,24)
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
def ground():
    lay=np.array(Image.open(ROOT+"/tools/art/village_ground.png").convert("RGB")).astype(int); H,W=lay.shape[0]*16,lay.shape[1]*16; s=S(W,H)
    kind=np.argmin(np.stack([np.abs(lay-np.array(c)).sum(2) for c in((80,140,70),(160,115,75),(70,62,62))]),0)
    def dist(m):   # distance to the edge of an area, below zero inside it, with an uneven rim
        m=np.kron(m,np.ones((16,16)))>0; d=nd.distance_transform_edt(~m)-nd.distance_transform_edt(m); d=nd.gaussian_filter(d,7)
        return d+(noise(H,W,14,2)-.5)*16+(noise(H,W,4,3)-.5)*6
    road,ash=dist(kind==1),dist(kind==2)
    g=noise(H,W,46,11); f=noise(H,W,3,12,1); b=np.tile(BAY,(H//4,W//4))
    s.ramp(s.rect(0,0,W,H),GRASS,.40+(g-.5)*.5+(f-.5)*.13,.28); r=np.random.RandomState(8)
    for i in range(13000):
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
    for i in range(26000):
        x,y=r.randint(8,W-9),r.randint(8,H-9); rr=r.uniform(2.2,4.6)
        if road[y,x]>-5 or taken[y-3:y+4,x-4:x+5].any() or r.rand()*np.clip((x-560)/260,.1,1)>.3: continue
        taken[y-3:y+4,x-4:x+5]=True; yy,xx=np.mgrid[y-6:y+7,x-7:x+8]; q=np.hypot((xx-x)/1.25,yy-y)
        t=q<rr; s.c[yy[t],xx[t]]=DIRT[1]; t=q<rr-1; v=r.uniform(.5,.72); vv=np.clip((v-(xx-x)*.02-(yy-y)*.055)*6,0,5).astype(int); s.c[yy[t],xx[t]]=(np.array(STONE)*.72+np.array(DIRT)*.28)[vv[t]]
        s.n[yy[t],xx[t],0]+=(xx[t]-x)/rr*.5; s.n[yy[t],xx[t],1]+=(yy[t]-y)/rr*.5
    for i in range(1500):
        x,y=int(r.uniform(2,W-3)),int(r.uniform(2,H-2)); 
        if noise_at(x,y)>.5: s.c[y,x]=LEAF[r.randint(2,6)]; s.c[y,x+1]=LEAF[r.randint(2,5)]
    s.bump(.7); s.save("village","ground")
def noise_at(x,y): return .5+.5*math.sin(x*.021+1)*math.cos(y*.027)
PARTS=dict(house_burning=house_burning,house_broken=lambda:(house_broken(),mirror("house_broken","house_broken_b")),chapel=chapel,
 oaks=lambda:(oak("oak_red",LEAF,3),oak("oak_green",GRASS,7)),pines=lambda:(pine("pine1",1),pine("pine2",2,78)),dead_tree=dead_tree,small=small,
 ruins=lambda:(ruin("ruin_home",140,11),ruin("ruin_small",124,4)),den=den,fire=fire,hunter=hunter,wolf=wolf,survivor=survivor,decals=decals,ground=ground)
if __name__=="__main__":
    for name in (sys.argv[1:] or PARTS): PARTS[name]()
