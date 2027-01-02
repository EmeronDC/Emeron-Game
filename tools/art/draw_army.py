"""Draws the king's army: how everyone walks, and every attack. It uses draw_actions.py, so that an enemy
is put together like the hunter: a body, arms that follow the weapon, and the weapon.

    python3 tools/art/draw_army.py           # everyone
    python3 tools/art/draw_army.py pikeman   # only this one

It also writes the .tres files that Godot needs for the pictures. The number of moments for each part of an
attack (prepare, strike, recover) is in the calls of attack() below.
"""
import sys, math, numpy as np
import draw_actions as A, looks
from draw_art import S, hx, flip, ROOT, sheet as walk_sheet
from draw_actions import Pose, STEEL, GOLD, SHINE, EMBER
WOODEN=hx("2e1e24 543830 7c5740 a87a50"); IRON=hx("1e202c 3a3f52 646b80 aeb6c4 eef0f4"); RED=hx("5a1824 9c2833 cc4a46")

# ---- Weapons
def spear(p,x,y,a,front,back):
    """x, y is the front hand. front is the distance from there to the point."""
    s=S(p.size,p.size); ux,uy=math.cos(a),math.sin(a); u=(s.x-x)*ux+(s.y-y)*uy; v=-(s.x-x)*uy+(s.y-y)*ux
    s.ramp((u>=-back)&(u<=front-8)&(np.abs(v)<=.75),WOODEN,.62+.2*(v<0),0)
    s.ramp((u>front-11)&(u<front-8)&(np.abs(v)<=1.6),RED,.5-.2*v,0)
    s.ramp((np.abs(u-front+7.5)<.8)&(np.abs(v)<3),IRON,.55,0)
    s.ramp((u>front-8)&(u<=front)&(np.abs(v)<=np.minimum((front-u)*.42+.25,2.1)),IRON,.66+.3*(v<0),0)
    s.outline(); p.parts.append(s)
def mace(p,x,y,a,tip):
    s=S(p.size,p.size); ux,uy=math.cos(a),math.sin(a); u=(s.x-x)*ux+(s.y-y)*uy; v=-(s.x-x)*uy+(s.y-y)*ux; n=tip-4
    s.ramp((u>=-3)&(u<=n)&(np.abs(v)<.9),WOODEN,.6,0); X,Y=s.x-x-ux*n,s.y-y-uy*n; r=np.hypot(X,Y)
    for k in range(8):
        b=a+k*math.pi/4; s.ramp(s.line(x+ux*n,y+uy*n,x+ux*n+math.cos(b)*4.4,y+uy*n+math.sin(b)*4.4,1.2),IRON,.85,0)
    s.ramp(r<=2.9,IRON,.5-X*.06-Y*.11,.3); s.outline(); p.parts.append(s)
def shield(p,x,y,wide=1.0,tilt=0.0,behind=False):
    """A tall pointed shield: dark, red and dark, with the king's crown."""
    s=S(p.size,p.size); X,Y=s.x-x,s.y-y; X,Y=X*math.cos(tilt)+Y*math.sin(tilt),Y*math.cos(tilt)-X*math.sin(tilt)
    half=np.where(Y<1,6.2,6.2*np.sqrt(np.clip(1-((Y-1)/10.5)**2,0,1)))*wide; m=(Y>=-8+np.abs(X)*.12)&(Y<=11)&(np.abs(X)<=half)
    s.ramp(m,hx("201b28 342c3a 4a4250"),.6-X*.05-Y*.02,.2); s.ramp(m&(np.abs(X)<half*.45),RED,.62-X*.07-Y*.03,.3)
    s.ramp(m&~np.roll(m,1,0)|m&~np.roll(m,1,1),IRON,.82,0); s.ramp(m&~np.roll(m,-1,0)|m&~np.roll(m,-1,1),IRON,.45,0)
    if wide>.6:
        gold=m&((np.abs(X)<.6)&(Y>-5)&(Y<8)|(np.abs(Y+1.2)<.6)&(np.abs(X)<2.6)|(np.abs(Y+2.6)<1)&((np.abs(np.abs(X)-2.2)<.6)))
        s.ramp(gold,GOLD,.75-Y*.03,0)
    s.n[m,0]+=(X/7)[m]*.6; s.outline(); (p.far if behind else p.parts).append(s)
def dagger(p,x,y,a,bend=1,long=9.0):
    """A short blade that curves."""
    s=S(p.size,p.size); q=(x,y); b=a-.35*bend
    s.ramp(s.line(x-math.cos(a)*2,y-math.sin(a)*2,x,y,1.8),WOODEN,.5,0)
    for k in range(5):
        r=(q[0]+math.cos(b)*long/5,q[1]+math.sin(b)*long/5); m=s.line(*q,*r,2.1-.28*k); s.ramp(m,IRON,.9-.25*(s.y>q[1]+.3),0); q=r; b+=.24*bend
    s.outline(); p.parts.append(s)
def scarf(p,step=0):
    """Two red tails that fly behind him."""
    s=S(p.size,p.size); d=-1 if p.view=="side" else 0; x0,y0=p.ox-(3 if d else -1),p.oy-3+p.bob
    for k,l in((0,9),(3,6)):
        for i in range(l):
            t=i+step*1.5; x=x0+(d*i if d else 2.5*math.sin(t*.5)+k); y=y0+(math.sin(t*.8+k)*1.3+k*.7 if d else i*.9*(-1 if p.view=="down" else 1)*(0 if p.view=="down" else 1)+i*.2)
            m=s.rect(round(x),round(y),1,2 if i<l-2 else 1); s.ramp(m,RED,.75-i*.06,0)
    if p.view!="down": s.outline(); (p.parts if p.view=="up" else p.far).append(s)

def done(p):
    """Like Pose.done, but from behind some things are in front of the body."""
    near=getattr(p,"near",[])
    f=p.done()
    for s in near: f.c[s.a]=s.c[s.a]; f.n[s.a]=s.n[s.a]; f.a|=s.a; f.e[s.a]=0
    return f
def thrust_point(p,a,far): return p.ox+math.cos(a)*far,p.oy+math.sin(a)*far*.9+p.bob*.5

# ---- Files for Godot
def canvas(name):
    open(f"{ROOT}/art/characters/{name}_lit.tres","w").write(f'''[gd_resource type="CanvasTexture" format=3]

[ext_resource type="Texture2D" path="res://art/characters/{name}.png" id="colour"]
[ext_resource type="Texture2D" path="res://art/characters/{name}_n.png" id="shape"]

[resource]
diffuse_texture = ExtResource("colour")
normal_texture = ExtResource("shape")
''')
def frames(name,size,speed=8.0):
    """Rows: down, up, right, left. The first picture of a row is also the one for standing."""
    sub=""; anim=[]
    for r,view in enumerate(("down","up","right","left")):
        for c in range(4): sub+=f'[sub_resource type="AtlasTexture" id="f{r}{c}"]\natlas = ExtResource("1")\nregion = Rect2({c*size}, {r*size}, {size}, {size})\n\n'
        for kind,cs in(("idle",[0]),("walk",[1,2,3,0])):
            anim.append('{\n"frames": ['+", ".join(f'{{\n"duration": 1.0,\n"texture": SubResource("f{r}{c}")\n}}' for c in cs)+f'],\n"loop": true,\n"name": &"{kind}_{view}",\n"speed": {speed}\n}}')
    open(f"{ROOT}/art/characters/{name}.tres","w").write(f'[gd_resource type="SpriteFrames" format=3]\n\n[ext_resource type="Texture2D" path="res://art/characters/{name}_lit.tres" id="1"]\n\n{sub}[resource]\nanimations = [{", ".join(anim)}]\n')
def walk(name,size,draw,speed=8.0):
    """draw(pose, angle, step) adds the arms and the weapon."""
    def one(a,step):
        p=Pose(size,a,walk=step); draw(p,a,step); return done(p)
    d,u,r=([one(a,i) for i in range(4)] for a in(math.pi/2,-math.pi/2,0)); l=[flip(one(0,i)) for i in range(4)]
    walk_sheet(name,[d,u,r,l],size,size); canvas(name); frames(name,size,speed)
def attack(name,size,draw,prepare,strike,recover,steps=1,shines=True):
    """draw(angle, column) returns the picture. Left is the mirror image of right."""
    if draw: A.sheet(name,size,draw,(prepare+strike+recover)*steps)
    e=f'[ext_resource type="Texture2D" path="res://art/characters/{name}_e.png" id="shine"]\n' if shines else ""
    w=f"walk_steps = {steps}\n" if steps>1 else ""
    open(f"{ROOT}/resources/drawings/{name}.tres","w").write(f'''[gd_resource type="Resource" script_class="ActionDrawings" format=3]

[ext_resource type="Script" path="res://scripts/combat/action_drawings.gd" id="1"]
[ext_resource type="Texture2D" path="res://art/characters/{name}_lit.tres" id="lit"]
{e}
[resource]
script = ExtResource("1")
picture = ExtResource("lit")
{'shine = ExtResource("shine")' if shines else ''}
size = {size}
prepare = {prepare}
strike = {strike}
recover = {recover}
{w}'''); canvas(name)

# ---- Movements
def swing(name,weapon,reach,arc,moments,parts,size=96,extra=None,hand=7.5):
    """moments: how far the swing is (0 start, 1 end), degrees more, lean, bob, trail, glint."""
    half=math.radians(arc)/2
    def draw(a,c):
        where,more,lean,bob,trail,glint=moments[c]; p=Pose(size,a,bob=bob,lean=lean); turn=1 if p.view=="side" else -1
        start=a-half*turn; now=start+(2*half*where+math.radians(more))*turn; main=-1 if p.view=="down" else 1
        x,y=p.ox+math.cos(now)*hand+p.lean/2,p.oy+math.sin(now)*hand*.85+p.bob*.5-.5
        if extra: extra(p,a,-main)
        elif p.view!="side": p.arm(-main,p.ox-main*6.5,p.oy+3+p.bob)
        weapon(p,x,y,now,reach-hand-1.5); p.arm(main,x,y)
        if trail: p.sweep(start,now if where<1 else start+2*half*turn,reach,trail,False,.5 if trail==1 else .3)
        if glint: p.star(x+math.cos(now)*(reach-hand-3),y+math.sin(now)*(reach-hand-3),glint)
        return done(p)
    attack(name,size,draw,*parts)
def streak(p,a,near,far,wide,strength,c=(222,232,240)):
    """The bright trail of a thrust."""
    f=p.f; X,Y=f.x-p.ox+.5,f.y-p.oy+.5; u=X*math.cos(a)+Y*math.sin(a); v=-X*math.sin(a)+Y*math.cos(a); t=(u-near)/max(far-near,1)
    m=(t>=0)&(t<=1)&(np.abs(v)<=wide*np.clip(1.15-t,0,1)*np.clip(t*3,0,1))&~p.body.a; al=(np.clip(.35+t*.65,0,1)*230*strength).astype(int)
    p.glow[m]=np.dstack([np.broadcast_to(np.array(c),(*al.shape,3)),al]).astype(np.uint8)[m]

def soldier(name="soldier",look=looks.SOLDIER):
    A.LOOK[0]=look; blade=lambda p,x,y,a,tip: p.sword(x,y,a,tip)
    def carry(p,a,step):
        sw=[0,1,0,-1][step]
        if p.view=="side": p.sword(p.ox+1+sw,p.oy+5+p.bob,.55,16); p.arm(0,p.ox+1+sw,p.oy+5+p.bob)
        else:
            m=-1 if p.view=="down" else 1; p.arm(-m,p.ox-m*6.5,p.oy+4+p.bob+sw*.5); p.sword(p.ox+m*7,p.oy+4+p.bob,math.pi/2+m*-.45,15); p.arm(m,p.ox+m*7,p.oy+4+p.bob)
    walk(name,64,carry)
    swing(name+"_slash",blade,32,120,[(0,10,0,0,0,0),(0,-20,-1,1,0,0),(0,-45,-2,1,0,0),(0,-50,-2,1,0,2),(.3,0,1,0,1,0),(.7,0,2,1,1,0),(1,0,2,1,1,0),(1,8,2,1,.6,0),(1,12,1,1,0,0),(1,30,0,0,0,0)],(4,3,3))
    def lunge(a,c):
        far,lean,bob,tr,gl=[(3,0,0,0,0),(0,-1,1,0,0),(-2,-2,1,0,0),(-2,-2,2,0,2),(9,3,1,1,0),(11,3,1,1,0),(11,3,1,.5,0),(8,2,1,0,0),(5,0,0,0,0)][c]
        p=Pose(96,a,bob=bob,lean=lean); m=-1 if p.view=="down" else 1; x,y=thrust_point(p,a,far)
        x-=math.sin(a)*3*m*(p.view!="side"); 
        if p.view!="side": p.arm(-m,p.ox-m*6.5,p.oy+3+p.bob)
        p.sword(x,y,a,21); p.arm(m if p.view!="side" else 0,x,y)
        if tr: streak(p,a,10,far+21,4,tr)
        if gl: p.star(x+math.cos(a)*19,y+math.sin(a)*19,gl)
        return done(p)
    attack(name+"_lunge",96,lunge,4,3,2)
def captain(): soldier("captain",looks.CAPTAIN)

def pikeman(name="pikeman",look=looks.PIKEMAN):
    A.LOOK[0]=look
    def carry(p,a,step):
        b=p.bob
        if p.view=="side": p.arm(0,p.ox+6,p.oy+b); p.parts=[]; spear(p,p.ox+6.5,p.oy+b,-math.pi/2+.06,26,19); p.arm(0,p.ox+6.5,p.oy+b)
        else:
            m=-1 if p.view=="down" else 1; p.arm(-m,p.ox-m*6.5,p.oy+4+b); spear(p,p.ox+m*8.5,p.oy+b,-math.pi/2+m*.04,26,19); p.arm(m,p.ox+m*8.5,p.oy+b)
    walk(name,80,carry)
    def hold(p,a,far,front=36):
        m=-1 if p.view=="down" else 1; side=0 if p.view=="side" else 3*m; x,y=thrust_point(p,a,far); x-=math.sin(a)*side; y+=math.cos(a)*side*.6
        back=(x-math.cos(a)*9,y-math.sin(a)*9); 
        if p.view!="side": p.arm(-m,x-math.cos(a)*1,y-math.sin(a)*1)
        spear(p,x,y,a,front,18); p.arm(m if p.view!="side" else 0,*back)
        if p.view=="side": p.arm(0,x,y)
        return x+math.cos(a)*front,y+math.sin(a)*front
    def thrust(a,c):
        far,lean,bob,tr,gl=[(8,0,0,0,0),(6,-1,1,0,0),(3,-2,1,0,0),(2,-2,2,0,3),(11,2,1,1,0),(14,3,1,1,0),(15,3,1,1,0),(14,3,1,.5,0),(11,2,1,0,0),(8,0,0,0,0)][c]
        p=Pose(128,a,bob=bob,lean=lean); tip=hold(p,a,far)
        if tr: streak(p,a,24,far+36,4.5,tr)
        if gl: p.star(tip[0]-math.cos(a)*3,tip[1]-math.sin(a)*3,gl)
        return done(p)
    attack(name+"_thrust",128,thrust,4,3,3)
    def shove(a,c):
        far,lean,bob,tr=[(6,0,0,0),(3,-2,1,0),(3,-2,1,0),(9,2,1,1),(13,3,1,1),(11,2,1,.4),(7,0,0,0)][c]
        p=Pose(96,a,bob=bob,lean=lean); x,y=thrust_point(p,a,far); b=a+math.pi/2 if p.view!="side" else a-math.pi/2+.25
        spear(p,x+math.cos(b)*6,y+math.sin(b)*6,b,22,26)
        p.arm(-1 if p.view!="side" else 0,x-6*(p.view!="side"),y+(4 if p.view=="side" else 0)); p.arm(1 if p.view!="side" else 0,x+6*(p.view!="side"),y-(5 if p.view=="side" else 0))
        if tr: p.sweep(a-.7,a+.7,24,tr*.8,False,.3)
        return done(p)
    attack(name+"_shove",96,shove,3,2,2)

def shieldbearer(name_="shieldbearer",look=looks.SHIELDBEARER):
    A.LOOK[0]=look
    def cover(up):
        def put(p,a,off):
            if not up:   # the shield hangs down beside him
                x,y=(p.ox-5,p.oy+6+p.bob) if p.view=="side" else (p.ox+off*8.5,p.oy+6+p.bob)
                if p.view=="side": shield(p,x,y,.5,.5,True)
                else: p.arm(off,x,y-4); shield(p,x,y,.55,-off*.35)
                return
            r=dict(side=7,down=4,up=6)[p.view]; x,y=p.ox+math.cos(a)*r+p.lean/2,p.oy+math.sin(a)*r+1.5+p.bob*.5
            if p.view!="side": x+=off*2.5
            shield(p,x,y,.55+.45*abs(math.sin(a)))
        return put
    for name,up in((name_,True),(name_+"_open",False)):
        put=cover(up)
        def carry(p,a,step):
            m=-1 if p.view=="down" else 1; sw=[0,1,0,-1][step]
            if p.view=="side": x,y,w=p.ox-3+sw,p.oy+5+p.bob,2.2; q=p.parts; mace(p,x,y,w,14); p.arm(0,x,y); p.far+=p.parts if up else []; p.parts=[] if up else p.parts; put(p,a,-m)
            else: put(p,a,-m); mace(p,p.ox+m*8,p.oy+4+p.bob,math.pi/2-m*.5,14); p.arm(m,p.ox+m*8,p.oy+4+p.bob)
        walk(name,64,carry,6.0)
        swing(name+"_mace",mace,31,120,[(0,10,0,0,0,0),(0,-20,-1,0,0,0),(0,-45,-2,1,0,0),(0,-60,-2,1,0,0),(0,-60,-2,2,0,2),(.3,0,1,0,1,0),(.7,0,2,1,1,0),(1,0,3,2,1,0),(1,5,3,2,.6,0),(1,8,3,2,0,0),(1,12,2,1,0,0),(1,30,0,0,0,0)],(5,3,4),extra=put)

def archer(name="archer",look=looks.ARCHER):
    A.LOOK[0]=look
    def carry(p,a,step):
        m=-1 if p.view=="down" else 1; s=S(64,64); b=p.bob; gx,gy=(p.ox+5,p.oy+4+b) if p.view=="side" else (p.ox+m*8,p.oy+2+b); turn=-1 if p.view=="up" else 1
        pts=[(gx+(3.5*(1-(i/10-1)**2))*(m if p.view!="side" else 1)-1,gy+(i/10-1)*12) for i in range(21)]
        for q,r in zip(pts,pts[1:]): s.ramp(s.line(*q,*r,1.9),hx("4a3026 7c5436 a87a4c"),.6,0)
        s.ramp(s.line(*pts[0],*pts[-1],1),hx("d8ccb0"),.5,0); s.outline()
        if p.view!="side": p.arm(-m,p.ox-m*6.5,p.oy+4+b)
        p.parts.append(s); p.arm(m if p.view!="side" else 0,gx,gy)
    A.LOOK[0]=dict(look,up=(look["up"][1],)*2,side=(look["side"][1],)*2); walk(name,64,carry); A.LOOK[0]=look
    A.shoot(name+"_bow",[(0,1,1,0,0),(.3,1,0,0,0),(.6,1,0,0,0),(.85,1,0,1,0),(1,1,0,1,1),(1,1,0,1,3),(0,0,0,0,0),(0,0,0,1,0),(0,0,1,0,0)])
    attack(name+"_bow",48,None,6,1,2,4)

def hammer(p,x,y,a,tip):
    """What a smith fights with."""
    s=S(p.size,p.size); ux,uy=math.cos(a),math.sin(a); u=(s.x-x)*ux+(s.y-y)*uy; v=-(s.x-x)*uy+(s.y-y)*ux
    s.ramp((u>=-4)&(u<=tip-2)&(np.abs(v)<.9),WOODEN,.6,0); s.ramp((np.abs(u-tip+3)<=2.4)&(np.abs(v)<=4.4),IRON,.6-.05*v,.2); s.outline(); p.parts.append(s)
def garrick():
    A.LOOK[0]=looks.GARRICK
    def carry(p,a,step):
        m=-1 if p.view=="down" else 1; sw=[0,1,0,-1][step]
        if p.view=="side": hammer(p,p.ox+1+sw,p.oy+5+p.bob,.5,13); p.arm(0,p.ox+1+sw,p.oy+5+p.bob)
        else: p.arm(-m,p.ox-m*6.5,p.oy+4+p.bob); hammer(p,p.ox+m*8,p.oy+4+p.bob,math.pi/2-m*.4,12); p.arm(m,p.ox+m*8,p.oy+4+p.bob)
    walk("garrick_ally",64,carry)
    swing("garrick_ally_hammer",hammer,30,120,[(0,10,0,0,0,0),(0,-25,-1,1,0,0),(0,-50,-2,1,0,0),(0,-58,-2,2,0,2),(.3,0,1,0,1,0),(.7,0,2,1,1,0),(1,0,3,2,1,0),(1,8,3,2,.5,0),(1,12,2,1,0,0),(1,30,0,0,0,0)],(4,3,3))
def rowan(): pikeman("rowan_ally",looks.ROWAN)
def wenna(): archer("wenna_ally",looks.WENNA)

def in_blue(draw):
    """The same weapons, with the blue of the Northstar instead of the king's red."""
    global RED
    red,RED=RED,hx("1c3564 2f5a9c 6fa4e0")
    draw(); RED=red
def northstar():
    for name,who in(("brannoch",looks.BRANNOCH),("isolde",looks.ISOLDE)): soldier(name,who)
    archer("tamsin",looks.TAMSIN); in_blue(lambda:shieldbearer("corvin",looks.CORVIN)); in_blue(lambda:pikeman("guerrilla",looks.GUERRILLA))

def fenwood(): soldier("marek",looks.MAREK); archer("yrsa",looks.YRSA); pikeman("osric",looks.OSRIC)

HOT=(255,140,50); BLACK=hx("15121a 2a2630 4a4450 7c7480 b8aeb4"); CLOAK=hx("1e0c14 3c141c 64202a 8c3434")
def greataxe(p,x,y,a,tip,hot=.5):
    """A battleaxe with two blades, as long as a man, with fire in the iron. hot is how brightly it burns, from 0 to 1."""
    s=S(p.size,p.size); ux,uy=math.cos(a),math.sin(a); X,Y=s.x-x,s.y-y; u=X*ux+Y*uy; v=-X*uy+Y*ux; lit=-1 if ux>=0 else 1; mid=tip-8; w=np.abs(v)
    s.ramp((u>=-9)&(u<=tip-1)&(w<1.1),WOODEN,.55+.15*(v*lit>0),0); s.ramp((u>=-3)&(u<=3)&(w<1.4)&((u.astype(int)%2)==0),CLOAK,.7,0); s.ramp(np.hypot(u+9.5,v)<=1.5,GOLD,.5,0)
    half=2.2+w*.62; blade=(np.abs(u-mid)<=half)&(w>=1)&(np.hypot((u-mid)*.95,v)<=11.5)   # wide at the edge, narrow at the shaft
    s.ramp(blade,BLACK,.62+.25*(v*lit>0)-.1*(w<4),.2); edge=blade&(np.hypot((u-mid)*.95,v)>9.7); s.ramp(edge,BLACK,.95,0)
    s.ramp((np.abs(u-mid)<=3)&(w<=2),BLACK,.75,0); s.ramp((u>tip-4)&(u<=tip+2)&(w<=(tip+2-u)*.4),BLACK,.9,0)
    core=blade&(np.abs(u-mid)<.9+w*.12)&(w>2)&(w<8.5); s.ramp(core,hx("a03418 ff8a3a ffd890"),.35+hot*.6,0); s.outline()
    p.glow[core]=(*HOT,int(90+165*hot))
    if hot>.7:
        r=np.random.RandomState(int(abs(a)*40)+int(tip)); m=(np.hypot(u-mid,v)<14)&(r.rand(*u.shape)>.8)&~blade; p.glow[m]=(255,170,70,210)
    p.parts.append(s)
def plates(p):
    """Horns, shoulder plates and the cloak."""
    b=p.bob; x0,y0=p.ox+p.lean,p.oy+b; side=p.view=="side"
    s=S(p.size,p.size); t=(s.y-(y0-4))/17; half=(6.5 if side else 8.2)+t*3.4; X=s.x-(x0-(3.5 if side else 0))+.5
    m=(t>=0)&(t<=1)&(np.abs(X)<half)&~((t>.86)&(np.sin(s.x*1.9+1)>.2))
    if side: m&=X<3.5
    s.ramp(m,CLOAK,.62-np.abs(X)*.035-t*.25+np.sin(X*1.3)*.13,.3); s.glow(m&(t>.78)&(np.sin(s.x*2.7)>.75),HOT,190); s.outline()
    (p.parts if p.view=="up" else p.far).append(s)
    s=S(p.size,p.size)
    for k in((-1,1) if not side else (0,)):
        cx,cy=x0+k*6.8-(1 if side else 0)-.5,y0-3.5; d=((s.x-cx)/4.6)**2+((s.y-cy)/3.6)**2; s.ramp((d<1),BLACK,.72-(s.y-cy)*.09-(s.x-cx)*k*.02,.4); s.ramp((d<1)&(d>.62)&(s.y>cy),hx("8a4a2a e08a3c"),.5,0)
        s.ramp(s.line(cx+k*2,cy-2,cx+k*3.5-(1 if side else 0),cy-6,1.6),BLACK,.85,0)
    s.outline(); p.near=getattr(p,"near",[])+[s]
    s=S(p.size,p.size); hy=y0-14
    for k in((-1,1) if not side else (-1,)):
        q=(x0+k*3-.5,hy+1)
        for dx,dy,w in((k*3.2,-.5,2.6),(k*2,-3,2.2),(-k*.4 if not side else -.6,-3.4,1.5)):
            r=(q[0]+dx,q[1]+dy); s.ramp(s.line(*q,*r,w),hx("4a3a34 8c7464 d8c4a4"),.55+(q[1]-r[1])*.08,0); q=r
    s.outline(); p.near.append(s)
def general():
    """Morcant. Everything about him is a little slower and much larger."""
    A.LOOK[0]=looks.MORCANT; shine,A.SHINE=A.SHINE,(255,176,84)
    def carry(p,a,step):
        plates(p); sw=[0,1,0,-1][step]; b=p.bob
        if p.view=="side": greataxe(p,p.ox+4+sw,p.oy+5+b,-2.35,36,.35); p.arm(0,p.ox+4+sw,p.oy+5+b)
        else:
            m=-1 if p.view=="down" else 1; p.arm(-m,p.ox-m*8,p.oy+4+b); greataxe(p,p.ox+m*9,p.oy+6+b,-math.pi/2+m*.5,34,.35); p.arm(m,p.ox+m*9,p.oy+6+b)
    walk("morcant",96,carry,7.0)
    def held(size,a,c,now,lean,bob,far=8,tip=38,hot=.5):
        p=Pose(size,a,bob=bob,lean=lean); plates(p); x,y=p.ox+math.cos(now)*far+p.lean/2,p.oy+math.sin(now)*far*.85+p.bob*.5
        greataxe(p,x,y,now,tip,hot); q=(x-math.cos(now)*4,y-math.sin(now)*4)
        if p.view=="side": p.arm(0,x,y)
        else: p.arm(-1,*q); p.arm(1,x,y)
        return p,x,y
    def slash(back):
        def draw(a,c):
            where,more,lean,bob,trail,glint=[(0,10,0,0,0,0),(0,-20,-1,1,0,0),(0,-40,-2,1,0,0),(0,-48,-2,1,0,3),(.3,0,1,0,1,0),(.7,0,2,1,1,0),(1,0,3,2,1,0),(1,8,3,2,.6,0),(1,12,2,1,0,0),(1,24,0,0,0,0)][c]
            half=math.radians(65); turn=(1 if view(a)=="side" else -1)*back; start=a-half*turn; now=start+(2*half*where+math.radians(more))*turn
            p,x,y=held(160,a,c,now,lean,bob)
            if trail: p.sweep(start,now if where<1 else start+2*half*turn,48,trail,True,.45 if trail==1 else .3)
            if glint: p.star(x+math.cos(now)*34,y+math.sin(now)*34,glint)
            return done(p)
        return draw
    view=A.view_of
    attack("morcant_slash",160,slash(1),4,3,3); attack("morcant_back",160,slash(-1),4,3,3)
    def charge(a,c):
        far,lean,bob,tr,gl=[(4,0,0,0,0),(0,-1,1,0,0),(-3,-2,1,0,0),(-4,-3,2,0,3),(9,3,1,1,0),(12,4,1,1,0),(12,4,2,1,0),(12,4,2,.5,0),(9,2,1,0,0),(6,0,0,0,0)][c]
        p,x,y=held(160,a,c,a,lean,bob,far,38,.8)
        if tr: streak(p,a,14,far+38,6,tr*.7,HOT)
        if gl: p.star(x+math.cos(a)*34,y+math.sin(a)*34,gl)
        return done(p)
    attack("morcant_charge",160,charge,4,3,3)
    def slam(a,c):
        up,lean,bob,tr,hot=[(.3,0,0,0,.5),(.7,-1,0,0,.7),(1,-2,0,0,.9),(1,-2,0,0,1),(1,-3,0,0,1),(.45,2,1,1,1),(0,4,3,1,1),(0,4,3,.6,1),(0,4,3,0,.9),(0,3,2,0,.7),(.1,1,1,0,.5)][c]
        high=-math.pi/2+(.25 if view(a)=="side" else 0); d=(a-high+math.pi)%(2*math.pi)-math.pi; now=high+d*(1-up) if view(a)!="up" else a+(1-up)*0
        p,x,y=held(160,a,c,now,lean,bob,8 if up<.9 else 4,38,hot)
        if c in(3,4): p.star(x+math.cos(now)*34,y+math.sin(now)*34,3 if c==3 else 4,(255,210,140))
        if tr and abs(d)>.3 and c==5: p.sweep(high,now,48,tr,True,.5)
        if tr and c>5: streak(p,a,12,52,7,tr*.7,HOT)
        return done(p)
    attack("morcant_slam",160,slam,5,2,4)
    def spin(a,c):
        t=[-.12,-.16,-.18,-.2,0,.17,.34,.5,.67,.84,1,1.02,1.03][c]; now=a+2*math.pi*t; hot=.6 if c<2 else 1
        p,x,y=held(160,now,c,now,0,2 if c>2 else 1,9,40,hot)
        if 4<=c<=10 and t>0: p.sweep(now-min(2*math.pi*t,2.6),now,52,1,True,.4)
        if c==3: p.star(x+math.cos(now)*34,y+math.sin(now)*34,4,(255,210,140))
        return done(p)
    attack("morcant_spin",160,spin,4,7,2); A.SHINE=shine

def brode():
    """Captain Brode. He breaks doors, and his hammer is made for that."""
    A.LOOK[0]=looks.BRODE
    def maul(p,x,y,a,tip):
        s=S(p.size,p.size); ux,uy=math.cos(a),math.sin(a); u=(s.x-x)*ux+(s.y-y)*uy; v=-(s.x-x)*uy+(s.y-y)*ux
        s.ramp((u>=-7)&(u<=tip-2)&(np.abs(v)<1.1),WOODEN,.6,0); head=(np.abs(u-tip+5)<=4.2)&(np.abs(v)<=6.6); s.ramp(head,IRON,.55-.05*v,.3)
        s.ramp(head&(np.abs(np.abs(v)-4.6)<.8),GOLD,.6,0); s.outline(); p.parts.append(s)
    def carry(p,a,step):
        m=-1 if p.view=="down" else 1; sw=[0,1,0,-1][step]; b=p.bob
        if p.view=="side": maul(p,p.ox+3+sw,p.oy+4+b,-2.2,20); p.arm(0,p.ox+3+sw,p.oy+4+b)
        else: p.arm(-m,p.ox-m*7.5,p.oy+4+b); maul(p,p.ox+m*8,p.oy+5+b,-math.pi/2+m*.4,20); p.arm(m,p.ox+m*8,p.oy+5+b)
    walk("brode",80,carry,6.0)
    swing("brode_swing",maul,36,150,[(0,10,0,0,0,0),(0,-20,-1,0,0,0),(0,-45,-2,1,0,0),(0,-55,-2,2,0,2),(.3,0,1,0,1,0),(.7,0,2,1,1,0),(1,0,3,2,1,0),(1,8,3,2,.5,0),(1,12,2,1,0,0),(1,30,0,0,0,0)],(4,3,3),size=112)
    swing("brode_smash",maul,46,50,[(0,-20,0,0,0,0),(0,-50,-1,0,0,0),(0,-80,-2,0,0,0),(0,-95,-3,0,0,3),(.3,0,1,1,1,0),(.7,0,3,2,1,0),(1,-25,4,3,1,0),(1,-25,4,3,.4,0),(1,-20,3,2,0,0),(1,0,1,1,0,0)],(4,3,3),size=128,hand=12)
def vane():
    """General Vane. For now she only stands and walks: a thin sword at her side and the king's book under her arm."""
    A.LOOK[0]=looks.VANE
    def carry(p,a,step):
        m=-1 if p.view=="down" else 1; b=p.bob; s=S(64,64); side=p.view=="side"
        x,y=(p.ox+4,p.oy+1+b) if side else (p.ox-m*6,p.oy+1+b)
        s.ramp(s.rect(round(x)-3,round(y)-3,6,8),hx("3c141c 64202a 8c3434"),.7-((s.x-x)*.06),0); s.ramp(s.rect(round(x)+2,round(y)-2,1,6),hx("d8ccb0 f4eedc"),.7,0); s.ramp(s.rect(round(x)-1,round(y)-1,2,2),GOLD,.8,0); s.outline()
        if side: p.sword(p.ox-3,p.oy+4+b,2.3,13); p.parts.append(s); p.arm(0,x,y+2)
        else: p.sword(p.ox+m*7,p.oy+4+b,math.pi/2+m*-.35,14); p.arm(m,p.ox+m*7,p.oy+4+b); p.parts.append(s); p.arm(-m,x-m*.5,y+3)
    walk("vane",64,carry)
    def book(p,x,y,open_=False):
        s=S(p.size,p.size); w=9 if open_ else 6; s.ramp(s.rect(round(x)-w//2,round(y)-4,w,8),hx("3c141c 64202a 8c3434"),.7,0)
        if open_: s.ramp(s.rect(round(x)-w//2+1,round(y)-3,w-2,6),hx("b0a488 d8ccb0 f4eedc"),.8-((s.x-round(x))==0)*.5-((s.y%2)==0)*.15,0)
        s.outline(); p.parts.append(s)
    def other(p,m,y=0):
        """The hand with the book stays close to her."""
        if p.view=="side": return
        book(p,p.ox-m*6.5,p.oy+2+p.bob+y); p.arm(-m,p.ox-m*7,p.oy+4+p.bob+y)
    def thrust(long):
        def draw(a,c):
            far,lean,bob,tr,gl=[(3,0,0,0,0),(-1,-1,1,0,0),(-4,-2,1,0,0),(-5,-3,2,0,4 if long else 2),(10,3,1,1,0),(14,4,1,1,0),(14,4,1,1,0),(13,3,1,.5,0),(9,2,1,0,0),(4,0,0,0,0)][c]
            p=Pose(128,a,bob=bob,lean=lean); m=-1 if p.view=="down" else 1; x,y=thrust_point(p,a,far); x-=math.sin(a)*2*m*(p.view!="side"); other(p,m)
            p.sword(x,y,a,30); p.arm(m if p.view!="side" else 0,x,y)
            if tr: streak(p,a,10,far+(44 if long else 32),5 if long else 2.6,tr,(255,206,150) if long else (232,236,244))
            if gl: p.star(x+math.cos(a)*28,y+math.sin(a)*28,gl)
            return done(p)
        return draw
    attack("vane_thrust",128,thrust(False),4,3,3); attack("vane_lunge",128,thrust(True),4,3,3)
    swing("vane_cut",lambda p,x,y,a,tip:p.sword(x,y,a,tip),42,120,[(0,10,0,0,0,0),(0,-20,-1,1,0,0),(0,-42,-2,1,0,0),(0,-50,-2,1,0,2),(.3,0,1,0,1,0),(.7,0,2,1,1,0),(1,0,2,1,1,0),(1,8,2,1,.6,0),(1,12,1,1,0,0),(1,26,0,0,0,0)],(4,3,3),size=112,extra=lambda p,a,off:other(p,-off) if p.view!="side" else None)
    def call(a,c):
        """She opens the book and lifts her sword: the archers behind the circle shoot."""
        up=[.3,.7,1,1,1,1,.8,.4,0][c]; p=Pose(112,a,bob=0 if c<6 else 1); m=-1 if p.view=="down" else 1; side=p.view=="side"; b=p.bob
        bx,by=(p.ox+5,p.oy+1+b) if side else (p.ox-m*5,p.oy+b); book(p,bx,by,True); p.arm(0 if side else -m,bx-(0 if side else m*3),by+3)
        x,y=(p.ox-1,p.oy+3+b-up*8) if side else (p.ox+m*8,p.oy+4+b-up*9); q=math.pi/2*(1-2*up)+m*.25*(1-up); p.sword(x,y,q,24); p.arm(0 if side else m,x,y)
        if 2<=c<=5: p.star(x+math.cos(q)*22,y+math.sin(q)*22,[2,3,4,3][c-2])
        return done(p)
    attack("vane_call",112,call,4,2,3)

def crake():
    """General Crake, the Listener: two curved knives, and more of them in his sleeves."""
    A.LOOK[0]=looks.CRAKE
    def carry(p,a,step):
        b=p.bob
        if p.view=="side": q=p.parts; p.parts=[]; dagger(p,p.ox-4,p.oy+5+b,2.2,-1,13); p.far+=p.parts; p.parts=q; p.arm(0,p.ox+4,p.oy+4+b); dagger(p,p.ox+5,p.oy+5+b,.9,1,13)
        else:
            for m in(-1,1): p.arm(m,p.ox+m*7.5,p.oy+4+b); dagger(p,p.ox+m*8,p.oy+5+b,math.pi/2-m*.45,m,13)
    walk("crake",64,carry,6.0)
    def other(p,a,m):
        """The second knife waits close to him."""
        if p.view!="side": dagger(p,p.ox+m*7,p.oy+3+p.bob,a+.9*m,m,12); p.arm(m,p.ox+m*6.5,p.oy+3+p.bob)
    swing("crake_cut",lambda p,x,y,a,tip:dagger(p,x,y,a,1,tip*.72),38,130,[(0,10,0,0,0,0),(0,-20,-1,1,0,0),(0,-42,-2,1,0,0),(0,-50,-2,1,0,2),(.3,0,1,0,1,0),(.7,0,2,1,1,0),(1,0,2,1,1,0),(1,8,2,1,.6,0),(1,12,1,1,0,0),(1,26,0,0,0,0)],(4,3,3),size=96,extra=other)
    def stab(a,c):
        far,lean,bob,tr,gl=[(2,-1,1,0,0),(-2,-2,2,0,0),(-4,-3,2,0,0),(-5,-3,3,0,4),(10,3,1,1,0),(14,4,1,1,0),(14,4,1,1,0),(12,3,1,.5,0),(8,2,1,0,0),(5,0,0,0,0)][c]
        p=Pose(96,a,bob=bob,lean=lean)
        for m in(-1,1):
            x,y=thrust_point(p,a,far-(2 if m<0 else 0)); w=4.5 if p.view!="side" else 2.5; x-=math.sin(a)*w*m; y+=math.cos(a)*w*m*.8
            p.arm(m if p.view!="side" else 0,x,y); dagger(p,x,y,a+.25*m,-m,14)
            if gl and m>0: p.star(x+math.cos(a)*12,y+math.sin(a)*12,gl)
        if tr: streak(p,a,6,far+16,8,tr)
        return done(p)
    attack("crake_stab",96,stab,4,3,3)
    def whirl(a,c):
        t=[-.1,-.16,-.18,-.2,0,.25,.5,.75,1,1.03,1.05][c]; now=a+2*math.pi*t; p=Pose(112,now,bob=2 if c>2 else 1)
        for k in(0,math.pi):
            x,y=p.ox+math.cos(now+k)*9,p.oy+math.sin(now+k)*7.5+p.bob*.5; dagger(p,x,y,now+k,1,16); p.arm(0 if p.view=="side" else (1 if math.cos(now+k)>0 else -1),x,y)
            if c==3: p.star(x+math.cos(now+k)*13,y+math.sin(now+k)*13,4,(255,206,150))
        if 4<c<=8: p.sweep(now-1.6,now,42,1,True,.4); p.sweep(now-1.6+math.pi,now+math.pi,42,1,True,.4)
        return done(p)
    attack("crake_whirl",112,whirl,4,5,2)
    def throw(a,c):
        """One knife flies. He always has another one."""
        far,lean,bob=[(3,0,0),(0,-1,1),(-3,-2,1),(-4,-3,2),(13,3,1),(13,3,1),(9,2,1),(5,0,0)][c]; p=Pose(96,a,bob=bob,lean=lean); x,y=thrust_point(p,a,far); m=-1 if p.view=="down" else 1; other(p,a,-m); y-=3 if c<4 else 0
        if c<4 or c==7: dagger(p,x,y,a-(.9 if c<4 else .2),1,12)
        p.arm(0 if p.view=="side" else m,x,y)
        if c==3: p.star(x+math.cos(a-.9)*10,y+math.sin(a-.9)*10,3)
        return done(p)
    attack("crake_throw",96,throw,4,1,3)
    class Air: size=16; parts=[]; far=[]
    dagger(Air,4,9,0,1,10); Air.parts[0].save("knife","effects")   # the knife in the air

def halvard():
    """General Halvard, the Gatekeeper. His spear is longer than two men."""
    A.LOOK[0]=looks.HALVARD; GREY=hx("161c28 263042 3a4860 566a86 7c92ac")
    def cape(p):
        b=p.bob; x0,y0=p.ox+p.lean,p.oy+b; side=p.view=="side"; s=S(p.size,p.size); t=(s.y-(y0-4))/15; half=(6 if side else 7.2)+t*2; X=s.x-(x0-(3.5 if side else 0))+.5
        m=(t>=0)&(t<=1)&(np.abs(X)<half)
        if side: m&=X<3.5
        s.ramp(m,GREY,.66-np.abs(X)*.035-t*.2+np.sin(X*1.3)*.13,.3); s.ramp(m&(t>.95),GOLD,.3,0); s.outline(); (p.parts if p.view=="up" else p.far).append(s)
    def lance(p,x,y,a,front,back):
        s=S(p.size,p.size); ux,uy=math.cos(a),math.sin(a); u=(s.x-x)*ux+(s.y-y)*uy; v=-(s.x-x)*uy+(s.y-y)*ux; n=front-15
        s.ramp((u>=-back)&(u<=n)&(np.abs(v)<=1),hx("1c1c26 343848 565c70 8a90a0"),.6+.25*(v<0),0); s.ramp((u<-back+4)&(u>=-back-1)&(np.abs(v)<=1.7),GOLD,.6,0)
        s.ramp((u>n-7)&(u<n-1)&(np.abs(v)<=2.4-.3*(u-n+7)*.5),hx("8c8c98 d8d8e0 ffffff"),.6-.2*v,0); s.ramp((np.abs(u-n)<1.2)&(np.abs(v)<4),GOLD,.7,0)
        w=np.minimum((front-u)*.5+.2,np.minimum(3.3,(u-n)*.9+1)); s.ramp((u>n+1)&(u<=front)&(np.abs(v)<=w),STEEL,.62+.3*(v<0)-.3*(np.abs(v)<.6),0); s.outline(); p.parts.append(s)
    def carry(p,a,step):
        cape(p); b=p.bob
        if p.view=="side": lance(p,p.ox+6.5,p.oy+b,-math.pi/2+.05,36,20); p.arm(0,p.ox+6.5,p.oy+b)
        else: m=-1 if p.view=="down" else 1; p.arm(-m,p.ox-m*7.5,p.oy+4+b); lance(p,p.ox+m*10,p.oy+b,-math.pi/2+m*.03,36,20); p.arm(m,p.ox+m*10,p.oy+b)
    walk("halvard",96,carry,6.0)
    def hold(p,a,far,front=52,back=24):
        cape(p); m=-1 if p.view=="down" else 1; side=0 if p.view=="side" else 3*m; x,y=thrust_point(p,a,far); x-=math.sin(a)*side; y+=math.cos(a)*side*.6; q=(x-math.cos(a)*10,y-math.sin(a)*10)
        if p.view!="side": p.arm(-m,x-math.cos(a),y-math.sin(a))
        lance(p,x,y,a,front,back); p.arm(m if p.view!="side" else 0,*q)
        if p.view=="side": p.arm(0,x,y)
        return x+math.cos(a)*front,y+math.sin(a)*front
    def thrust(a,c):
        far,lean,bob,tr,gl=[(6,0,0,0,0),(2,-1,1,0,0),(-3,-2,1,0,0),(-5,-3,2,0,3),(12,2,1,1,0),(17,3,1,1,0),(18,4,1,1,0),(16,3,1,.5,0),(11,2,1,0,0),(6,0,0,0,0)][c]; p=Pose(176,a,bob=bob,lean=lean); tip=hold(p,a,far)
        if tr: streak(p,a,34,far+54,4.5,tr)
        if gl: p.star(tip[0]-math.cos(a)*5,tip[1]-math.sin(a)*5,gl)
        return done(p)
    attack("halvard_thrust",176,thrust,4,3,3)
    def charge(a,c):
        """He lowers the spear and runs."""
        far,lean,bob,tr,gl=[(4,0,0,0,0),(0,-2,1,0,0),(-4,-3,2,0,3),(-5,-3,3,0,5),(10,4,1,1,0),(11,5,2,1,0),(10,4,1,1,0),(11,5,2,1,0),(10,4,3,.4,0),(6,2,2,0,0),(5,0,1,0,0)][c]; p=Pose(176,a,walk=(c%4 if 4<=c<8 else None),bob=bob,lean=lean); tip=hold(p,a,far,46,28)
        if tr: streak(p,a,16,far+50,9,tr*.8,(255,206,150))
        if gl: p.star(tip[0]-math.cos(a)*5,tip[1]-math.sin(a)*5,gl,(255,206,150))
        return done(p)
    attack("halvard_charge",176,charge,4,4,3)
    def sweep(a,c):
        t=[-.1,-.16,-.18,-.2,0,.17,.34,.5,.67,.84,1,1.02,1.03][c]; now=a+2*math.pi*t; p=Pose(176,now,bob=2 if c>2 else 1); tip=hold(p,now,8,54,16)
        if 4<c<=10: p.sweep(now-min(2*math.pi*t,2.4),now,64,1,True,.3)
        if c==3: p.star(tip[0],tip[1],5,(255,206,150))
        return done(p)
    attack("halvard_sweep",176,sweep,4,7,2)
    def shove(a,c):
        """The shaft across, and both arms behind it."""
        far,lean,bob,tr=[(6,0,0,0),(2,-2,1,0),(1,-3,2,0),(10,3,1,1),(14,4,1,1),(12,3,1,.4),(7,0,0,0)][c]; p=Pose(128,a,bob=bob,lean=lean); cape(p); x,y=thrust_point(p,a,far); b=a+math.pi/2 if p.view!="side" else a-math.pi/2+.25
        lance(p,x+math.cos(b)*6,y+math.sin(b)*6,b,34,34); w=p.view!="side"; p.arm(-1 if w else 0,x-6*w,y+(0 if w else 4)); p.arm(1 if w else 0,x+6*w,y-(0 if w else 5))
        if tr: p.sweep(a-.7,a+.7,30,tr*.8,False,.3)
        return done(p)
    attack("halvard_shove",128,shove,3,2,2)

def quill():
    """General Quill, the highest tower. A long pale bow, and nothing else. Up close she can only strike with the wood."""
    A.LOOK[0]=look=looks.QUILL; BONE=hx("8c8a92 c8c4c4 f4f0e8")
    def longbow(s,x,y,a,half=14,bend=4.5):
        """x, y is the grip. a is the way the arrow would fly."""
        ux,uy=math.cos(a),math.sin(a); pts=[(x-uy*t*half-ux*bend*t*t,y+ux*t*half-uy*bend*t*t) for t in(i/10-1 for i in range(21))]
        for q,r in zip(pts,pts[1:]): s.ramp(s.line(*q,*r,1.9),BONE,.7-.2*(s.y>(q[1]+1)),0)
        s.ramp(s.line(*pts[0],*pts[-1],1),hx("d8ccb0"),.5,0); s.outline()
    def carry(p,a,step):
        m=-1 if p.view=="down" else 1; s=S(64,64); b=p.bob; side=p.view=="side"; gx,gy=(p.ox+6,p.oy+6+b) if side else (p.ox+m*8,p.oy+1+b); longbow(s,gx,gy,.45 if side else (0 if m>0 else math.pi))
        if not side: p.arm(-m,p.ox-m*6.5,p.oy+4+b)
        (p.far if side else p.parts).append(s); p.arm(0 if side else m,gx,gy)
    walk("quill",64,carry,10.0); m9=[(0,1,1,0,0),(.3,1,0,0,0),(.6,1,0,0,0),(.85,1,0,1,0),(1,1,0,1,1),(1,1,0,1,3),(0,0,0,0,0),(0,0,0,1,0),(0,0,1,0,0)]
    A.shoot("quill_bow",m9,wood_ramp="8c8a92 c8c4c4 f4f0e8"); attack("quill_bow",48,None,6,1,2,4)
    A.shoot("quill_sky",m9,high=True,light=(255,206,150),wood_ramp="8c8a92 c8c4c4 f4f0e8"); attack("quill_sky",48,None,6,1,2,4)
    def staff(p,x,y,a,tip): s=S(p.size,p.size); longbow(s,x+math.cos(a)*tip*.35,y+math.sin(a)*tip*.35,a+math.pi/2,13,3); p.parts.append(s)
    swing("quill_strike",staff,36,140,[(0,10,0,0,0,0),(0,-20,-1,1,0,0),(0,-42,-2,1,0,0),(0,-50,-2,1,0,2),(.3,0,1,0,1,0),(.7,0,2,1,1,0),(1,0,2,1,1,0),(1,8,2,1,.6,0),(1,12,1,1,0,0),(1,26,0,0,0,0)],(4,3,3),size=96)

def assassin():
    A.LOOK[0]=looks.ASSASSIN
    def carry(p,a,step):
        b=p.bob; scarf(p,step)
        if p.view=="side":
            q=p.parts; p.parts=[]; dagger(p,p.ox-5,p.oy+4+b,2.4,-1); p.far+=p.parts; p.parts=q; p.arm(0,p.ox+6,p.oy+3+b); dagger(p,p.ox+7,p.oy+3+b,.5,1)
        else:
            for m in(-1,1): p.arm(m,p.ox+m*7.5,p.oy+3+b); dagger(p,p.ox+m*8,p.oy+4+b,math.pi/2-m*.6,m)
    walk("assassin",64,carry,12.0)
    def stab(a,c):
        far,lean,bob,tr,gl=[(2,-1,1,0,0),(-2,-2,2,0,0),(-3,-2,2,0,3),(10,3,1,1,0),(13,3,1,1,0),(13,3,1,1,0),(11,3,1,.5,0),(8,2,1,0,0),(5,0,0,0,0)][c]
        p=Pose(80,a,bob=bob,lean=lean); scarf(p,c)
        for m in(-1,1):
            x,y=thrust_point(p,a,far-(2 if m<0 else 0)); w=4.5 if p.view!="side" else 2.5; x-=math.sin(a)*w*m; y+=math.cos(a)*w*m*.8
            p.arm(m if p.view!="side" else 0,x,y); dagger(p,x,y,a+.25*m,-m)
            if gl and m>0: p.star(x+math.cos(a)*8,y+math.sin(a)*8,gl)
        if tr: streak(p,a,6,far+10,7,tr)
        return done(p)
    attack("assassin_stab",80,stab,3,3,3)

def king():
    """He only stands. The statue in Greyford is the same picture in stone."""
    n=28; h=len(looks.KING); pal=looks.KING_PAL; stone=dict(k="28283e",a="4a4d66",S="6d7288",W="b4b6b4",R="7d8292",r="5b5f78",q="a5a7a8",y="a5a7a8",G="a5a7a8",e="28283e")
    def paint(s,x0,y0,pal):
        for y,l in enumerate(looks.KING):
            for x,c in enumerate(l+l[::-1]):
                if c==".": continue
                q=(y0+y,x0+x); v=np.array(hx(pal[c])[0],float); s.c[q]=v*(1 if x<14 else .82) if c not in "ke" else v; s.a[q]=True
                if c=="e" and pal is looks.KING_PAL: s.e[q]=(255,74,56,255)
    s=S(n,h+1); paint(s,0,1,pal); s.bulge(4,.9); s.save("malgrave","characters"); canvas("malgrave")
    from draw_art import stones, STONE
    s=S(44,58); stones(s,s.rect(4,38,36,18),90,9,6,.5); s.ramp(s.rect(2,36,40,4),STONE,.85,.3,(0,-.3,.9)); s.ramp(s.rect(2,54,40,3),STONE,.6,.3)
    paint(s,8,1,stone); moss=s.a&(s.y>30)&(np.random.RandomState(4).rand(58,44)>.86); s.ramp(moss,hx("264a3c 356243"),.6,0); s.outline(); s.bulge(4,.8); s.bump(); s.save("statue")

STAR=[(96,12,20),(190,30,34),(255,86,62),(255,206,180)]   # the light of his piece of the star
def malgrave():
    """King Malgrave in the last battle. What he holds is a piece of the star. It turns into the six weapons, so all of them have the same light."""
    global HOT,IRON,BLACK
    old=HOT,IRON,BLACK,A.SHINE; HOT=STAR[2]; A.SHINE=(255,190,170); IRON=hx("14141c 2c2e3c 50566a 949cac dfe2e8"); A.LOOK[0]=looks.MALGRAVE; view=A.view_of
    def lit(p,more=0):
        """The bright edges of the weapon drawn last burn red."""
        s=p.parts[-1]; v=s.c.astype(float).max(2); m=s.a&(v>150-more); p.glow[m]=(*STAR[2],235); q=s.a&(v>95-more)&~m; p.glow[q]=(*STAR[1],130)
    def dress(p):
        b=p.bob; x0,y0=p.ox+p.lean,p.oy+b-1; side=p.view=="side"
        s=S(p.size,p.size); t=(s.y-(y0-5))/20; half=(7 if side else 9)+t*4; X=s.x-(x0-(4 if side else 0))+.5; m=(t>=0)&(t<=1)&(np.abs(X)<half)&~((t>.9)&(np.sin(s.x*1.7)>.35))
        if side: m&=X<3.5
        s.ramp(m,hx("2c0a14 4c121c 8e2029 c23a38"),.66-np.abs(X)*.03-t*.2+np.sin(X*1.2)*.15,.3); s.outline(); (p.parts if p.view=="up" else p.far).append(s)
        s=S(p.size,p.size); D=hx("14121c 20222c 343846 555b6c 8a92a4")
        for k in((-1,1) if not side else (0,)):
            cx,cy=x0+k*7.6-(1 if side else 0)-.5,y0-4; d=((s.x-cx)/5)**2+((s.y-cy)/3.8)**2; s.ramp(d<1,D,.6-(s.y-cy)*.1-(s.x-cx)*k*.02,.4); s.ramp((d<1)&(np.abs(s.y-cy-1)<.6),D,.15,0)
            for dx,dy,ln in((2.5,-2,4.5),(-.5,-3,4),(4,0,3.5)): s.ramp(s.line(cx+k*dx,cy+dy,cx+k*(dx+ln*.55)-(ln*.3 if side else 0),cy+dy-ln,1.4),D,.85,0)
        s.outline(); p.near=getattr(p,"near",[])+[s]
        s=S(p.size,p.size); hy=y0-14   # the crown
        s.ramp(s.rect(round(x0)-5,round(hy),10,2),D,.7,0)
        for dx,h in((-5,5),(-3,3),(-1,8),(0,8),(2,3),(4,5)): s.ramp(s.rect(round(x0)+dx,round(hy)-h,1,h),D,.5+(hy-s.y)*.06,0)
        s.ramp(s.rect(round(x0)-1,round(hy),2,2),hx("8e2029 ff6a4a"),.8,0); s.outline(); p.near.append(s)
    def blade(p,x,y,a,tip):
        """A long sword with a cross of thorns."""
        s=S(p.size,p.size); ux,uy=math.cos(a),math.sin(a); u=(s.x-x)*ux+(s.y-y)*uy; v=-(s.x-x)*uy+(s.y-y)*ux; w=np.minimum(2.2,(tip-u)*.45+.2); w=w+.6*((u.astype(int)%6)==0)*(u<tip-6)
        s.ramp((u>-4)&(u<2)&(np.abs(v)<1),hx("2c0a14 64202a"),.7,0); s.ramp((u>2)&(u<=tip)&(np.abs(v)<=w),IRON,.66+.3*(v<0),0); s.ramp((np.abs(u-2)<1+np.abs(v)*.12)&(np.abs(v)<5.5),IRON,.55,0); s.ramp((np.hypot(u+4.5,v)<1.5),IRON,.7,0); s.outline(); p.parts.append(s)
        m=(u>4)&(u<tip-3)&(np.abs(v)<.7); p.glow[m]=(*STAR[2],255)
    def carry(p,a,step):
        dress(p); sw=[0,1,0,-1][step]; b=p.bob; m=-1 if p.view=="down" else 1
        if p.view=="side": blade(p,p.ox+4+sw,p.oy+5+b,.62,27); p.arm(0,p.ox+4+sw,p.oy+5+b)
        else: p.arm(-m,p.ox-m*8,p.oy+5+b); blade(p,p.ox+m*9,p.oy+5+b,math.pi/2-m*.5,25); p.arm(m,p.ox+m*9,p.oy+5+b)
    walk("malgrave_king",96,carry,7.0)
    def hands(p,a,x,y,back=5):
        if p.view=="side": p.arm(0,x,y)
        else: p.arm(-1,x-math.cos(a)*back,y-math.sin(a)*back); p.arm(1,x,y)
    A.sword_spin("malgrave_spin",STAR,dress,done); t=open(f"{ROOT}/resources/drawings/sword_spin.tres").read()
    attack("malgrave_spin",144,None,3,16,4); q=f"{ROOT}/resources/drawings/malgrave_spin.tres"; t=open(q).read().replace("size = 144","size = 144\ndirections = 4"); open(q,"w").write(t)
    def cone(a,c):
        """The axe comes down, and the ground breaks in front of it."""
        up,lean,bob,tr=[(.3,0,0,0),(.7,-1,0,0),(1,-2,0,0),(1,-2,0,0),(1,-3,0,0),(.45,2,1,1),(0,4,3,1),(0,4,3,.6),(0,4,3,0),(0,3,2,0),(.1,1,1,0)][c]; high=-math.pi/2+(.25 if view(a)=="side" else 0); d=(a-high+math.pi)%(2*math.pi)-math.pi; now=high+d*(1-up) if view(a)!="up" else a
        p=Pose(176,a,bob=bob,lean=lean); dress(p); far=8 if up<.9 else 4; x,y=p.ox+math.cos(now)*far+p.lean/2,p.oy+math.sin(now)*far*.85+p.bob*.5; greataxe(p,x,y,now,42,.9); lit(p); hands(p,now,x,y)
        if c in(3,4): p.star(x+math.cos(now)*38,y+math.sin(now)*38,3 if c==3 else 5,STAR[3])
        if tr and abs(d)>.3 and c==5: p.sweep(high,now,52,tr,True,.5)
        if tr and c>5: streak(p,a,14,60,12,tr*.7,STAR[2])
        return done(p)
    attack("malgrave_axe",176,cone,5,2,4)
    def thrust(a,c):
        far,lean,bob,tr,gl=[(6,0,0,0,0),(2,-1,1,0,0),(-3,-2,1,0,0),(-5,-3,2,0,3),(12,2,1,1,0),(17,3,1,1,0),(18,4,1,1,0),(16,3,1,.5,0),(11,2,1,0,0),(6,0,0,0,0)][c]; p=Pose(208,a,bob=bob,lean=lean); dress(p); x,y=thrust_point(p,a,far); front=66
        s=S(208,208); ux,uy=math.cos(a),math.sin(a); u=(s.x-x)*ux+(s.y-y)*uy; v=-(s.x-x)*uy+(s.y-y)*ux; n=front-18; s.ramp((u>=-22)&(u<=n)&(np.abs(v)<=1),BLACK,.5+.25*(v<0),0); s.ramp((np.abs(u-n)<1.3)&(np.abs(v)<5),IRON,.6,0); s.ramp((u>n+1)&(u<=front)&(np.abs(v)<=np.minimum((front-u)*.4+.2,3.4)),IRON,.66+.3*(v<0),0); s.outline(); p.parts.append(s); lit(p); hands(p,a,x,y,8)
        if tr: streak(p,a,34,far+68,5,tr,STAR[3])
        if gl: p.star(x+ux*(front-5),y+uy*(front-5),gl,STAR[3])
        return done(p)
    attack("malgrave_spear",208,thrust,4,3,3)
    def stab(a,c):
        far,lean,bob,tr,gl=[(2,-1,1,0,0),(-2,-2,2,0,0),(-4,-3,2,0,0),(-5,-3,3,0,4),(10,3,1,1,0),(14,4,1,1,0),(14,4,1,1,0),(12,3,1,.5,0),(8,2,1,0,0),(5,0,0,0,0)][c]; p=Pose(112,a,bob=bob,lean=lean); dress(p)
        for m in(-1,1):
            x,y=thrust_point(p,a,far-(2 if m<0 else 0)); w=5 if p.view!="side" else 3; x-=math.sin(a)*w*m; y+=math.cos(a)*w*m*.8; p.arm(m if p.view!="side" else 0,x,y); dagger(p,x,y,a+.25*m,-m,17); lit(p,20)
            if gl and m>0: p.star(x+math.cos(a)*14,y+math.sin(a)*14,gl,STAR[3])
        if tr: streak(p,a,6,far+19,9,tr,STAR[2])
        return done(p)
    attack("malgrave_dagger",112,stab,4,3,3)
    def strung(p,s,x,y,a,half,bend,pull):
        ux,uy=math.cos(a),math.sin(a); pts=[(x-uy*t*half-ux*bend*t*t,y+ux*t*half-uy*bend*t*t) for t in(i/10-1 for i in range(21))]; w=S(p.size,p.size)
        for q,r in zip(pts,pts[1:]): w.ramp(w.line(*q,*r,2.3),IRON,.8-.25*(w.y>q[1]+1),0)
        w.outline(); n=(x-ux*pull,y-uy*pull)
        for q in(pts[0],pts[-1]): m=s.line(*q,*n,1.1); s.ramp(m,hx("ff9a80"),.5,0); p.glow[m]=(*STAR[2],200)
        p.parts+=[s,w]; lit(p); return n
    def volley(a,c):
        """Into the air, like the hunter. One arrow after the other."""
        pull,arrow,bob,gl=[(0,1,0,0),(.5,1,1,0),(1,1,1,2),(1,1,1,4),(0,0,0,0),(1,1,1,1),(0,0,0,0),(1,1,1,1),(0,0,0,0),(1,1,1,1),(0,0,0,0),(0,0,1,0)][c]; p=Pose(112,a,bob=bob); dress(p); aim=-.8+a*.25 if p.view=="side" else a; ux,uy=math.cos(aim),math.sin(aim); r=dict(side=11,down=8,up=10)[p.view]; gx,gy=p.ox+ux*r,p.oy+uy*r-1
        main=-1 if p.view=="down" else 1; p.arm(-main if p.view!="side" else 0,gx,gy); n=strung(p,S(112,112),gx,gy,aim,15,4+3*pull,5+6*pull)
        if arrow: s=S(112,112); A.draw_arrow(s,*n,aim,17); m=s.a.copy(); s.outline(); p.parts.append(s); p.glow[m]=(*STAR[3],255)
        p.arm(main if p.view!="side" else 0,*(n if arrow else (p.ox-ux*3,p.oy+2)))
        if gl: p.star(n[0]+ux*17,n[1]+uy*17,gl,STAR[3])
        return done(p)
    attack("malgrave_bow",112,volley,4,7,1)
    def bolt(a,c):
        back,lean,bob,gl=[(0,0,0,0),(0,0,0,0),(0,-1,1,0),(0,-1,1,2),(0,-1,1,4),(0,-1,1,6),(5,-3,2,0),(4,-2,2,0),(2,-1,1,0),(0,0,0,0)][c]; p=Pose(128,a,bob=bob,lean=lean); dress(p); ux,uy=math.cos(a),math.sin(a); x,y=thrust_point(p,a,9-back); s=S(128,128); u=(s.x-x)*ux+(s.y-y)*uy; v=-(s.x-x)*uy+(s.y-y)*ux
        s.ramp((u>-12)&(u<12)&(np.abs(v)<2),BLACK,.5+.25*(v<0),0); s.ramp((u>-12)&(u<-5)&(np.abs(v)<2.8),BLACK,.4,0); s.outline(); p.parts.append(s); n=strung(p,S(128,128),x+ux*12,y+uy*12,a,13,5 if c<6 else 2,12 if c<6 else 4)
        if c<6: s=S(128,128); A.draw_arrow(s,*n,a,20); m=s.a.copy(); s.outline(); p.parts.append(s); p.glow[m]=(*STAR[2 if c<3 else 3],255)
        hands(p,a,x,y,7)
        if gl: p.star(x+ux*20,y+uy*20,gl,STAR[3])
        if c==6: streak(p,a,20,60,7,1,STAR[2])
        return done(p)
    attack("malgrave_crossbow",128,bolt,6,1,3); HOT,IRON,BLACK,A.SHINE=old

PARTS=dict(malgrave=malgrave,quill=quill,halvard=halvard,crake=crake,king=king,soldier=soldier,captain=captain,pikeman=pikeman,shieldbearer=shieldbearer,archer=archer,assassin=assassin,rowan=rowan,wenna=wenna,garrick=garrick,northstar=northstar,fenwood=fenwood,general=general,brode=brode,vane=vane)
if __name__=="__main__":
    for name in (sys.argv[1:] or PARTS): PARTS[name]()
