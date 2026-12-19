"""Layered humanoid sheets (body / outfit / hair) + monster sheets.
Sheet: 12 cols x 3 rows of 24x32 frames. rows: down, up, side(right). cols:
 0-1 idle, 2-5 walk, 6-8 attack, 9 hurt, 10 dead, 11 sit."""
from pix import *
FW,FH=24,32
SK={'human':'skin1','human2':'skin2','elf':'skin3','dwarf':'skin1','goblin':'gob'}

def pose(col):
    p=dict(bob=0,ll=0,rl=0,la=0,ra=0,lean=0,atk=None,kind='norm')
    if col==1: p['bob']=1
    if col==2: p.update(ll=-1,rl=1,la=1,ra=-1)
    if col==3: p.update(bob=1)
    if col==4: p.update(ll=1,rl=-1,la=-1,ra=1)
    if col==5: p.update(bob=1)
    if col==6: p.update(atk=0,lean=-1)
    if col==7: p.update(atk=1,lean=1,ll=-1,rl=1)
    if col==8: p.update(atk=2,lean=1)
    if col==9: p.update(kind='hurt',lean=-1,bob=0)
    if col==10: p.update(kind='dead')
    if col==11: p.update(kind='sit')
    return p

class Geo:
    def __init__(s,bt):
        s.dwarf=bt=='dwarf'; s.elf=bt=='elf'
        s.tw=10 if s.dwarf else (7 if s.elf else 8)
        s.foot=29
        s.legh=3 if s.dwarf else 5
        s.toph=7
        s.ty=s.foot-s.legh-s.toph
        s.hh=10; s.hw=10
        s.hy=s.ty-s.hh+1
        s.cx=12

def legs(c,g,p,d,skin,cl,boot,bootd):
    """Draw legs with pants colours cl (ramp) or skin if None, boots ramp."""
    fy=g.foot
    r=cl or skin
    def leg(x,w,lift,forward=0):
        y0=g.ty+g.toph-1
        h=g.legh-max(0,lift)
        c.rect(x,y0,w,h+1,r[2])
        c.vline(x+w-1,y0,h+1,r[1])
        c.rect(x,y0+h,w,1,boot[2]); c.rect(x,y0+h+1-0,w,1,boot[1])
        c.set(x,y0+h,boot[3])
    if d==2:
        # side-on: legs step forward/back
        x=g.cx-2
        lx=x-p['ll']*2; rx=x+p['ll']*2
        leg(lx,3,0 if p['ll']<=0 else 1); leg(rx,3,0 if p['ll']>=0 else 1)
    else:
        w=g.tw//2-1 if g.tw>=8 else 3
        leg(g.cx-g.tw//2+(0 if g.tw%2==0 else 0),w,max(0,p['ll'])); leg(g.cx+g.tw//2-w,w,max(0,p['rl']))

def torso(c,g,p,d,cl,trim=None,belt=None,skirt=False,lean=0):
    x=g.cx-g.tw//2+lean; y=g.ty+p['bob']
    w=g.tw;h=g.toph
    c.rect(x,y,w,h,cl[2])
    c.rect(x,y,w,1,cl[3])
    c.vline(x,y,h,cl[3]); c.vline(x+w-1,y,h,cl[1])
    c.hline(x,y+h-1,w,cl[1])
    if d==0 and trim:
        c.vline(g.cx+lean,y,h-1,trim[3]); c.set(g.cx-1+lean,y,trim[4 if len(trim)>4 else 3])
    if belt:
        c.hline(x,y+h-3,w,belt[1]); c.set(g.cx+lean,y+h-3,R['gold'][3])
    if skirt:
        h2=g.legh+1
        for j in range(h2):
            wx=w+min(2,j)
            c.hline(g.cx-wx//2+lean,y+h-1+j,wx,cl[2] if j<h2-1 else cl[1])
            c.set(g.cx-wx//2+lean,y+h-1+j,cl[3]); c.set(g.cx-wx//2+wx-1+lean,y+h-1+j,cl[1])

def arms(c,g,p,d,cl,skin,lean=0):
    y=g.ty+p['bob']+1
    if d==2:
        ax=g.cx-1+lean+p['la']*2
        if p['atk'] is not None:
            # thrust forward
            ax=g.cx+2+p['atk']*2; 
            c.rect(ax,y+1,3,2,cl[2]); c.rect(ax+3,y+1,2,2,skin[3])
            return
        c.rect(ax,y,3,5,cl[2]); c.vline(ax+2,y,5,cl[1]); c.rect(ax,y+5,3,1,skin[3])
    else:
        lx=g.cx-g.tw//2-2+lean; rx=g.cx+g.tw//2+lean
        ly=y+p['la']*1; ry=y+p['ra']*1
        if p['atk'] is not None:
            if d==0: ry=y+p['atk']*2
            else: ry=y-p['atk']
        c.rect(lx,ly,2,5,cl[2]); c.vline(lx,ly,5,cl[3]); c.hline(lx,ly+5,2,skin[3])
        c.rect(rx,ry,2,5,cl[2]); c.vline(rx+1,ry,5,cl[1]); c.hline(rx,ry+5,2,skin[3])

def head(c,g,p,d,skin,eye='#241c2c'):
    x=g.cx-g.hw//2+p['lean']; y=g.hy+p['bob']
    s=skin
    c.rect(x+1,y,g.hw-2,g.hh,s[3]); c.rect(x,y+1,g.hw,g.hh-2,s[3])
    c.vline(x+g.hw-1,y+1,g.hh-2,s[2]); c.hline(x+1,y+g.hh-1,g.hw-2,s[2])
    c.hline(x+2,y+1,4,s[4])
    e=hexc(eye)
    if d==0:
        c.rect(x+2,y+5,1,2,e); c.rect(x+g.hw-3,y+5,1,2,e)
        c.set(x+2,y+8,s[2]);c.set(x+g.hw-3,y+8,s[2])
        c.hline(x+g.hw//2-1,y+8,2,s[1])
    elif d==2:
        c.rect(x+g.hw-3,y+5,1,2,e)
        c.set(x+g.hw-1,y+6,s[4]); c.hline(x+g.hw-4,y+8,2,s[1])
    if g.elf:
        if d==0:
            c.set(x-1,y+4,s[3]);c.set(x-2,y+3,s[3]);c.set(x-1,y+5,s[2])
            c.set(x+g.hw,y+4,s[3]);c.set(x+g.hw+1,y+3,s[3]);c.set(x+g.hw,y+5,s[2])
        elif d==2:
            c.set(x+3,y+4,s[2]);c.set(x+2,y+3,s[3]);c.set(x+1,y+2,s[3])
        else:
            c.set(x-1,y+4,s[2]);c.set(x-2,y+3,s[2]);c.set(x+g.hw,y+4,s[2]);c.set(x+g.hw+1,y+3,s[2])

def lying(c,skin,cl,hair=None):
    """dead / sleeping pose, side-lying."""
    y=24
    if cl:
        c.rect(6,y,11,5,cl[2]);c.hline(6,y,11,cl[3]);c.hline(6,y+4,11,cl[1])
    if skin:
        c.rect(16,y-1,6,6,skin[3]);c.hline(16,y+4,6,skin[2])
        c.rect(2,y+1,4,3,skin[2])
    if hair:
        c.rect(19,y-2,4,7,hair[2]);c.vline(22,y-1,5,hair[1])

def draw_body(bt,skin):
    S=C(FW*12,FH*3); g=Geo('dwarf' if bt=='dwarf' else ('elf' if bt=='elf' else 'human'))
    sk=R[skin]
    for d in range(3):
        for col in range(12):
            f=C(FW,FH);p=pose(col)
            if p['kind']=='dead': lying(f,sk,None)
            elif p['kind']=='sit':
                p2=dict(p);p2['bob']=3
                head(f,g,p2,d,sk)
            else:
                legs(f,g,p,d,sk,None,sk,sk); arms(f,g,p,d,sk,sk,p['lean'])
                c=sk; x=g.cx-g.tw//2+p['lean']
                f.rect(x,g.ty+p['bob'],g.tw,g.toph,c[2])
                head(f,g,p,d,sk)
            f.outline()
            if p['kind']=='hurt':
                for i in range(len(f.p)):
                    q=f.p[i]
                    if q: f.p[i]=(min(255,q[0]+40),q[1],q[2],q[3])
            S.blit(f,col*FW,d*FH)
    return S

OUTFITS={
 'rags':   dict(cl='brown',pants='thatch',boot='brown',torn=True),
 'tunic_green':dict(cl='green',pants='brown',boot='wood',belt='wood'),
 'tunic_blue':dict(cl='blue',pants='gray',boot='wood',belt='wood'),
 'tunic_red':dict(cl='red',pants='brown',boot='wood',belt='brown'),
 'tunic_gray':dict(cl='gray',pants='brown',boot='wood',belt='wood'),
 'leather':dict(cl='wood',pants='brown',boot='dwood',belt='black',trim='gold',strap=True),
 'hunter':dict(cl='leaf_a',pants='brown',boot='wood',belt='wood',cape='green',strap=True),
 'chain':dict(cl='iron',pants='gray',boot='iron',belt='wood',mail=True,tabard='red'),
 'guard':dict(cl='iron',pants='blue',boot='dwood',belt='wood',mail=True,tabard='blue',helm='iron'),
 'robe_mage':dict(cl='purple',pants=None,boot='dwood',skirt=True,trim='gold',hood=False),
 'robe_student':dict(cl='blue',pants=None,boot='wood',skirt=True,trim='white'),
 'robe_master':dict(cl='teal',pants=None,boot='wood',skirt=True,trim='gold',belt='wood'),
 'robe_priest':dict(cl='white',pants=None,boot='wood',skirt=True,trim='red',belt='red'),
 'apron':dict(cl='plaster',pants='brown',boot='wood',apron='wood'),
 'smith':dict(cl='gray',pants='black',boot='dwood',apron='dwood'),
 'noble':dict(cl='purple',pants='black',boot='black',trim='gold',belt='gold',cape='red'),
 'dress_red':dict(cl='red',pants=None,boot='brown',skirt=True,belt='brown'),
 'dress_green':dict(cl='green',pants=None,boot='brown',skirt=True,belt='thatch'),
 'dress_blue':dict(cl='blue',pants=None,boot='brown',skirt=True,belt='white'),
 'outlaw':dict(cl='black',pants='brown',boot='black',belt='wood',cape='black',mask=True,strap=True),
}

def draw_outfit(name,bt):
    o=OUTFITS[name]; S=C(FW*12,FH*3); g=Geo(bt)
    cl=R[o['cl']];pants=R[o['pants']] if o.get('pants') else None
    boot=R[o['boot']];trim=R[o['trim']] if o.get('trim') else None
    belt=R[o['belt']] if o.get('belt') else None
    for d in range(3):
        for col in range(12):
            f=C(FW,FH);p=pose(col)
            if p['kind']=='sit': S.blit(f,col*FW,d*FH);continue
            if p['kind']=='dead':
                lying(f,None,cl); f.outline(); S.blit(f,col*FW,d*FH);continue
            lean=p['lean']
            if o.get('cape') and d!=0:
                ca=R[o['cape']]
                x=g.cx-g.tw//2-1 if d==1 else g.cx-g.tw//2-2
                f.rect(x,g.ty+p['bob'],g.tw+2 if d==1 else 5,g.toph+g.legh-1,ca[2]); f.vline(x,g.ty+p['bob'],g.toph+g.legh-1,ca[3])
            legs(f,g,p,d,R['skin1'],pants or cl,boot,boot)
            torso(f,g,p,d,cl,trim,belt,o.get('skirt',False),lean)
            x=g.cx-g.tw//2+lean;y=g.ty+p['bob']
            if o.get('mail'):
                for j in range(1,g.toph-1):
                    for i in range(g.tw):
                        if (i+j)%2==0: f.set(x+i,y+j,cl[3])
            if o.get('tabard') and d!=1:
                tb=R[o['tabard']]
                f.rect(g.cx-2+lean,y+1,4,g.toph+1,tb[2]);f.vline(g.cx-2+lean,y+1,g.toph+1,tb[3])
                f.set(g.cx+lean,y+3,R['gold'][3])
            if o.get('apron') and d!=1:
                tb=R[o['apron']]
                f.rect(x+1,y+1,g.tw-2,g.toph+1,tb[2]);f.hline(x+1,y+1,g.tw-2,tb[3])
            if o.get('strap') and d!=1:
                for i in range(g.tw):
                    f.set(x+i,y+i*(g.toph-1)//max(1,g.tw-1),R['dwood'][3])
            if o.get('torn'):
                f.set(x,y+g.toph-1,None) ;f.clear_px(x+1,y+g.toph-1);f.clear_px(x+g.tw-2,y+g.toph-1)
                f.set(x+2,y+3,cl[1]);f.set(x+g.tw-3,y+2,cl[0])
            arms(f,g,p,d,cl,R['skin1'] if False else cl,lean)
            if o.get('cape') and d==0:
                ca=R[o['cape']]
                f.vline(x-1,y,g.toph,ca[2]);f.vline(x+g.tw,y,g.toph,ca[1])
                f.hline(x,y,g.tw,ca[3])
            if o.get('helm'):
                hm=R[o['helm']]
                hx=g.cx-g.hw//2+lean;hy=g.hy+p['bob']
                f.rect(hx,hy-1,g.hw,5,hm[3]);f.hline(hx+1,hy-2,g.hw-2,hm[4]);f.hline(hx,hy+3,g.hw,hm[1])
                if d==0: f.vline(g.cx+lean,hy+2,4,hm[2])
                if d==2: f.vline(hx+g.hw-3,hy+2,4,hm[2])
                if d==1: f.rect(hx,hy,g.hw,6,hm[3])
            if o.get('mask') and d!=1:
                hx=g.cx-g.hw//2+lean;hy=g.hy+p['bob']
                f.rect(hx,hy+7,g.hw,3,R['black'][2])
            f.outline()
            S.blit(f,col*FW,d*FH)
    return S

def draw_hair(style,colname,bt='human'):
    S=C(FW*12,FH*3);g=Geo(bt);r=R[colname]
    for d in range(3):
        for col in range(12):
            f=C(FW,FH);p=pose(col)
            if p['kind']=='dead':
                lying(f,None,None,r); f.outline(); S.blit(f,col*FW,d*FH);continue
            if p['kind']=='sit': p=dict(p);p['bob']=3
            x=g.cx-g.hw//2+p['lean'];y=g.hy+p['bob'];w=g.hw
            def cap(depth):
                f.rect(x+1,y-1,w-2,depth+1,r[2]);f.rect(x,y,w,depth,r[2])
                f.hline(x+2,y-1,w-5,r[3]);f.hline(x+1,y,4,r[4] if len(r)>4 else r[3])
                f.vline(x+w-1,y,depth,r[1])
            if style=='short':
                cap(4)
                if d==0: f.set(x+3,y+4,r[2]);f.set(x+w-3,y+4,r[1]);f.vline(x,y+4,2,r[2]);f.vline(x+w-1,y+4,2,r[1])
                if d==1: f.rect(x,y,w,8,r[2]);f.hline(x,y+7,w,r[1]);f.hline(x+2,y+1,4,r[3])
                if d==2: f.rect(x,y,5,7,r[2]);f.vline(x,y+1,5,r[1])
            elif style=='long':
                cap(4)
                if d==0: f.rect(x-1,y+1,2,12,r[2]);f.rect(x+w-1,y+1,2,12,r[1]);f.hline(x+2,y+4,w-4,r[2])
                if d==1: f.rect(x-1,y,w+2,14,r[2]);f.hline(x-1,y+13,w+2,r[1]);f.vline(x+3,y+2,10,r[3]);f.vline(x+6,y+2,10,r[1])
                if d==2: f.rect(x-1,y,6,13,r[2]);f.vline(x-1,y,13,r[1]);f.vline(x+2,y+2,9,r[3])
            elif style=='bob':
                cap(4)
                if d==0: f.rect(x-1,y+1,2,8,r[2]);f.rect(x+w-1,y+1,2,8,r[1]);f.hline(x+1,y+4,3,r[2])
                if d==1: f.rect(x-1,y,w+2,10,r[2]);f.hline(x-1,y+9,w+2,r[1]);f.hline(x+2,y+1,4,r[3])
                if d==2: f.rect(x-1,y,6,9,r[2]);f.vline(x-1,y,9,r[1])
            elif style=='bun':
                cap(4)
                f.disc(g.cx+p['lean'],y-3,2,r[2]);f.set(g.cx-1+p['lean'],y-4,r[3])
                if d==1: f.rect(x,y,w,8,r[2]);f.hline(x,y+7,w,r[1])
                if d==2: f.rect(x,y,5,6,r[2])
            elif style=='spiky':
                cap(3)
                for i in range(0,w,2):
                    f.vline(x+i,y-3+(i%4)//2,3,r[3 if i<w/2 else 2])
                if d==1: f.rect(x,y,w,7,r[2])
                if d==2: f.rect(x,y,5,6,r[2])
            elif style=='bald_beard':
                if d==0: f.rect(x+1,y+7,w-2,5,r[2]);f.hline(x+2,y+11,w-4,r[1]);f.hline(x+3,y+7,w-6,r[3])
                if d==2: f.rect(x+4,y+7,w-4,5,r[2])
            elif style=='beard':
                cap(4)
                if d==1: f.rect(x,y,w,8,r[2])
                if d==2: f.rect(x,y,5,7,r[2]);f.rect(x+4,y+7,w-4,6,r[2]);f.hline(x+5,y+12,w-5,r[1])
                if d==0: f.rect(x,y+7,w,6,r[2]);f.hline(x+1,y+12,w-2,r[1]);f.hline(x+3,y+7,w-6,r[3]);f.vline(g.cx+p['lean'],y+9,3,r[3]);f.vline(x,y+4,3,r[2]);f.vline(x+w-1,y+4,3,r[1])
            elif style=='hood':
                f.rect(x-1,y-2,w+2,9,r[2]);f.hline(x,y-3,w,r[3]);f.vline(x-1,y-1,8,r[3]);f.vline(x+w,y-1,8,r[1])
                if d==0: f.rect(x+1,y+3,w-2,6,(0,0,0,0)); [f.clear_px(i,j) for i in range(x+1,x+w-1) for j in range(y+3,y+9)]
                if d==1: f.rect(x-1,y+5,w+2,5,r[2]);f.hline(x-1,y+9,w+2,r[1])
                if d==2: [f.clear_px(i,j) for i in range(x+5,x+w+1) for j in range(y+3,y+9)]
            elif style=='wizard_hat':
                f.rect(x-2,y+1,w+4,2,r[2]);f.hline(x-2,y+2,w+4,r[1])
                for j in range(7):
                    wj=w-2-j
                    f.hline(g.cx-wj//2+p['lean'],y-j,wj,r[3] if j%3 else r[2])
            f.outline()
            S.blit(f,col*FW,d*FH)
    return S

# ---------- monsters: 8 columns (idle0 idle1 move0-3 windup attack) + row2 (hurt, dead0, dead1) ---
def slime_frame(c,cx,base,w,h,rmp,eye=True):
    for j in range(h):
        t=j/max(1,h-1)
        half=int(w/2*math.sqrt(max(0.03,1-(1-t)**2)))
        for i in range(-half,half+1):
            k=2
            if i<-half+2 or j<2: k=3
            if i>half-2 or j>h-3: k=1
            if i<-half/3 and j==2: k=4
            c.set(cx+i,base-h+j,rmp[k])
    if eye:
        c.rect(cx-3,base-h//2-1,2,3,OUT);c.rect(cx+2,base-h//2-1,2,3,OUT)
        c.set(cx-3,base-h//2-1,R['white'][4]);c.set(cx+2,base-h//2-1,R['white'][4])

def gen_slime(rmp,name):
    S=C(32*8,32*2)
    shapes=[(16,10),(17,9),(18,8),(14,13),(13,14),(15,11),(20,7),(12,16)]
    for i,(w,h) in enumerate(shapes):
        f=C(32,32); yo=-4 if i==3 else (-7 if i==7 else 0)
        slime_frame(f,16,28+yo,w,h,rmp)
        f.outline();S.blit(f,i*32,0)
    f=C(32,32);slime_frame(f,16,28,18,9,R['white'],False);f.outline();S.blit(f,0,32)
    f=C(32,32);slime_frame(f,16,28,22,5,rmp,False);f.outline();S.blit(f,32,32)
    f=C(32,32);slime_frame(f,16,28,26,3,rmp,False);S.blit(f,64,32)
    S.save(out('mon_%s.png'%name))

def quad(c,rmp,cw,ch,leg,hx,bob,mane=None,tail=True,tusk=False,glow=None,long_snout=True,scale=1):
    """Side-view quadruped facing +x, built from lit ellipses so silhouettes read as animals."""
    sc=scale; fy=ch-4; cx=cw//2-1
    by=fy-int(8*sc)+bob            # body centre y
    hipx=cx-int(5*sc); chx=cx+int(3*sc)
    lw=max(2,int(2*sc))
    for ox,ph in ((hipx+int(1*sc),leg[1]),(chx+int(2*sc),leg[3])):   # far legs
        c.rect(ox+ph,by+int(2*sc),lw,fy-(by+int(2*sc)),rmp[0])
    if tail:
        for i in range(int(5*sc)):
            c.rect(hipx-int(3*sc)-i,by-int(1*sc)-i//2+(i*i)//9,lw,lw,rmp[2] if i<3*sc else rmp[3])
    c.shaded_disc(hipx,by,5*sc,rmp,ry=4*sc,lo=1,hi=4)
    c.shaded_disc((hipx+chx)//2,by,6*sc,rmp,ry=3.5*sc,lo=1,hi=3)
    c.shaded_disc(chx,by-int(.5*sc),5*sc,rmp,ry=4.5*sc,lo=1,hi=4)
    for ox,ph in ((hipx-int(1*sc),leg[0]),(chx,leg[2])):             # near legs
        c.rect(ox+ph,by+int(2*sc),lw,fy-(by+int(2*sc)),rmp[1]);c.vline(ox+ph,by+int(2*sc),fy-(by+int(2*sc))-1,rmp[2]);c.hline(ox+ph,fy-1,lw+1,rmp[0])
    hxx=chx+int(4*sc)+hx;hy=by-int(5*sc)
    c.shaded_disc(hxx,hy,4*sc,rmp,ry=3.5*sc,lo=1,hi=4)
    if long_snout:
        sw=int(5*sc);c.rect(hxx+int(2*sc),hy+int(.5*sc),sw,max(2,int(2.5*sc)),rmp[2]);c.hline(hxx+int(2*sc),hy+int(.5*sc)+max(2,int(2.5*sc))-1,sw,rmp[1]);c.set(hxx+int(2*sc)+sw-1,hy+int(.5*sc),OUT)
    for dx in (-2,1):   # ears
        ex=hxx+int(dx*sc);ey=hy-int(3*sc)
        for j in range(int(3*sc)): c.hline(ex,ey-j,max(1,int(2*sc)-j),rmp[3 if j else 2])
    e=glow or hexc('#f0d040');c.set(hxx+int(1*sc),hy-int(1*sc),e);
    if sc>1: c.set(hxx+int(1*sc)+1,hy-int(1*sc),e)
    if tusk:
        c.set(hxx+int(5*sc),hy+int(3*sc),R['white'][4]);c.set(hxx+int(5*sc),hy+int(2*sc),R['white'][4]);c.set(hxx+int(4*sc),hy+int(3*sc),R['white'][3])
    if mane:
        for i in range(0,int(13*sc),2):
            x=hipx-int(1*sc)+i;t=c.get(x,by-int(4*sc))
            c.vline(x,by-int(5*sc)-(i%4==0),2,mane[4])

def gen_quad(name,rmp,size=32,**kw):
    S=C(size*8,size*2)
    legs=[(0,0,0,0),(0,0,0,0),(1,-1,-1,1),(0,0,0,0),(-1,1,1,-1),(0,0,0,0)]
    for i in range(8):
        f=C(size,size)
        if i<6:
            quad(f,rmp,size,size,legs[i],0,1 if i==1 else 0,**kw)
        elif i==6:  # windup: crouch back
            quad(f,rmp,size,size,(-1,-1,-1,-1),-2,2,**kw)
        else:       # lunge
            quad(f,rmp,size,size,(2,2,-2,-2),3,-3,**kw)
        f.outline();S.blit(f,i*size,0)
    f=C(size,size);quad(f,R['white'],size,size,(0,0,0,0),0,0,**kw);f.outline();S.blit(f,0,size)
    f=C(size,size);quad(f,rmp,size,size,(0,0,0,0),0,3,**kw);f.outline();S.blit(f,size,size)
    # dead: flattened
    f=C(size,size)
    t=C(size,size);quad(t,rmp,size,size,(0,0,0,0),0,0,**kw)
    for y in range(size):
        for x in range(size):
            q=t.get(x,y)
            if q: f.set(x,size-5-(size-5-y)//2,darken(q,.8))
    f.outline();S.blit(f,2*size,size)
    S.save(out('mon_%s.png'%name))

def gen_wisp():
    S=C(32*8,32*2);m=R['magic']
    for i in range(8):
        f=C(32,32);y=15+int(math.sin(i/8*6.28)*2)
        f.disc(16,y,6+(1 if i%4==2 else 0),(m[1][0],m[1][1],m[1][2],120))
        f.shaded_disc(16,y,4,m,lo=2)
        for k in range(3):
            a=i/8*6.28+k*2.1;f.set(16+math.cos(a)*7,y+math.sin(a)*7,m[4])
        S.blit(f,i*32,0)
    f=C(32,32);f.disc(16,15,5,R['white'][4]);S.blit(f,0,32)
    f=C(32,32);f.disc(16,16,3,m[3]);S.blit(f,32,32)
    f=C(32,32);f.set(16,20,m[3]);S.blit(f,64,32)
    S.save(out('mon_wisp.png'))

def _arthropod(f, size, kind, ph, crouch=0, lunge=0, white=False):
    """Crab (wide shell, two big claws) or spider (round abdomen, eight legs), seen from the front-side."""
    rm = R['white'] if white else (R['orange'] if kind == 'crab' else R['wolf'])
    cx = size // 2 + lunge; base = size - 6 + crouch
    if kind == 'crab':
        by = base - 9
        for k in range(3):                         # legs: three a side, scuttling
            for sd in (-1, 1):
                lx = cx + sd * (7 + k * 4); off = int(math.sin(ph + k * 2.1 + (sd > 0) * 3.1) * 2)
                f.line(cx + sd * (5 + k * 3), by + 2, lx, base - 1 + off * 0, rm[1]); f.line(lx, base - 1, lx + sd, base + 1 - abs(off) // 2, rm[1])
        f.shaded_disc(cx, by, 11, rm, ry=6, lo=1, hi=4)
        for i in range(-9, 10, 3): f.set(cx + i, by - 3, rm[4])
        for sd in (-1, 1):                         # claws raised
            ax = cx + sd * (12 + lunge // 2); ay = by - 7 - (2 if lunge else 0) + crouch
            f.line(cx + sd * 8, by - 2, ax, ay + 3, rm[2])
            f.shaded_disc(ax, ay, 4, rm, ry=3, lo=1, hi=4); f.line(ax + sd * 2, ay - 3, ax + sd * 5, ay - 5, rm[3])
        for ex in (-3, 3): f.vline(cx + ex, by - 9, 3, rm[2]); f.set(cx + ex, by - 10, R['black'][0])
    else:
        by = base - 8
        for k in range(4):
            for sd in (-1, 1):
                kx = cx + sd * (7 + k * 4); ky = by - 7 + k; off = int(math.sin(ph + k * 1.6 + (sd > 0) * 3.1) * 2)
                f.line(cx + sd * 2, by, kx, ky - 3 + off, rm[3]); f.line(cx + sd * 2, by + 1, kx, ky - 2 + off, rm[2])
                f.line(kx, ky - 3 + off, kx + sd * 4, base, rm[2])
        f.shaded_disc(cx - 4, by - 1, 8, rm, ry=6, lo=1, hi=4)
        for i in range(-3, 3): f.set(cx - 4 + i, by - 4 + abs(i), R['red'][3])
        f.shaded_disc(cx + 5, by + 1, 4, rm, ry=3.5, lo=1, hi=4)
        for ex in (4, 6, 8): f.set(cx + ex, by, R['red'][4])
        f.set(cx + 9, by + 3, R['white'][3])

def gen_arthropod(name, kind, size=48):
    S = C(size * 8, size * 2)
    for i in range(8):
        f = C(size, size)
        if i < 6: _arthropod(f, size, kind, i * 1.05)
        elif i == 6: _arthropod(f, size, kind, 0, crouch=2)
        else: _arthropod(f, size, kind, 0, lunge=4)
        f.outline(); S.blit(f, i * size, 0)
    f = C(size, size); _arthropod(f, size, kind, 0, white=True); f.outline(); S.blit(f, 0, size)
    f = C(size, size); _arthropod(f, size, kind, 0, crouch=1); f.outline(); S.blit(f, size, size)
    t = C(size, size); _arthropod(t, size, kind, 0); f = C(size, size)
    for y in range(size):
        for x in range(size):
            q = t.get(x, y)
            if q: f.set(x, size - 5 - (size - 5 - y) // 2, darken(q, .7))
    f.outline(); S.blit(f, 2 * size, size)
    S.save(out('mon_%s.png' % name))

def gen_expansion_monsters():
    gen_arthropod('crab', 'crab'); gen_arthropod('spider', 'spider')
    gen_quad('frost_wolf', R['silver'], size=48, mane=R['white'], scale=1.5, glow=hexc('#a0e8ff'))
    gen_quad('bear', R['brown'], size=64, long_snout=False, mane=R['brown'], tail=False, scale=2.2)

def main():
    import gen_people
    gen_people.main()   # humanoid layers (v2, 32x48)
    gen_slime(R['slime'],'slime');gen_slime(R['mut'],'slime_mut')
    gen_quad('wolf',R['wolf'],size=48,mane=R['wolf'],scale=1.45)
    gen_quad('boar',R['boar'],size=48,long_snout=True,tusk=True,mane=R['boar'],tail=False,scale=1.5)
    gen_quad('wolf_mut',R['mut'],size=64,mane=R['mut'],scale=2.3,glow=hexc('#80ffe0'))
    gen_wisp()
    import gen_style; gen_style.main()   # v0.15 wardrobe, hats, troll & draugr
    gen_expansion_monsters()
if __name__=='__main__': main()
