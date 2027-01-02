"""Draws The Avenger, the weapon of the crystal: the hunter with six shapes of it. Everything has the same green light.

    python3 tools/art/draw_avenger.py          # all shapes
    python3 tools/art/draw_avenger.py axe      # only this one

It uses the movements of draw_actions.py and the weapons of draw_army.py, and it writes the .tres files for Godot, too.
"""
import sys, math, numpy as np
import draw_actions as A, draw_army as B
from draw_art import S, hx, ROOT
from draw_actions import Pose, GREENS, AMBER, view_of
from draw_army import attack, done, streak, thrust_point, dagger
from looks import EIRAN
A.LOOK[0]=EIRAN; A.SHINE=GREENS[3]; B.SHINE=GREENS[3]; B.HOT=GREENS[2]
A.STEEL=hx("20403c 3f7468 7fb8a4 c4ecd8 ffffff"); B.IRON=hx("16302e 2e5a52 5f9a88 a8dcc4 f0fff6"); A.EMBER=GREENS[2]; A.AMBER=GREENS[3]

OLD_SWEEP=Pose.sweep
def sweep(p,*rest):
    """The trail of the blade, in green."""
    before=p.glow; p.glow=np.zeros_like(before); OLD_SWEEP(p,*rest); new=p.glow; al=new[...,3]; p.glow=before; m=al>0
    p.glow[m]=np.dstack([np.array(GREENS)[np.digitize(al,[100,200,230])],al]).astype(np.uint8)[m]
Pose.sweep=sweep
def lit(p,more=0):
    """The bright edges of the weapon drawn last shine green."""
    s=p.parts[-1]; v=s.c.astype(float).max(2); m=s.a&(v>190-more); p.glow[m]=(*GREENS[3],190); q=s.a&(v>110-more)&~m; p.glow[q]=(*GREENS[2],95)
def hands(p,a,x,y,back=5):
    if p.view=="side": p.arm(0,x,y)
    else: p.arm(-1,x-math.cos(a)*back,y-math.sin(a)*back); p.arm(1,x,y)
def blade(p,x,y,a,tip,shine=None):
    Pose.sword(p,x,y,a,tip,shine); lit(p)
def again(name,size):
    """The .tres file for a sheet that draw_actions.py already knows."""
    attack(name,size,None,*A_PARTS[name.split("avenger_")[1]])
A_PARTS=dict(sword_light=(2,3,3),sword_heavy=(5,4,4))

def sword():
    real=Pose.sword; Pose.sword=lambda p,x,y,a,tip,shine=None:(real(p,x,y,a,tip,shine),lit(p))[0]; old=A.swing
    def named(name,*rest): old(name.replace("hunter_","avenger_"),*rest)
    A.swing=named; A.sword_light(); A.sword_heavy(); A.swing=old; again("avenger_sword_light",84); again("avenger_sword_heavy",84)
    Pose.sword=real; guard("avenger_sword_guard",lambda p,x,y,a:blade(p,x,y,a,19))

def axe_at(p,x,y,a,tip):
    """One wide blade on a long shaft, with the light of the crystal in the middle."""
    s=S(p.size,p.size); ux,uy=math.cos(a),math.sin(a); X,Y=s.x-x,s.y-y; u=X*ux+Y*uy; v=-X*uy+Y*ux; side=1 if ux>=0 else -1; v=v*side; mid=tip-7
    s.ramp((u>=-9)&(u<=tip-1)&(np.abs(v)<1.1),B.WOODEN,.6+.15*(v<0),0)
    cut=(np.abs(u-mid)<=2+np.abs(v)*.62)&(v>=1)&(np.hypot((u-mid)*.9,v)<=11); s.ramp(cut,B.IRON,.5+.1*(v<4),.2); s.ramp(cut&(np.hypot((u-mid)*.9,v)>9),B.IRON,.98,0)
    s.ramp((np.abs(u-mid)<=2.2)&(v<=-1)&(v>-5),B.IRON,.55,0); s.ramp((np.abs(u-mid)<=2.6)&(np.abs(v)<=2),B.IRON,.4,0); s.outline(); p.parts.append(s); lit(p)
    m=cut&(np.abs(u-mid)<1+np.abs(v)*.1)&(v>2)&(v<7.5); p.glow[m]=(*GREENS[2],230)
def axe():
    B.swing("avenger_axe_light",axe_at,46,150,[(0,10,0,0,0,0),(0,-25,-1,1,0,0),(0,-46,-2,1,0,2),(.3,0,1,0,1,0),(.7,0,2,1,1,0),(1,0,3,2,1,0),(1,8,3,2,.6,0),(1,12,2,1,.3,0),(1,24,0,0,0,0)],(3,3,3),size=112,extra=lambda p,a,m:None)
    def cone(a,c):
        """It comes down, and the ground breaks in front of it."""
        up,lean,bob,tr=[(.3,0,0,0),(.7,-1,0,0),(1,-2,0,0),(1,-2,0,0),(1,-3,0,0),(.45,2,1,1),(0,4,3,1),(0,4,3,.6),(0,4,3,0),(0,3,2,0),(.1,1,1,0)][c]; high=-math.pi/2+(.25 if view_of(a)=="side" else 0); d=(a-high+math.pi)%(2*math.pi)-math.pi; now=high+d*(1-up) if view_of(a)!="up" else a
        p=Pose(144,a,bob=bob,lean=lean); far=8 if up<.9 else 4; x,y=p.ox+math.cos(now)*far+p.lean/2,p.oy+math.sin(now)*far*.85+p.bob*.5; axe_at(p,x,y,now,36); hands(p,now,x,y)
        if c in(3,4): p.star(x+math.cos(now)*32,y+math.sin(now)*32,3 if c==3 else 5,GREENS[3])
        if tr and abs(d)>.3 and c==5: p.sweep(high,now,46,tr,True,.5)
        if tr and c>5: streak(p,a,14,54,11,tr*.7,GREENS[2])
        return done(p)
    attack("avenger_axe_heavy",144,cone,5,2,4)
    guard("avenger_axe_guard",lambda p,x,y,a:axe_at(p,x-math.cos(a)*6,y-math.sin(a)*6,a,30))

def spear_at(p,x,y,a,front=46,back=18):
    s=S(p.size,p.size); ux,uy=math.cos(a),math.sin(a); u=(s.x-x)*ux+(s.y-y)*uy; v=-(s.x-x)*uy+(s.y-y)*ux; n=front-13; I=B.IRON
    s.ramp((u>=-back)&(u<=n)&(np.abs(v)<=.8),B.WOODEN,.6+.25*(v<0),0); s.ramp((np.abs(u-n)<1.2)&(np.abs(v)<3.6),I,.6,0)
    s.ramp((u>n+1)&(u<=front)&(np.abs(v)<=np.minimum((front-u)*.42+.2,2.7)),I,.66+.3*(v<0),0); s.outline(); p.parts.append(s); lit(p)
def spear():
    def thrust(a,c):
        far,lean,bob,tr,gl=[(5,0,0,0,0),(0,-1,1,0,0),(-4,-2,1,0,3),(12,2,1,1,0),(17,3,1,1,0),(18,4,1,1,0),(15,3,1,.5,0),(10,2,1,0,0),(6,0,0,0,0)][c]; p=Pose(160,a,bob=bob,lean=lean); x,y=thrust_point(p,a,far); spear_at(p,x,y,a); hands(p,a,x,y,8)
        if tr: streak(p,a,26,far+50,5,tr,GREENS[3])
        if gl: p.star(x+math.cos(a)*42,y+math.sin(a)*42,gl,GREENS[3])
        return done(p)
    attack("avenger_spear_light",160,thrust,3,3,3)
    B.swing("avenger_spear_heavy",lambda p,x,y,a,tip:spear_at(p,x,y,a,tip,18),62,170,[(0,20,0,0,0,0),(0,-15,-1,1,0,0),(0,-40,-2,1,0,0),(0,-50,-2,2,0,4),(.25,0,1,0,1,0),(.55,0,2,1,1,0),(.85,0,3,2,1,0),(1,0,3,2,1,0),(1,6,3,2,.6,0),(1,10,2,1,.3,0),(1,20,0,0,0,0)],(4,4,3),size=144,extra=lambda p,a,m:None)
    guard("avenger_spear_guard",lambda p,x,y,a:spear_at(p,x,y,a,28,14))

def daggers():
    def other(p,a,m):
        """The second knife waits close to him."""
        if p.view!="side": dagger(p,p.ox+m*7,p.oy+3+p.bob,a+.9*m,m,11); lit(p); p.arm(m,p.ox+m*6.5,p.oy+3+p.bob)
    def knife(p,x,y,a,tip): dagger(p,x,y,a,1,tip*.72); lit(p)
    B.swing("avenger_daggers_light",knife,28,120,[(0,0,0,0,0,0),(0,-30,-1,1,0,0),(.35,0,1,0,1,0),(.75,0,2,1,1,0),(1,0,2,1,1,0),(1,10,1,1,.5,0),(1,20,0,0,0,0)],(2,3,2),size=84,extra=other)
    def stab(a,c):
        far,lean,bob,tr,gl=[(2,-1,1,0,0),(-2,-2,2,0,0),(-5,-3,3,0,4),(10,3,1,1,0),(14,4,1,1,0),(14,4,1,1,0),(12,3,1,.5,0),(8,2,1,0,0),(5,0,0,0,0)][c]; p=Pose(96,a,bob=bob,lean=lean)
        for m in(-1,1):
            x,y=thrust_point(p,a,far-(2 if m<0 else 0)); w=4.5 if p.view!="side" else 2.5; x-=math.sin(a)*w*m; y+=math.cos(a)*w*m*.8; p.arm(m if p.view!="side" else 0,x,y); dagger(p,x,y,a+.25*m,-m,13); lit(p)
            if gl and m>0: p.star(x+math.cos(a)*11,y+math.sin(a)*11,gl,GREENS[3])
        if tr: streak(p,a,6,far+16,8,tr,GREENS[2])
        return done(p)
    attack("avenger_daggers_heavy",96,stab,3,3,3)
    def whirl(a,c):
        """Three full turns with both blades."""
        t=[-.1,-.2][c] if c<2 else (c-2)/6 if c<20 else 3+[.02,.04][c-20]; now=a+2*math.pi*t; now=(now+math.pi)%(2*math.pi)-math.pi; p=Pose(112,now,bob=2)
        for k in(0,math.pi):
            x,y=p.ox+math.cos(now+k)*9,p.oy+math.sin(now+k)*7.5+p.bob*.5; dagger(p,x,y,now+k,1,16); lit(p); p.arm(0 if p.view=="side" else (1 if math.cos(now+k)>0 else -1),x,y)
        if 2<=c<20: p.sweep(now-1.7,now,46,1,True,.5); p.sweep(now-1.7+math.pi,now+math.pi,46,1,True,.5)
        return done(p)
    attack("avenger_daggers_whirl",112,whirl,2,18,2)
    def crossed(p,x,y,a):
        dagger(p,x,y,a,1,13); lit(p); dagger(p,2*p.ox-x+math.cos(p.a)*12,y if p.view!="side" else 2*p.oy-y,math.pi-a if p.view!="side" else -a,-1,13); lit(p)
    guard("avenger_daggers_guard",crossed)

def bow():
    real=A.draw_arrow
    def shoot(name,moments,parts):
        A.shoot(name,moments,False,"1d4a40 3f9a78 a4ecc4"); q=f"{ROOT}/resources/drawings/{name}.tres"; attack(name,48,None,*parts,steps=4)
    shoot("avenger_bow_light",[(0,1,1,0,0),(.35,1,0,0,0),(.75,1,0,0,0),(1,1,0,0,1),(0,0,0,0,0),(0,0,0,0,0),(0,0,1,0,0)],(4,1,2))
    shoot("avenger_bow_heavy",[(0,1,1,0,0),(.3,1,0,1,0),(.6,1,0,1,0),(.85,1,0,1,1),(1,1,0,1,2),(1,1,0,1,3),(0,0,0,0,0),(0,0,0,1,0),(0,0,1,0,0)],(6,1,2))

def crossbow():
    def bolt(a,c):
        back,lean,bob,gl=[(0,0,0,0),(0,0,0,0),(0,-1,1,0),(0,-1,1,2),(0,-1,1,4),(5,-3,2,0),(4,-2,2,0),(2,-1,1,0),(0,0,0,0)][c]; p=Pose(96,a,bob=bob,lean=lean); ux,uy=math.cos(a),math.sin(a); x,y=thrust_point(p,a,8-back); s=S(96,96); u=(s.x-x)*ux+(s.y-y)*uy; v=-(s.x-x)*uy+(s.y-y)*ux; loaded=1<=c<5
        s.ramp((u>-9)&(u<10)&(np.abs(v)<1.7),B.WOODEN,.5+.25*(v<0),0); s.ramp((u>-9)&(u<-4)&(np.abs(v)<2.5),B.WOODEN,.4,0); s.outline(); p.parts.append(s)
        gx,gy=x+ux*9,y+uy*9; bend=5 if loaded else 2; half=10; pts=[(gx-uy*t*half-ux*bend*t*t,gy+ux*t*half-uy*bend*t*t) for t in(i/10-1 for i in range(21))]; w=S(96,96); k=S(96,96)
        for q,r in zip(pts,pts[1:]): w.ramp(w.line(*q,*r,2.1),B.IRON,.8-.25*(w.y>q[1]+1),0)
        w.outline(); n=(gx-ux*(10 if loaded else 3),gy-uy*(10 if loaded else 3))
        for q in(pts[0],pts[-1]): m=k.line(*q,*n,1.1); k.ramp(m,hx("c8ffe0"),.5,0); p.glow[m]=(*GREENS[2],160)
        p.parts+=[k,w]; lit(p)
        if loaded: s=S(96,96); A.draw_arrow(s,*n,a,16); m=s.a.copy(); s.outline(); p.parts.append(s); p.glow[m]=(*GREENS[2 if c<3 else 3],220)
        hands(p,a,x,y,6)
        if gl: p.star(x+ux*16,y+uy*16,gl,GREENS[3])
        if c==5: streak(p,a,16,46,6,1,GREENS[2])
        return done(p)
    attack("avenger_crossbow",96,bolt,5,1,3)

def guard(name,hold):
    """Like the guard of the sword, with another weapon across the body."""
    size=72
    def draw(a,c):
        parry=c<4; p=Pose(size,a,walk=c%4,bob=0); ux,uy=math.cos(a),math.sin(a); cx,cy=p.ox+ux*8,p.oy+uy*7+p.bob*.5-1
        side=1 if p.view=="side" else (-1 if p.view=="down" else 1); gx,gy=(-uy*side,ux*side) if p.view!="up" else (-uy,ux)
        across=math.atan2(-gy,-gx)+.25*(1 if p.view=="side" else -1)*(1 if p.view!="up" else -1); x,y=cx+gx*7,cy+gy*7
        if p.view!="side": p.arm(1 if gx<0 else -1,cx-gx*4,cy-gy*4)
        hold(p,x,y,across); p.arm(-1 if gx<0 else 1,x,y)
        if parry:
            X,Y=p.f.x-p.ox,p.f.y-p.oy; d=np.abs((np.arctan2(Y,X)-a+math.pi)%(2*math.pi)-math.pi); r=np.hypot(X,Y)
            m=(np.abs(r-16)<.7)&(d<1.1); p.glow[m]=(*GREENS[2],230); m=(np.abs(r-17.2)<.7)&(d<.6); p.glow[m]=(*GREENS[3],140)
        return done(p)
    attack(name,size,draw,1,1,0,steps=4)

def icons():
    """The six shapes as small pictures for the corner of the screen, 16 pixels each."""
    from draw_art import ROOT as R
    from PIL import Image
    row=Image.new("RGBA",(96,16))
    for i,kind in enumerate(("sword","axe","spear","daggers","bow","crossbow")):
        p=Pose(40,0,bare=True); p.body=S(40,40); a=-math.pi/4; x,y=14.5,25.5
        if kind=="sword": Pose.sword(p,x,y,a,15)
        elif kind=="axe":
            s=S(40,40); s.ramp(s.line(14,26,25,15,1.9),B.WOODEN,.7,0); cut=(np.hypot(s.x-20.5,s.y-14.5)<6)&(s.x-s.y<7)&(s.y+s.x<39)&(np.hypot(s.x-25,s.y-21)>5)
            s.ramp(cut,B.IRON,.6,0); s.ramp(cut&(np.hypot(s.x-20.5,s.y-14.5)>4.6),B.IRON,.95,0); s.outline(); p.parts.append(s)
        elif kind=="spear": spear_at(p,x+1,y-1,a,15,3)
        elif kind=="daggers": dagger(p,17,26,-math.pi/2-.25,-1,12); dagger(p,23,26,-math.pi/2+.25,1,12)
        else:
            s=S(40,40); q=[(20+5*math.cos(t)-2,20+7*math.sin(t)) for t in np.linspace(-1.5,1.5,15)]
            for u,v in zip(q,q[1:]): s.ramp(s.line(*u,*v,1.8),B.IRON,.8,0)
            s.ramp(s.line(*q[0],*q[-1],1),hx("c8ffe0"),.5,0)
            if kind=="crossbow": s.ramp(s.line(13,20,26,20,2.2),B.WOODEN,.7,0)
            A.draw_arrow(s,13,20,0,12); s.outline(); p.parts.append(s)
        out=S(40,40)
        for s in p.parts: out.c[s.a]=s.c[s.a]; out.a|=s.a
        row.paste(Image.fromarray(np.dstack([out.c.clip(0,255),out.a*255]).astype(np.uint8)).crop((12,12,28,28)),(i*16,0))
    row.save(R+"/art/ui/avenger_shapes.png")

PARTS=dict(icons=icons,sword=sword,axe=axe,spear=spear,daggers=daggers,bow=bow,crossbow=crossbow)
if __name__=="__main__":
    for name in (sys.argv[1:] or PARTS): PARTS[name]()
