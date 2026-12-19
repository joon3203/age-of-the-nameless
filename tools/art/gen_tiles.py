"""Ground atlases: dual-grid terrains (16 corner masks) + decor tiles."""
from pix import *
import json
T=16
NZ=Noise(11,16)

def grass_px(x,y,seed,rmp=None,base=2):
    pass

def grass_tile(v,rmp,base=2,blades=True):
    """Calm, seamless turf: broad soft patches (noise period = one tile), then a few blade tufts on top."""
    c=C(T,T); r=random.Random(100+v); n=Noise(50+v*7,4); n2=Noise(90+v*3,8)
    for y in range(T):
        for x in range(T):
            f=n.fbm(x/4,y/4,2)
            k=base+(1 if f>.68 else 0)-(1 if f<.22 else 0)
            # a loose weave of single lighter pixels keeps large flats from looking like plastic
            if k==base and n2.at(x/2,y/2)>.80 and (x+y*3)%4==0: k=base+1
            c.set(x,y,rmp[k])
    if blades:
        for _ in range(5):
            x=r.randint(1,14);y=r.randint(2,14)
            c.set(x,y,rmp[base+1]);c.set(x,y-1,rmp[min(len(rmp)-1,base+2)]);c.set(x+1,y-1,rmp[base+1]);c.set(x,y+1,rmp[max(0,base-1)])
    return c

def mask_tile(mask,fill,edge=None,seed=0,rim=1,shadow=None,jag=2.6):
    """mask bits: TL=1,TR=2,BL=4,BR=8. fill(x,y)->colour, edge=colour for rim px, shadow painted just outside."""
    c=C(T,T); n=Noise(seed+mask*13+3,8)
    tl,tr,bl,br=[(mask>>i)&1 for i in range(4)]
    val={}
    for y in range(-1,T+1):
        for x in range(-1,T+1):
            u=(x+.5)/T;v=(y+.5)/T
            a=(tl*(1-u)+tr*u)*(1-v)+(bl*(1-u)+br*u)*v
            win=min(1,4*min(u,1-u,v,1-v)) if 0<=u<=1 and 0<=v<=1 else 0
            win=max(0,win)
            a+= (n.fbm(x/3.0,y/3.0,2)-.5)*jag/T*3*win*(1 if 0<mask<15 else 0)
            val[(x,y)]=a
    for y in range(T):
        for x in range(T):
            if val[(x,y)]>=.5:
                col=fill(x,y)
                if rim and edge is not None and mask!=15:
                    for dx,dy in ((1,0),(-1,0),(0,1),(0,-1)):
                        if val.get((x+dx,y+dy),1)<.5: col=edge;break
                c.set(x,y,col)
            elif shadow is not None and mask!=0:
                if val.get((x,y-1),0)>=.5 or val.get((x,y-2),0)>=.5: c.set(x,y,shadow)
    return c

def dirt_fill(v=0):
    n=Noise(21+v,4); r=random.Random(5+v); spk={}
    for _ in range(3):      # a few pebbles: light top, dark foot
        x=r.randint(1,13);y=r.randint(1,13); spk[(x,y)]=4; spk[(x+1,y)]=3; spk[(x,y+1)]=1; spk[(x+1,y+1)]=1
    def f(x,y):
        if (x,y) in spk: return R['dirt'][spk[(x,y)]]
        k=n.fbm(x/4,y/4,2); return R['dirt'][3 if k>.66 else (1 if k<.24 else 2)]
    return f
def floorf(v=0):
    n=Noise(31+v,4); r=random.Random(9+v)
    leaf={(r.randint(0,15),r.randint(0,15)):r.choice([0,3,3]) for _ in range(5)}
    def f(x,y):
        if (x,y) in leaf: return R['floor'][leaf[(x,y)]]
        k=n.fbm(x/4,y/4,2); return R['floor'][2 if k>.58 else 1]
    return f
NZ4=Noise(13,4)
def sandf(x,y):
    k=NZ4.fbm(x/4,y/4,2); return R['dirt'][5 if k>.66 else 4]
def cobble_fill(v=0):
    """Organic cobblestones: periodic (16px) Voronoi cells, lit top-left, dark mortar, rare moss."""
    r=random.Random(70+v)
    pts=[]
    for gy in range(3):
        for gx in range(3):
            pts.append((gx*16/3+r.uniform(.8,4.5), gy*16/3+r.uniform(.8,4.5), r.choice([3,3,3,4]), r.random()<.12))
    cache={}
    def cell(x,y):
        best=[];
        for i,(px,py,t,m) in enumerate(pts):
            dx=min(abs(x+.5-px),16-abs(x+.5-px)); dy=min(abs(y+.5-py),16-abs(y+.5-py))
            # signed offset (for top-left lighting), wrap aware
            sx=(x+.5-px+8)%16-8; sy=(y+.5-py+8)%16-8
            best.append(((dx*dx+dy*dy*1.25)**.5,i,sx,sy))
        best.sort(); return best
    def f(x,y):
        b=cell(x,y); d0,i,sx,sy=b[0]; d1=b[1][0]
        px,py,t,moss=pts[i]
        if d1-d0<1.1:
            if moss and (x+y)%3==0: return R['leaf_a'][2]
            return R['cobble'][1]
        k=t
        if sx<-1.0 and sy<-1.0: k=min(5,t+1)
        elif sx>1.2 and sy>1.0: k=max(2,t-1)
        return R['cobble'][k]
    return f
def water_fill(fr):
    """4-frame loop. waves slide horizontally."""
    n=Noise(77,16)
    def f(x,y):
        ph=fr*4
        a=n.fbm((x+ph)/4,(y)/2.5,2); b=n.fbm((x-ph)/5,(y+5)/3,2)
        k=a*.6+b*.4
        if k>.66: return R['water'][4]
        if k>.56: return R['water'][3]
        if k<.36: return R['water'][1]
        return R['water'][2]
    return f
def farm_fill(x,y):
    yy=y%4
    k=NZ.fbm(x/3,y/3,2)
    if yy==3: return R['dirt'][0]
    if yy==0: return R['dirt'][2 if k>.5 else 1]
    return R['dirt'][1]

def main():
    meta={'tile':T,'terrains':{}}
    # layout: row per terrain. 16 masks x 4 columns of frame/variant = 64 wide.
    W=64; rows=[]
    atlas=C(W*T,8*T)
    def put(tx,ty,c): atlas.blit(c,tx*T,ty*T)
    # row0 base grass variants + row1 winter-free dark variants
    for v in range(8):
        put(v,0,grass_tile(v,R['grass']))
    # row1 forest floor, overlay terrains follow
    edgeD=R['dirt'][1]
    terr=[('forest',1,lambda m,v:mask_tile(m,floorf(v),None,seed=4,jag=4)),
          ('dirt',2,lambda m,v:mask_tile(m,dirt_fill(v),R['dirt'][1],seed=8)),
          ('cobble',3,lambda m,v:mask_tile(m,cobble_fill(v),R['cobble'][1],seed=12,jag=1.2)),
          ('sand',4,lambda m,v:mask_tile(m,sandf,R['dirt'][3],seed=16,jag=3)),
          ('farm',5,lambda m,v:mask_tile(m,farm_fill,R['dirt'][0],seed=18,jag=1)),
          ]
    for name,row,fn in terr:
        for m in range(16):
            put(m,row,fn(m,0))
        # full-tile variants live at columns 16..19
        for v in range(4):
            put(16+v,row,fn(15,v+1))
        meta['terrains'][name]={'row':row,'variants':[15,16,17,18,19]}
    # water row 6: col = mask*4 + frame
    for m in range(16):
        for fr in range(4):
            put(m*4+fr,6,mask_tile(m,water_fill(fr),R['water'][5] if fr%2==0 else R['water'][4],seed=24,shadow=None,jag=2.5))
    meta['terrains']['water']={'row':6,'frames':4}
    atlas.save(out('tiles_ground.png'))
    # decor flat tiles (no alpha bg)
    D=C(8*T,3*T); r=random.Random(3)
    def flower(col,tx,ty,n=4):
        for _ in range(n):
            x=tx*T+r.randint(2,13);y=ty*T+r.randint(3,13)
            D.set(x,y+1,R['grass'][1]);D.set(x,y,col[3]);D.set(x+1,y,col[3]);D.set(x-1,y,col[3]);D.set(x,y-1,col[4] if len(col)>4 else col[3])
            D.set(x,y,R['gold'][4])
    for i,col in enumerate(['white','pink','blue','gold']): flower(R[col],i,0)
    def tuft(tx,ty,rmp,n=6):
        for _ in range(n):
            x=tx*T+r.randint(1,14);y=ty*T+r.randint(5,14)
            for h in range(r.randint(2,4)):
                D.set(x+(1 if h>2 else 0),y-h,rmp[min(len(rmp)-1,2+h)])
            D.set(x,y,rmp[1])
    tuft(4,0,R['grass']);tuft(5,0,R['grass'],9);tuft(6,0,R['floor'],7);tuft(7,0,R['leaf_a'],9)
    def pebbles(tx,ty,n=5):
        for _ in range(n):
            x=tx*T+r.randint(2,13);y=ty*T+r.randint(2,13)
            D.set(x,y,R['stone'][3]);D.set(x+1,y,R['stone'][2]);D.set(x,y+1,R['stone'][1]);D.set(x+1,y+1,R['stone'][1])
    pebbles(0,1);pebbles(1,1,3)
    for i in range(2):  # fallen leaves
        for _ in range(9):
            x=(2+i)*T+r.randint(1,14);y=T+r.randint(1,14); D.set(x,y,R['leaf_c'][r.randint(1,3)])
    for i in range(2):  # mushroom patches
        for _ in range(3):
            x=(4+i)*T+r.randint(2,13);y=T+r.randint(3,13)
            D.set(x,y+1,R['white'][3]);D.set(x-1,y,R['red'][3]);D.set(x,y,R['red'][4]);D.set(x+1,y,R['red'][2])
    # footprints (track mark for hunter loop) at (6,1), (7,1)
    for i,(a,b) in enumerate([(4,4),(9,8)]):
        for dy in (0,5):
            x=(6+i)*T+a;y=T+b+dy
            D.set(x,y,R['dirt'][0]);D.set(x+1,y,R['dirt'][0]);D.set(x,y+1,R['dirt'][0]);D.set(x+1,y+1,R['dirt'][0]);D.set(x-1,y-1,R['dirt'][0]);D.set(x+2,y-1,R['dirt'][0])
    # row 2: decals for paved streets
    def moss_crack(tx,n=8):
        for _ in range(n):
            x=tx*T+r.randint(2,13);y=2*T+r.randint(2,13)
            D.set(x,y,R['leaf_a'][2]);D.set(x+1,y,R['leaf_a'][3]);D.set(x,y+1,R['leaf_a'][1])
    moss_crack(0);moss_crack(1,5)
    for _ in range(14):   # dirt stain
        x=2*T+r.randint(2,13);y=2*T+r.randint(4,13);D.set(x,y,(90,70,55,90))
    for j in range(5):    # puddle
        for i in range(10):
            if ((i-4.5)/5)**2+((j-2)/2.5)**2<=1: D.set(3*T+3+i,2*T+6+j,R['water'][3] if j<2 else R['water'][2])
    D.set(3*T+5,2*T+6,R['water'][5]);D.set(3*T+6,2*T+6,R['water'][5])
    for _ in range(6):    # straw / hay bits
        x=4*T+r.randint(2,13);y=2*T+r.randint(2,13);D.set(x,y,R['thatch'][4]);D.set(x+1,y+1,R['thatch'][3])
    for _ in range(7):    # leaves on stone
        x=5*T+r.randint(1,14);y=2*T+r.randint(1,14);D.set(x,y,R['leaf_c'][r.randint(2,4)])
    for i in range(3):    # weed tuft in a crack
        x=6*T+5+i*2;D.vline(x,2*T+8-i%2,4,R['grass'][3+i%2]);D.set(x,2*T+12,R['grass'][1])
    for _ in range(4):    # tiny flowers in cracks
        x=7*T+r.randint(3,12);y=2*T+r.randint(3,12);D.set(x,y,R['gold'][4]);D.set(x,y+1,R['grass'][2])
    D.save(out('tiles_decor.png'))
    # interior floors / walls: 16px tiles
    I=C(12*T,4*T)
    def wood_floor(tx,ty,rm,v):
        """Broad boards (two to a tile) with a lit top edge, a soft seam, staggered butt joints and a little grain."""
        n=Noise(40+v,4)
        for y in range(T):
            pl=y//8; yy=y%8
            for x in range(T):
                joint=(x+pl*9+v*5)%16==3
                c=rm[2]
                if yy==0: c=rm[3]
                if yy==1 and (x+pl*7+v*3)%16<6: c=rm[3]      # a worn, lighter stretch on each board
                if yy==7: c=rm[1]
                elif joint and yy>0 and (pl+v)%2==0: c=rm[1]
                I.set(tx*T+x,ty*T+y,c)
    for v in range(2): wood_floor(v,0,R['wood'],v)
    for v in range(2): wood_floor(2+v,0,R['dwood'],v+2)
    def stone_floor(tx,ty,rm):
        """Flagstones: a big slab and smaller ones per tile, each its own tone, lit top-left, soft dark joints."""
        slabs=[(0,0,10,8),(10,0,6,8),(0,8,6,8),(6,8,10,8)]
        r=random.Random(tx*7+3)
        for (sx,sy,sw,sh) in slabs:
            t=r.choice([3,3,3,2])
            for y in range(sh):
                for x in range(sw):
                    c=rm[t]
                    if y==0 and t==3 and 1<=x<sw-2: c=rm[4]          # a worn, lighter leading edge
                    if y==sh-1 or x==sw-1: c=rm[2] if t==3 else rm[1]
                    I.set(tx*T+sx+x,ty*T+sy+y,c)
    stone_floor(4,0,R['cobble']);stone_floor(5,0,R['stone'])
    def rug(tx,ty,rm):
        for y in range(T):
            for x in range(T):
                c=rm[2] if (x//2+y//2)%2 else rm[3]
                I.set(tx*T+x,ty*T+y,c)
    rug(6,0,R['red']);rug(7,0,R['purple']);rug(8,0,R['blue'])
    # walls: tile row 1 = wall face (2 tiles tall handled by builder), top cap = row 2
    def wall(tx,rm,kind):
        """Wall face, 16 wide x 32 tall (two tiles). Lit from above, darker toward the floor where it meets a skirting."""
        r=random.Random(tx*11+5); n=Noise(60+tx,4)
        wd=R['wood']; dw=R['dwood']
        for y in range(T*2):
            for x in range(T):
                if kind=='plaster':
                    # ceiling beam, plaster field between posts, a rail, then panelled wainscot and a skirting board
                    if y<3: c=dw[2] if y<2 else dw[0]
                    elif y<19:
                        c=rm[3]
                        if y>=15: c=rm[2] if (y>=17 or x%2==0) else rm[3]      # the plaster dims toward the rail
                        elif y<=5 and x>2: c=rm[4]                              # and catches light under the beam
                        if y==3: c=rm[1]                                   # shadow under the beam
                        if x<2: c=wd[2] if x==0 else wd[1]                 # timber post
                        if x==2: c=rm[1]
                    elif y<21: c=wd[3] if y==19 else wd[1]                 # dado rail
                    elif y<29:
                        c=wd[2]
                        px=x%8
                        if px==0: c=wd[1]
                        elif 2<=px<=6 and 22<=y<=27:
                            c=wd[1] if (y==22 or px==2) else (wd[3] if (y==27 or px==6) else wd[2])
                    else: c=dw[2] if y==29 else dw[1]
                elif kind=='stone':
                    if y<3: c=rm[1] if y<2 else rm[0]
                    else:
                        row=(y-3)//6; yy=(y-3)%6; off=(row*5)%10; xx=(x+off)%10
                        blk=((x+off)//10+row*3)
                        t=2+((blk*7+row*3+tx)%3==0)
                        c=rm[t]
                        if yy==0: c=rm[min(len(rm)-1,t+1)]
                        if xx==0: c=rm[min(len(rm)-1,t+1)]
                        if yy==5 or xx==9: c=rm[0]
                        if y>=29: c=rm[1] if y==29 else rm[0]              # plinth
                elif kind=='wood':
                    if y<3: c=dw[2] if y<2 else dw[0]
                    elif y>=29: c=dw[2] if y==29 else dw[1]
                    else:
                        px=x%4; c=rm[2]
                        if px==0: c=rm[0]
                        elif px==1: c=rm[3]
                        if y==3: c=rm[1]
                        if (x//4*5+y)%13==0 and px>1: c=rm[1]              # knots
                        if y in (15,16): c=rm[1] if y==16 else rm[3]       # a cross rail
                if 21<=y<29 and kind!='plaster': c=darken(c,.9)
                if y>=30: c=darken(c,.8)
                I.set(tx*T+x,T+y,c)
    wall(0,R['plaster'],'plaster');wall(1,R['stone'],'stone');wall(2,R['wood'],'wood');wall(3,R['purple'],'stone');wall(4,R['cobble'],'stone')
    # black ceiling cap
    I.rect(5*T,T,T,T,R['black'][0])
    I.save(out('tiles_interior.png'))
    json.dump(meta,open(out('tiles_meta.json'),'w'),indent=1)
if __name__=='__main__': main()
