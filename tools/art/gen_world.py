"""Buildings, trees, props, furniture, UI, FX, icons. Writes assets/gen/*.png + world_meta.json"""
from pix import *
import json
META={'buildings':{},'props':{}}

# ---------- building parts ----------
def shingle_roof(c,x,y,w,h,rm,ridge=True,rowh=4,scallop=True,slant=0):
    """Front-facing roof slope: rows of shingles lit from above, dark at eaves."""
    for j in range(h):
        row=j//rowh; t=j/max(1,h-1)
        base=3 if t<.25 else (2 if t<.75 else 1)
        ins=int(slant*(h-1-j)/max(1,h-1))
        for i in range(ins,w-ins):
            off=(i-ins+(row%2)*3)%6
            k=base
            if j%rowh==rowh-1: k=max(0,base-1)
            elif j%rowh==0 and off in(1,2,3): k=min(len(rm)-1,base+1)
            if off==5: k=max(0,k-1)
            c.set(x+i,y+j,rm[k])
        # verge
        c.set(x+ins,y+j,rm[min(len(rm)-1,base+1)]);c.set(x+w-1-ins,y+j,rm[max(0,base-1)])
    if ridge:
        ins=slant
        c.hline(x+ins-1,y-1,w-2*ins+2,rm[4 if len(rm)>4 else 3]);c.hline(x+ins-1,y,w-2*ins+2,rm[3])
    c.hline(x-1,y+h,w+2,rm[0])

def plaster_wall(c,x,y,w,h,base_h=6,timber=True,rm=None,beam=None,bays=None):
    rm=rm or R['plaster'];beam=beam or R['wood']
    n=Noise(7,16)
    for j in range(h):
        for i in range(w):
            f=n.fbm((x+i)/3,(y+j)/3,2); c.set(x+i,y+j,rm[3] if f>.40 else rm[2])
    if timber:
        c.rect(x,y,w,2,beam[2]);c.hline(x,y+1,w,beam[1])
        mid=y+(h-base_h)//2
        c.hline(x,mid,w,beam[2]);c.hline(x,mid+1,w,beam[1])
        step=bays or 24
        for vx in list(range(x,x+w-1,step))+[x+w-3]:
            c.rect(vx,y,3,h-base_h,beam[2]);c.vline(vx+2,y,h-base_h,beam[1]);c.vline(vx,y,h-base_h,beam[3])
    # stone plinth
    stone_course(c,x,y+h-base_h,w,base_h,R['cobble'])
    # contact shadow under eaves
    c.rect(x,y,w,3,(30,18,50,70))

def stone_course(c,x,y,w,h,rm,cw=7,ch=3):
    for j in range(h):
        row=j//ch
        for i in range(w):
            off=(i+row*4)%cw
            k=2+((hash((row,(i+row*4)//cw))%3)==0)
            if j%ch==ch-1 or off==cw-1: k=0
            elif j%ch==0: k=min(len(rm)-1,k+1)
            c.set(x+i,y+j,rm[k])

def plank_wall(c,x,y,w,h,rm,pw=5):
    for i in range(w):
        col=(i//pw);k=2+(col%3==0)
        for j in range(h):
            q=k
            if i%pw==0: q=0
            elif i%pw==1: q=min(len(rm)-1,k+1)
            c.set(x+i,y+j,rm[q])
    c.rect(x,y,w,3,(20,14,30,110))

def window(c,x,y,w=10,h=12,frame=None,lit=False,arch=False,shutter=None,box=False):
    frame=frame or R['wood']
    glass=[hexc('#26385c'),hexc('#3c5a80'),hexc('#7fa8c0')]
    c.rect(x-1,y-1,w+2,h+2,frame[1]);c.rect(x,y,w,h,glass[0])
    for j in range(h):
        for i in range(w):
            if (i+j)%7<2 and i+j<h+2: c.set(x+i,y+j,glass[2])
            elif (i+j)%7<4: c.set(x+i,y+j,glass[1])
    c.vline(x+w//2,y,h,frame[2]);c.hline(x,y+h//2,w,frame[2])
    c.hline(x-1,y-1,w+2,frame[3]);c.hline(x-2,y+h,w+4,frame[3]);c.hline(x-2,y+h+1,w+4,frame[0])
    if arch:
        for i in range(0,w//2):
            for k in range(0,w//2-i-1):
                c.set(x+i,y+k,frame[1]);c.set(x+w-1-i,y+k,frame[1])
    if shutter:
        c.rect(x-5,y-1,4,h+2,shutter[2]);c.rect(x+w+1,y-1,4,h+2,shutter[1]);c.hline(x-5,y+2,4,shutter[3]);c.hline(x+w+1,y+2,4,shutter[2]);c.hline(x-5,y+h-3,4,shutter[3]);c.hline(x+w+1,y+h-3,4,shutter[2])
    if box:
        c.rect(x-2,y+h+1,w+4,3,R['wood'][1])
        for i in range(0,w+3,2):
            c.set(x-2+i,y+h,R['leaf_a'][3]);c.set(x-1+i,y+h-1,R['pink'][4] if i%4==0 else R['leaf_a'][4])

def door(c,x,y,w=14,h=20,rm=None,arch=True,frame=None,knob=True):
    rm=rm or R['wood'];frame=frame or R['cobble']
    c.rect(x-2,y-2,w+4,h+2,frame[3]);c.vline(x-2,y-2,h+2,frame[4]);c.vline(x+w+1,y-2,h+2,frame[1])
    c.rect(x,y,w,h,rm[2])
    for i in range(0,w,3):
        c.vline(x+i,y,h,rm[1]);c.vline(x+i+1,y,h,rm[3])
    c.hline(x,y+3,w,R['iron'][1]);c.hline(x,y+h-5,w,R['iron'][1])
    if arch:
        for i in range(0,w//2-1):
            for k in range(0,w//2-1-i-1):
                c.set(x+i,y+k,frame[2]);c.set(x+w-1-i,y+k,frame[2])
    if knob: c.set(x+w-3,y+h//2,R['gold'][4]);c.set(x+w-3,y+h//2+1,R['gold'][2])
    c.rect(x-3,y+h,w+6,2,R['cobble'][3]);c.hline(x-3,y+h+1,w+6,R['cobble'][1])

def gable(c,cx,top,w,h,rm,wall=None,beam=None):
    """Triangular gable (front-facing dormer) on top of a roof, with timber infill."""
    wall=wall or R['plaster'];beam=beam or R['wood']
    for j in range(h):
        half=int((j+1)/h*w/2)
        c.hline(cx-half,top+j,half*2,wall[3])
        c.set(cx-half,top+j,beam[3]);c.set(cx+half-1,top+j,beam[1])
    c.vline(cx-1,top+2,h-2,beam[2]);c.hline(cx-w//2,top+h-1,w,beam[1])
    # roof over gable
    for j in range(h+2):
        half=int((j+1)/(h+2)*(w/2+3))
        for t in range(3):
            c.set(cx-half-t,top+j-1,rm[3-t if t<3 else 0]);c.set(cx+half-1+t,top+j-1,rm[2-t if t<2 else 0])

def chimney(c,x,y,h=14,rm=None):
    rm=rm or R['cobble']
    stone_course(c,x,y,8,h,rm,cw=4,ch=3);c.rect(x-1,y-2,10,2,rm[4]);c.hline(x-1,y,10,rm[0]);c.vline(x+7,y,h,rm[1])

def lamp_hanging(c,x,y):
    c.vline(x,y,3,R['iron'][1]);c.rect(x-1,y+3,3,4,R['gold'][4]);c.hline(x-1,y+3,3,R['iron'][2])

def banner(c,x,y,w,h,rm,emblem=None):
    c.hline(x-1,y,w+2,R['wood'][3])
    for j in range(h):
        ins=max(0,j-(h-w//2)) 
        for i in range(w):
            if i<ins or i>=w-ins: continue
            c.set(x+i,y+1+j,rm[2] if 1<i<w-2 else rm[1])
        c.set(x,y+1+j,rm[3]) if ins==0 else None
    if emblem: c.rect(x+w//2-1,y+4,2,4,emblem)

def sign(c,x,y,w,h,kind):
    c.hline(x-3,y-3,w+6,R['iron'][2]);c.vline(x+1,y-3,3,R['iron'][1]);c.vline(x+w-2,y-3,3,R['iron'][1])
    c.rect(x,y,w,h,R['wood'][3]);c.rect(x+1,y+1,w-2,h-2,R['wood'][2]);c.hline(x,y,w,R['wood'][4]);c.hline(x,y+h-1,w,R['wood'][0])
    mx,my=x+w//2,y+h//2
    if kind=='bed' :
        c.rect(mx-4,my-1,8,3,R['white'][3]);c.rect(mx-4,my-1,2,2,R['red'][3]);c.vline(mx-5,my-3,6,R['wood'][0])
    if kind=='potion':
        c.rect(mx-1,my-3,2,2,R['white'][3]);c.disc(mx-.5,my+1,2.4,R['red'][3])
    if kind=='sword':
        c.line(mx-4,my+4,mx+4,my-4,R['iron'][4]);c.line(mx-3,my+1,mx,my+4,R['gold'][3])
    if kind=='book':
        c.rect(mx-4,my-3,4,6,R['white'][3]);c.rect(mx,my-3,4,6,R['white'][4]);c.vline(mx,my-3,6,R['red'][2])
    if kind=='star':
        c.line(mx,my-4,mx,my+4,R['magic'][4]);c.line(mx-4,my,mx+4,my,R['magic'][4]);c.set(mx-1,my-1,R['magic'][3]);c.set(mx+1,my+1,R['magic'][3]);c.set(mx-1,my+1,R['magic'][3]);c.set(mx+1,my-1,R['magic'][3])
    if kind=='antler':
        c.line(mx,my+3,mx-4,my-2,R['white'][3]);c.line(mx,my+3,mx+4,my-2,R['white'][3]);c.set(mx-2,my-3,R['white'][3]);c.set(mx+2,my-3,R['white'][3])

def save_building(name,c,base_h,door_x,lights=None,solid=None,door_w=14):
    """door_x is door centre in sprite px; base_h = collider depth in px."""
    c.outline()
    c.save(out('bld/%s.png'%name))
    META['buildings'][name]={'w':c.w,'h':c.h,'door_x':door_x,'base_h':base_h,'lights':lights or []}

# ---------- buildings ----------
def house(name,w=64,wh=28,rh=30,roof='red',wallr=None,beam=None,door_rel=.5,gab=True,shut=None,box=True,sign_kind=None,chim=True):
    c=C(w+8,rh+wh+10); x=4; ry=8; wy=ry+rh
    if chim: chimney(c,x+w-18,0,18)
    plaster_wall(c,x,wy,w,wh,rm=wallr,beam=beam)
    shingle_roof(c,x-2,ry,w+4,rh,R[roof],slant=3)
    dx=int(x+w*door_rel)-7
    door(c,dx,wy+wh-21,14,20)
    lights=[]
    for wxo in [12,w-22]:
        if abs(x+wxo-dx)>16:
            window(c,x+wxo,wy+5,10,11,shutter=R[shut] if shut else None,box=box); lights.append([x+wxo+5,wy+10])
    if gab: gable(c,dx+7,ry+rh-20,22,16,R[roof])
    if gab: window(c,dx+4,ry+rh-11,6,5); lights.append([dx+7,ry+rh-8])
    if sign_kind:
        sign(c,dx+18,wy+6,14,12,sign_kind)
    save_building(name,c,12,dx+7,lights)

def inn():
    w,wh,rh=112,44,36
    c=C(w+8,rh+wh+14);x=4;ry=12;wy=ry+rh
    chimney(c,x+16,2,20);chimney(c,x+w-26,2,20)
    plaster_wall(c,x,wy,w,wh,bays=18,beam=R['dwood'])
    shingle_roof(c,x-2,ry,w+4,rh,R['red'],slant=4)
    dx=x+w//2-8
    door(c,dx,wy+wh-23,16,22,rm=R['red'])
    L=[]
    for i,wx in enumerate([10,28,w-38,w-20]):
        window(c,x+wx,wy+5,9,10,box=True);L.append([x+wx+4,wy+10])
        window(c,x+wx,wy+24,9,10);L.append([x+wx+4,wy+29])
    gable(c,dx+8,ry+rh-24,28,20,R['red'],beam=R['dwood']);window(c,dx+5,ry+rh-14,6,7);L.append([dx+8,ry+rh-10])
    sign(c,dx+22,wy+3,18,14,'bed');lamp_hanging(c,dx-5,wy+wh-30);lamp_hanging(c,dx+20,wy+wh-30)
    L+= [[dx-5,wy+wh-25],[dx+20,wy+wh-25]]
    save_building('inn',c,14,dx+8,L)

def shop():
    w,wh,rh=88,30,28
    c=C(w+8,rh+wh+12);x=4;ry=10;wy=ry+rh
    chimney(c,x+w-16,0,20)
    plaster_wall(c,x,wy,w,wh,bays=22)
    shingle_roof(c,x-2,ry,w+4,rh,R['teal'],slant=3)
    dx=x+w//2-7;door(c,dx,wy+wh-21,14,20)
    # awning
    for i in range(0,w-4):
        col=R['red'][3] if (i//6)%2==0 else R['white'][4]
        for j in range(7):
            c.set(x+2+i,wy+1+j,col if j<6 or i%6 in(1,2,3,4) else None)
        c.set(x+2+i,wy+7,darken(col,.7))
    L=[]
    for wx in (10,w-30):
        window(c,x+wx,wy+11,20,10,box=False);L.append([x+wx+10,wy+16])
        c.rect(x+wx+2,wy+18,4,3,R['gold'][3]);c.rect(x+wx+8,wy+17,3,4,R['red'][3]);c.rect(x+wx+13,wy+18,4,3,R['blue'][3])
    sign(c,dx+15,wy-9,14,10,'potion')
    save_building('shop',c,12,dx+7,L)

def smithy():
    w,wh,rh=96,30,26
    c=C(w+8,rh+wh+16);x=4;ry=14;wy=ry+rh
    chimney(c,x+14,0,26,R['stone']);
    stone_course(c,x,wy,w,wh,R['stone'],cw=9,ch=5)
    c.rect(x,wy,w,3,(20,14,30,110))
    shingle_roof(c,x-2,ry,w+4,rh,R['stone'],slant=3)
    # open forge
    fx=x+10;c.rect(fx,wy+6,36,wh-6,R['black'][0]);c.hline(fx-2,wy+5,40,R['wood'][2]);c.vline(fx-2,wy+5,wh-5,R['wood'][2]);c.vline(fx+36,wy+5,wh-5,R['wood'][1])
    c.rect(fx+8,wy+14,16,10,R['fire'][1]);c.rect(fx+10,wy+16,12,6,R['fire'][2]);c.rect(fx+13,wy+18,6,3,R['fire'][4])
    dx=x+w-30;door(c,dx,wy+wh-21,14,20,frame=R['stone'])
    sign(c,dx-16,wy+6,14,12,'sword')
    save_building('smithy',c,12,dx+7,[[fx+16,wy+18]])

def guild():
    w,wh,rh=104,40,32
    c=C(w+8,rh+wh+18);x=4;ry=16;wy=ry+rh
    plank_wall(c,x,wy,w,wh-6,R['wood'])
    stone_course(c,x,wy+wh-6,w,6,R['cobble'])
    shingle_roof(c,x-2,ry,w+4,rh,R['green'],slant=4)
    dx=x+w//2-8;door(c,dx,wy+wh-24,16,23,rm=R['dwood'])
    L=[]
    for wx in (12,w-24):
        window(c,x+wx,wy+6,12,12);L.append([x+wx+6,wy+12])
    gable(c,dx+8,ry+rh-22,34,18,R['green'],wall=R['wood'],beam=R['dwood'])
    # antler trophy on gable
    gx=dx+8;gy=ry+rh-10
    c.line(gx,gy+3,gx-7,gy-4,R['white'][3]);c.line(gx,gy+3,gx+7,gy-4,R['white'][3]);c.line(gx-4,gy,gx-6,gy+1,R['white'][2]);c.line(gx+4,gy,gx+6,gy+1,R['white'][2]);c.rect(gx-1,gy+2,3,4,R['wood'][4])
    banner(c,x+6,wy+22,9,12,R['green'],R['gold'][3]);banner(c,x+w-16,wy+22,9,12,R['green'],R['gold'][3])
    lamp_hanging(c,dx-6,wy+wh-34);lamp_hanging(c,dx+22,wy+wh-34);L+=[[dx-6,wy+wh-29],[dx+22,wy+wh-29]]
    save_building('guild',c,14,dx+8,L)

def university():
    w,wh,rh=168,52,34
    tower_h=52
    c=C(w+8,rh+wh+tower_h+8);x=4;ry=tower_h+4;wy=ry+rh
    # main stone body
    stone_course(c,x,wy,w,wh,R['plaster'],cw=11,ch=5)
    c.rect(x,wy,w,4,(30,18,50,90))
    shingle_roof(c,x-2,ry,w+4,rh,R['blue'],slant=5)
    # central clock tower
    tx=x+w//2-16;tw=32
    stone_course(c,tx,14,tw,ry+rh-14,R['plaster'],cw=9,ch=5);c.vline(tx,14,ry+rh-14,R['plaster'][4]);c.vline(tx+tw-1,14,ry+rh-14,R['plaster'][0])
    shingle_roof(c,tx-3,0,tw+6,14,R['blue'],slant=12,rowh=3,ridge=False)
    c.vline(tx+tw//2,0,3,R['gold'][3])
    c.disc(tx+tw//2,28,8,R['white'][4]);c.disc(tx+tw//2,28,9,R['gold'][2]);c.disc(tx+tw//2,28,8,R['white'][4])
    c.vline(tx+tw//2,22,6,R['black'][0]);c.hline(tx+tw//2,28,4,R['black'][0])
    L=[]
    window(c,tx+11,44,10,12,arch=True,frame=R['stone']);L.append([tx+16,50])
    # columned portico
    px=x+w//2-30;pw=60;py=wy+4
    for i in range(0,5):
        cx=px+2+i*13
        c.rect(cx,py+6,6,wh-12,R['white'][3]);c.vline(cx,py+6,wh-12,R['white'][4]);c.vline(cx+5,py+6,wh-12,R['white'][1]);c.rect(cx-1,py+wh-7,8,2,R['white'][2]);c.rect(cx-1,py+5,8,2,R['white'][4])
    for j in range(8):
        half=int((j+1)/8*(pw/2+3))
        c.hline(px+pw//2-half,py-5+j,half*2,R['white'][3])
    c.hline(px-3,py+3,pw+6,R['white'][2]);c.disc(px+pw//2,py-1,2,R['gold'][3])
    dx=x+w//2-9;c.rect(dx-2,wy+wh-30,22,30,R['black'][1]);door(c,dx,wy+wh-26,18,25,rm=R['blue'],frame=R['white'])
    for wx in (14,36,w-48,w-26):
        window(c,x+wx,wy+10,12,18,arch=True,frame=R['stone']);L.append([x+wx+6,wy+18])
        window(c,x+wx,wy+33,12,10,frame=R['stone']) ;L.append([x+wx+6,wy+38])
    stone_course(c,x,wy+wh-4,w,4,R['stone'])
    banner(c,x+62-8,wy+10,8,14,R['blue'],R['gold'][3]);banner(c,x+w-62,wy+10,8,14,R['blue'],R['gold'][3])
    save_building('university',c,16,dx+9,L)

def library():
    w,wh,rh=84,42,26
    c=C(w+8,rh+wh+6);x=4;ry=4;wy=ry+rh
    stone_course(c,x,wy,w,wh,R['cobble'],cw=11,ch=5);c.rect(x,wy,w,4,(30,18,50,90))
    shingle_roof(c,x-2,ry,w+4,rh,R['stone'],slant=3)
    L=[]
    for wx in (8,w-22):
        window(c,x+wx,wy+7,14,24,arch=True,frame=R['stone']);L.append([x+wx+7,wy+18])
    dx=x+w//2-8;door(c,dx,wy+wh-25,16,24,arch=True,frame=R['stone'])
    sign(c,dx+1,wy+3,14,10,'book')
    save_building('library',c,14,dx+8,L)

def mage_school():
    w,wh,rh=96,36,26;tw=44;th=96
    c=C(w+tw+10,th+rh+14);tx=w-6+4;ty=20;x=4;ry=th-wh-rh+14+rh-rh;wy=c.h-wh-2;ry=wy-rh
    # hall
    stone_course(c,x,wy,w,wh,R['purple'],cw=9,ch=4)
    c.rect(x,wy,w,4,(20,12,40,100))
    shingle_roof(c,x-2,ry,w+4,rh,R['purple'],slant=4)
    # tower : cylinder lit by column ramp
    tb=c.h-2
    rm=R['stone']
    for i in range(tw):
        u=(i+.5)/tw*2-1;l=(1-u*u)**.5*.8-u*.35
        k=max(0,min(4,int(l*5)))
        for j in range(ty,tb):
            cw=9;row=j//4;off=(i+row*4)%cw
            q=k
            if j%4==3 or off==cw-1: q=max(0,k-1)
            c.set(tx+i,j,rm[q])
    # cone roof
    ch=ty+2
    for j in range(ch):
        half=int((j+1)/ch*(tw/2+5))
        for i in range(-half,half+1):
            u=i/max(1,half);l=(1-u*u)**.5*.8-u*.35
            k=max(0,min(5,int(l*5)));row=j//3
            if j%3==2: k=max(0,k-1)
            c.set(tx+tw//2+i,j,R['purple'][k])
    c.hline(tx-5,ch,tw+10,R['purple'][0]);c.vline(tx+tw//2,0,3,R['gold'][4]);c.set(tx+tw//2-1,1,R['gold'][3]);c.set(tx+tw//2+1,1,R['gold'][3])
    L=[]
    for wy2 in (34,60):
        cxw=tx+tw//2-3
        c.rect(cxw-1,wy2-1,8,14,R['stone'][0]);c.rect(cxw,wy2,6,12,R['magic'][3]);c.vline(cxw+3,wy2,12,R['magic'][1]);c.hline(cxw,wy2+6,6,R['magic'][1]);L.append([cxw+3,wy2+6,'magic'])
    # hall windows glowing faintly
    for wx in (10,w-24):
        c.rect(x+wx-1,wy+7,14,18,R['stone'][1]);c.rect(x+wx,wy+8,12,16,R['magic'][2]);c.vline(x+wx+6,wy+8,16,R['magic'][0]);c.hline(x+wx,wy+15,12,R['magic'][0]);L.append([x+wx+6,wy+15,'magic'])
    dx=x+w//2-9;door(c,dx,wy+wh-25,18,24,rm=R['purple'],frame=R['stone'])
    sign(c,dx+2,wy+3,14,10,'star')
    # rune ring over door
    save_building('mage_school',c,14,dx+9,L)

def temple():
    """Stave-church inspired tiered timber temple (fictional faith 'Aesir-like')."""
    W=88;c=C(W+24,132);cx=c.w//2
    base=c.h-2;wh=32
    plank_wall(c,cx-W//2,base-wh,W,wh,R['dwood'],pw=4)
    tiers=[(W+10,26,base-wh-22),(W-24,22,base-wh-22-30),(W-48,22,base-wh-22-30-28)]
    # upper stave walls first
    plank_wall(c,cx-(W-34)//2,base-wh-46,W-34,26,R['dwood'],pw=4)
    plank_wall(c,cx-(W-58)//2,base-wh-74,W-58,28,R['dwood'],pw=4)
    for tw,th,ty in tiers:
        shingle_roof(c,cx-tw//2,ty,tw,th,R['dwood'],slant=6,rowh=3)
    # dragon-ish ridge finials
    for tw,th,ty in tiers:
        for s in (-1,1):
            ex=cx+s*(tw//2-6);c.line(ex,ty,ex+s*6,ty-6,R['wood'][3]);c.line(ex+s*6,ty-6,ex+s*4,ty-8,R['wood'][4]);c.set(ex+s*5,ty-7,R['fire'][3])
    tp=tiers[-1]
    c.line(cx,tp[2]-5,cx,tp[2],R['wood'][4]);c.disc(cx,tp[2]-8,3,R['gold'][3]);c.disc(cx,tp[2]-8,1.5,R['dwood'][1])
    L=[]
    dx=cx-8;door(c,dx,base-25,16,24,rm=R['wood'],frame=R['wood'])
    # rune carved band
    for i in range(cx-W//2+4,cx+W//2-4,5):
        c.vline(i,base-wh+3,4,R['gold'][2]);c.set(i+1,base-wh+4,R['gold'][3])
    for wx in (cx-30,cx+22):
        c.rect(wx-1,base-22,9,12,R['wood'][1]);c.rect(wx,base-21,7,10,R['fire'][2]);c.vline(wx+3,base-21,10,R['wood'][0]);L.append([wx+3,base-16])
    save_building('temple',c,14,cx,L)

def townhall():
    w,wh,rh=136,46,32
    c=C(w+8,rh+wh+26);x=4;ry=22;wy=ry+rh
    stone_course(c,x,wy,w,wh,R['cobble'],cw=11,ch=5);c.rect(x,wy,w,4,(30,18,50,90))
    shingle_roof(c,x-2,ry,w+4,rh,R['red'],slant=4)
    tx=x+w//2-14
    stone_course(c,tx,6,28,ry+rh-6,R['cobble'],cw=9,ch=5);c.vline(tx,6,ry+rh-6,R['cobble'][4]);c.vline(tx+27,6,ry+rh-6,R['cobble'][0])
    for i in range(0,28,6): c.rect(tx+i,2,4,5,R['cobble'][3])
    L=[]
    c.vline(tx+14,-8+8,6,R['wood'][2]);window(c,tx+9,14,10,14,arch=True,frame=R['stone']);L.append([tx+14,20])
    dx=x+w//2-9;door(c,dx,wy+wh-26,18,25,rm=R['red'],frame=R['stone'])
    for wx in (12,34,w-46,w-24):
        window(c,x+wx,wy+10,12,14,arch=True,frame=R['stone']);L.append([x+wx+6,wy+17])
    banner(c,dx-14,wy+6,9,20,R['red'],R['gold'][3]);banner(c,dx+24,wy+6,9,20,R['red'],R['gold'][3])
    save_building('townhall',c,14,dx+9,L)

def jail():
    w,wh,rh=64,30,18
    c=C(w+8,rh+wh+8);x=4;ry=6;wy=ry+rh
    stone_course(c,x,wy,w,wh,R['stone'],cw=9,ch=5)
    shingle_roof(c,x-2,ry,w+4,rh,R['stone'],slant=2)
    dx=x+w//2-7;door(c,dx,wy+wh-21,14,20,rm=R['iron'],frame=R['stone'],arch=False)
    for wx in (8,w-16):
        c.rect(x+wx,wy+7,8,8,R['black'][0])
        for i in range(0,8,2): c.vline(x+wx+i,wy+7,8,R['iron'][3])
    save_building('jail',c,12,dx+7,[])

def buildable_house():
    house('house_player',w=72,wh=30,rh=30,roof='thatch',door_rel=.5,box=False,shut='wood')

def trees():
    def oak(name,leaf,tr=R['wood'],seed=1,w=56,h=72):
        """Gnarled broadleaf: crooked trunk and limbs, ragged canopy of many leaf clumps, dark underside."""
        c=C(w,h);r=random.Random(seed);cx=w//2;base=h-3
        lean=r.choice((-1,1))
        # trunk with root flare and bark streaks
        for j in range(26):
            y=base-j;x0=cx-3+int(lean*j/14);ww=6+(2 if j<3 else 0)
            for i in range(ww):
                k=2 if i in (ww//2,ww//2-1) else (3 if i<2 else 1)
                if (i*5+j*3)%7==0: k=max(0,k-1)
                c.set(x0+i-(1 if j<3 else 0),y,tr[min(len(tr)-1,k)])
        limbs=[(cx+lean*2,base-18,cx-13,base-34),(cx+lean*2,base-20,cx+14,base-36),(cx+lean,base-24,cx+lean*3,base-44),(cx,base-16,cx-6,base-30)]
        for (a,b,d,e) in limbs: c.line(a,b,d,e,tr[2]);c.line(a+1,b,d+1,e,tr[1])
        # canopy: clumps clustered on the limb ends, top-left lit, holes where the sky shows through
        clumps=[]
        for (a,b,d,e) in limbs:
            for i in range(6):
                clumps.append((d+r.uniform(-9,9),e+r.uniform(-8,6),r.uniform(4,7)))
        for i in range(10):
            ang=r.random()*6.28;dd=r.random()**.5
            clumps.append((cx+lean*3+math.cos(ang)*dd*(w/2-8),(h-48)+math.sin(ang)*dd*14,r.uniform(4,6.5)))
        clumps.sort(key=lambda q:-q[1])
        for (bx,by,rd) in clumps:
            for j in range(int(by-rd-1),int(by+rd+2)):
                for i in range(int(bx-rd-1),int(bx+rd+2)):
                    u=(i-bx)/rd;v=(j-by)/rd;dd=u*u+v*v
                    if dd>1: continue
                    # ragged edge: knock out pixels near the rim
                    if dd>.7 and ((i*7+j*13+seed)%5)<2: continue
                    l=-u*.6-v*.75+(1-dd)*.35
                    k=1+int(max(0,min(.999,(l+.6)/1.6))*(len(leaf)-2))
                    if ((i*3+j*5+seed)%6)==0: k=max(1,k-1)          # leaf texture
                    if j>by+rd*.35: k=max(1,k-1)                       # underside
                    c.set(i,j,leaf[k])
        # a few dark gaps with branches visible through them
        for i in range(4):
            gx=int(cx+r.uniform(-10,10));gy=int(h-46+r.uniform(-6,8))
            c.set(gx,gy,leaf[0]);c.set(gx+1,gy,leaf[0]);c.set(gx,gy+1,tr[1])
        c.outline();c.save(out('env/%s.png'%name));META['props'][name]={'w':w,'h':h,'r':4}
    oak('oak1',R['leaf_a'],seed=3);oak('oak2',R['leaf_a'],seed=8,w=60,h=78);oak('oak3',R['leaf_b'],seed=5)
    oak('oak_dark',R['leaf_d'],tr=R['dwood'],seed=12);oak('oak_dark2',R['leaf_d'],tr=R['dwood'],seed=16,w=60,h=80)
    oak('birch',R['leaf_a'],tr=R['white'],seed=21,w=44,h=64)
    def pine(name,leaf,seed=1,w=40,h=76):
        """Tall spruce: drooping ragged tiers, dark core, snow-catching upper edges."""
        c=C(w,h);cx=w//2;base=h-3;r=random.Random(seed)
        c.rect(cx-2,base-12,4,12,R['dwood'][2]);c.vline(cx-2,base-12,12,R['dwood'][3])
        tiers=9
        for t in range(tiers):
            ty=base-10-t*7
            hw=int(17-t*1.7)
            hh=9
            for j in range(hh):
                half=int(((j+1)/hh)**.8*hw)
                for i in range(-half,half+1):
                    u=i/max(1,half)
                    # drooping tips: outer pixels hang lower
                    jj=ty-hh+j+(1 if abs(u)>.75 else 0)
                    if abs(u)>.6 and ((i*5+j*3+t+seed)%4)==0: continue
                    k=2+(1 if u<-.25 else 0)-(1 if u>.4 else 0)
                    if j<2 and u<.3: k+=1
                    if j>hh-3: k=min(k,1)
                    if ((i+j*2+t)%6)==0: k-=1
                    c.set(cx+i,jj,leaf[max(0,min(len(leaf)-1,k))])
        c.vline(cx,base-10-tiers*7-3,4,leaf[2])
        c.outline();c.save(out('env/%s.png'%name));META['props'][name]={'w':w,'h':h,'r':3}
    pine('pine1',R['leaf_b']);pine('pine_dark',R['leaf_d'],seed=4)
    def bush(name,leaf,seed=1,w=24,h=18,berries=None):
        c=C(w,h);r=random.Random(seed)
        for i in range(6):
            c.shaded_disc(r.uniform(7,w-7),r.uniform(8,h-6),r.uniform(4,6),leaf,lo=1)
        if berries:
            for i in range(6): c.set(r.randint(5,w-6),r.randint(4,h-5),berries)
        c.outline();c.save(out('env/%s.png'%name));META['props'][name]={'w':w,'h':h,'r':5}
    bush('bush1',R['leaf_a'],2);bush('bush2',R['leaf_b'],5);bush('bush_berry',R['leaf_a'],9,berries=R['red'][4]);bush('bush_dark',R['leaf_d'],12)
    def rock(name,rm,w,h,seed):
        c=C(w,h);r=random.Random(seed)
        for i in range(3):
            c.shaded_disc(r.uniform(w*.35,w*.65),r.uniform(h*.5,h*.7),r.uniform(w*.25,w*.38),rm,ry=r.uniform(h*.25,h*.4),lo=0,hi=4)
        c.outline();c.save(out('env/%s.png'%name));META['props'][name]={'w':w,'h':h,'r':w//3}
    rock('rock1',R['stone'],20,16,1);rock('rock2',R['stone'],32,24,3);rock('rock_moss',R['stone'],26,20,5)
    # moss on rock_moss omitted intentionally
    c=C(22,12);c.rect(2,3,18,7,R['wood'][2]);c.hline(2,3,18,R['wood'][3]);c.hline(2,9,18,R['wood'][1]);c.disc(19,6,3,R['wood'][3],ry=4);c.disc(19,6,1.5,R['wood'][4]);c.outline();c.save(out('env/log.png'));META['props']['log']={'w':22,'h':12,'r':5}
    c=C(14,12);c.rect(2,4,10,7,R['wood'][2]);c.disc(7,4,5,R['wood'][4],ry=2);c.disc(7,4,2,R['wood'][3],ry=1);c.outline();c.save(out('env/stump.png'));META['props']['stump']={'w':14,'h':12,'r':5}

def prop(name,w,h,fn,r=5,extra=None):
    c=C(w,h);fn(c);c.outline();c.save(out('env/%s.png'%name));META['props'][name]={'w':w,'h':h,'r':r};
    if extra: META['props'][name].update(extra)

def props():
    def well(c):
        stone_course(c,4,18,24,12,R['stone'],cw=5,ch=3);c.hline(4,18,24,R['stone'][4]);c.rect(6,19,20,2,R['water'][1])
        c.rect(6,4,3,16,R['wood'][2]);c.rect(23,4,3,16,R['wood'][1])
        shingle_roof(c,2,0,28,8,R['red'],rowh=3,slant=3,ridge=False);c.vline(16,8,8,R['iron'][2]);c.rect(14,14,5,4,R['wood'][3])
    prop('well',32,32,well,11)
    def lamp(c):
        c.rect(6,8,3,22,R['iron'][1]);c.vline(6,8,22,R['iron'][2]);c.rect(5,28,5,2,R['iron'][1]);c.hline(3,6,9,R['iron'][2]);c.rect(3,0,9,7,R['iron'][1]);c.rect(4,1,7,5,R['gold'][4]);c.rect(6,2,3,3,R['white'][4])
    prop('lamp',15,31,lamp,3,{'light':[7,4]})
    def stall(col):
        def f(c):
            c.rect(4,12,3,20,R['wood'][2]);c.rect(35,12,3,20,R['wood'][1])
            for i in range(42):
                cc=R[col][3] if (i//6)%2==0 else R['white'][4]
                for j in range(10): c.set(i,6+j-(0),cc if j<9 else darken(cc,.6))
                c.set(i,5,darken(cc,.85))
            c.rect(3,22,36,9,R['wood'][2]);c.hline(3,22,36,R['wood'][4]);c.hline(3,30,36,R['wood'][0])
            for i,cc in enumerate(['red','gold','green','orange']):
                c.disc(8+i*9,20,3,R[cc][3]);c.set(7+i*9,19,R[cc][4])
        return f
    prop('stall_red',42,34,stall('red'),14);prop('stall_blue',42,34,stall('blue'),14)
    def barrel(c):
        c.rect(1,3,10,11,R['wood'][2]);c.disc(6,3,5,R['wood'][4],ry=2);c.disc(6,3,3,R['wood'][1],ry=1);c.hline(1,6,10,R['iron'][2]);c.hline(1,11,10,R['iron'][2]);c.vline(9,4,10,R['wood'][1]);c.vline(2,5,8,R['wood'][3])
    prop('barrel',12,15,barrel,5)
    def crate(c):
        c.rect(0,4,14,10,R['wood'][2]);c.rect(0,1,14,3,R['wood'][4]);c.hline(0,4,14,R['wood'][0]);c.line(1,5,12,12,R['wood'][1]);c.rect(0,5,2,9,R['wood'][3]);c.rect(12,5,2,9,R['wood'][1])
    prop('crate',14,14,crate,6)
    def fence(c):
        c.rect(2,2,3,12,R['wood'][3]);c.rect(11,2,3,12,R['wood'][2]);c.hline(0,5,16,R['wood'][4]);c.hline(0,6,16,R['wood'][1]);c.hline(0,10,16,R['wood'][3]);c.hline(0,11,16,R['wood'][1])
    prop('fence',16,14,fence,3)
    def bench(c):
        c.rect(0,7,24,3,R['wood'][3]);c.hline(0,7,24,R['wood'][4]);c.rect(2,10,2,4,R['wood'][1]);c.rect(20,10,2,4,R['wood'][1]);c.rect(0,1,24,3,R['wood'][2]);c.hline(0,1,24,R['wood'][4]);c.rect(2,2,2,6,R['wood'][1]);c.rect(20,2,2,6,R['wood'][1])
    prop('bench',24,14,bench,4)
    def statue(c):
        stone_course(c,4,30,24,10,R['stone'],cw=8,ch=3);c.hline(2,29,28,R['stone'][4])
        c.rect(12,10,8,20,R['stone'][3]);c.vline(12,10,20,R['stone'][4]);c.vline(19,10,20,R['stone'][1]);c.disc(16,6,4,R['stone'][4]);c.line(21,2,21,22,R['stone'][4]);c.rect(20,12,3,2,R['stone'][2]);c.rect(9,12,3,8,R['stone'][2])
    prop('statue',32,40,statue,10)
    def board(c):
        c.rect(1,6,3,20,R['wood'][2]);c.rect(26,6,3,20,R['wood'][1]);c.rect(0,2,30,18,R['wood'][2]);c.rect(1,3,28,16,R['wood'][1])
        c.rect(0,0,30,3,R['green'][3]);c.hline(0,0,30,R['green'][4])
        for x,y,col in((3,5,'white'),(12,4,'plaster'),(21,6,'white'),(6,12,'plaster'),(16,12,'white')):
            c.rect(x,y,7,6,R[col][3]);c.hline(x+1,y+2,5,R['gray'][2]);c.set(x+3,y,R['red'][3])
    prop('board',30,27,board,6)
    def dummy(c):
        c.rect(7,8,2,18,R['wood'][2]);c.hline(0,12,16,R['wood'][3]);c.rect(4,9,8,10,R['thatch'][3]);c.vline(4,9,10,R['thatch'][4]);c.vline(11,9,10,R['thatch'][1]);c.disc(8,5,4,R['thatch'][3]);c.set(6,5,OUT);c.set(10,5,OUT);c.hline(7,14,2,R['red'][2]);c.hline(5,15,6,R['red'][3])
    prop('dummy',16,27,dummy,4)
    def target(c):
        c.rect(7,16,2,10,R['wood'][2]);c.disc(8,9,8,R['white'][4]);c.disc(8,9,5.5,R['red'][3]);c.disc(8,9,3,R['white'][4]);c.disc(8,9,1.3,R['red'][3])
    prop('target',17,27,target,4)
    def hay(c):
        c.shaded_disc(10,10,9,R['thatch'],ry=7,lo=1)
        for i in range(8): c.set(3+i*2,6+(i%3)*3,R['thatch'][5])
    prop('hay',20,18,hay,7)
    def scare(c):
        c.rect(9,8,2,22,R['wood'][2]);c.hline(0,12,20,R['wood'][3]);c.disc(10,6,4,R['thatch'][3]);c.rect(5,10,10,10,R['red'][2]);c.hline(5,10,10,R['red'][3]);c.rect(5,0,10,3,R['wood'][1]);c.hline(3,3,14,R['wood'][2])
    prop('scarecrow',20,30,scare,3)
    def tomb(c):
        c.rect(2,3,12,14,R['stone'][3]);c.disc(8,4,6,R['stone'][4],ry=3);c.vline(13,4,13,R['stone'][1]);c.vline(8,6,6,R['stone'][1]);c.hline(5,8,7,R['stone'][1])
    prop('runestone',16,18,tomb,5)
    def ruin(c):
        stone_course(c,0,8,44,28,R['stone'],cw=8,ch=4)
        for x,h in((6,8),(14,4),(26,6),(36,2)):
            c.rect(x,8-h,6,h,R['stone'][3])
        for i in range(10,28):
            for j in range(16,36):
                if ((i-19)/9)**2+((j-22)/9)**2<1 or j>22: c.set(i,j,R['black'][1])
        for i in range(0,44,2):
            if i%6==0: c.vline(i,8,3,R['leaf_a'][3])
    prop('ruin',44,36,ruin,12)
    def nest(c):
        c.shaded_disc(13,8,12,R['thatch'],ry=6,lo=0,hi=3);c.disc(13,7,7,R['dwood'][1],ry=3)
        c.disc(9,7,2,R['white'][4]);c.disc(15,6,2,R['white'][3]);c.disc(13,9,2,R['white'][4])
    prop('nest',26,16,nest,6)
    def herb(c):
        for i,(x,h) in enumerate(((3,6),(6,9),(9,7))):
            c.vline(x,11-h,h,R['leaf_a'][3]);c.set(x-1,11-h+2,R['leaf_a'][4]);c.set(x+1,11-h+3,R['leaf_a'][4])
            c.disc(x,10-h,1.2,R['magic'][3]);c.set(x,10-h,R['magic'][4])
    prop('herb',12,12,herb,0)
    def glowcap(c):
        c.rect(5,6,3,6,R['white'][3]);c.disc(6,5,5,R['teal'][4],ry=3);c.hline(3,4,3,R['frost'][4]);c.rect(1,8,2,4,R['white'][3]);c.disc(2,8,2.4,R['teal'][3],ry=1.5)
    prop('glowcap',12,12,glowcap,0,{'light':[6,4]})
    def bridge(c):
        for i in range(c.w):
            for j in range(c.h):
                q=2+((i//4)%3==0)
                if i%4==0: q=0
                if j<4 or j>=c.h-4: q=1 if j in(0,c.h-1) else 3
                c.set(i,j,R['wood'][q])
        for i in range(0,c.w,12):
            c.rect(i,0,3,4,R['wood'][4]);c.rect(i,c.h-4,3,4,R['wood'][4])
    c=C(96,40);bridge(c);c.save(out('env/bridge.png'));META['props']['bridge']={'w':96,'h':40,'r':0}
    def signpost(c):
        c.rect(7,6,2,14,R['wood'][2]);c.rect(1,2,14,6,R['wood'][3]);c.hline(1,2,14,R['wood'][4]);c.hline(1,7,14,R['wood'][1]);c.hline(3,4,9,R['wood'][0])
    prop('signpost',16,20,signpost,2)
    def pot(c):
        c.rect(1,6,8,6,R['red'][3]);c.vline(8,6,6,R['red'][1]);c.hline(0,6,10,R['red'][4]);c.shaded_disc(5,3,4,R['leaf_a'],lo=1)
    prop('plant_pot',10,12,pot,3)
    def crop(stage,kind):
        def f(c):
            c.rect(1,10,14,4,R['dirt'][1]); c.hline(1,10,14,R['dirt'][2])
            if stage==0:
                for x in (4,8,12): c.set(x,11,R['dirt'][0])
                return
            col=R['leaf_a'] if kind=='turnip' else R['thatch']
            for x in (4,8,12):
                h=2+stage*2
                if kind=='turnip':
                    c.vline(x,11-h,h,col[3]); c.set(x-1,11-h,col[4]); c.set(x+1,11-h+1,col[4])
                    if stage==3: c.rect(x-1,9,3,2,R['pink'][4]); c.set(x,9,R['white'][4])
                else:
                    c.vline(x,11-h,h,col[2 if stage<3 else 4]); c.vline(x+1,12-h,h-1,col[1 if stage<3 else 3])
                    if stage==3: c.rect(x,11-h-2,2,3,R['gold'][3])
        return f
    for k in ('turnip','wheat'):
        for st in range(4): prop('crop_%s_%d'%(k,st),16,14,crop(st,k),0)
    # interior furniture
    def bed(rm):
        def f(c):
            c.rect(0,0,18,4,R['wood'][3]);c.hline(0,0,18,R['wood'][4]);c.rect(0,4,18,24,R['wood'][1]);c.rect(1,4,16,22,R['white'][3]);c.rect(3,5,12,6,R['white'][4]);c.hline(3,10,12,R['white'][1]);c.rect(1,12,16,14,R[rm][3]);c.hline(1,12,16,R[rm][4]);c.vline(16,12,14,R[rm][1])
        return f
    prop('bed',18,28,bed('red'),0,{'solid':[18,24]});prop('bed_blue',18,28,bed('blue'),0,{'solid':[18,24]});prop('bed_plain',18,28,bed('thatch'),0,{'solid':[18,24]})
    def table(c):
        c.rect(0,2,32,13,R['wood'][3]);c.hline(0,2,32,R['wood'][5]);c.hline(0,14,32,R['wood'][1]);c.rect(2,15,3,6,R['wood'][1]);c.rect(27,15,3,6,R['wood'][1])
        for i in range(4,30,7): c.vline(i,3,11,R['wood'][2])
    prop('table',32,21,table,0,{'solid':[32,12]})
    def chair(c):
        c.rect(1,0,10,8,R['wood'][2]);c.hline(1,0,10,R['wood'][4]);c.rect(1,8,10,4,R['wood'][3]);c.rect(1,12,2,4,R['wood'][1]);c.rect(9,12,2,4,R['wood'][1])
    prop('chair',12,16,chair,0,{'solid':[12,6]})
    def shelf(c):
        c.rect(0,0,32,32,R['wood'][1]);c.rect(1,1,30,30,R['wood'][0]);r=random.Random(4)
        for sy in (2,12,22):
            x=2
            while x<29:
                w=r.randint(2,3);h=r.randint(6,8);col=r.choice(['red','blue','green','purple','gold','teal','orange'])
                c.rect(x,sy+8-h,w,h,R[col][r.randint(2,3)]);c.vline(x,sy+8-h,h,R[col][4 if col!='teal' else 3]);x+=w+(r.random()<.2)
            c.hline(0,sy+8,32,R['wood'][3]);c.hline(0,sy+9,32,R['wood'][1])
    prop('bookshelf',32,32,shelf,0,{'solid':[32,10]})
    def counter(c):
        c.rect(0,6,48,14,R['wood'][2]);c.rect(0,0,48,6,R['wood'][4]);c.hline(0,0,48,R['wood'][5]);c.hline(0,6,48,R['wood'][0]);
        for i in range(4,46,11): c.rect(i,8,8,10,R['wood'][1])
    prop('counter',48,20,counter,0,{'solid':[48,14]})
    def fire(c):
        stone_course(c,0,0,32,28,R['stone'],cw=7,ch=4);c.rect(6,10,20,18,R['black'][0]);c.rect(10,20,12,5,R['fire'][1]);c.rect(12,17,8,6,R['fire'][2]);c.rect(14,15,4,6,R['fire'][3]);c.rect(15,20,2,3,R['fire'][4]);c.hline(-1+1,0,32,R['stone'][4])
    prop('fireplace',32,28,fire,0,{'solid':[32,8],'light':[16,20]})
    def chest(c):
        c.rect(0,5,16,9,R['wood'][2]);c.rect(0,1,16,5,R['wood'][3]);c.hline(0,1,16,R['wood'][4]);c.hline(0,6,16,R['iron'][2]);c.rect(7,5,3,4,R['gold'][3]);c.vline(2,1,13,R['iron'][2]);c.vline(13,1,13,R['iron'][2])
    prop('chest',16,14,chest,0,{'solid':[16,8]})
    def desk(c):
        c.rect(0,6,30,12,R['wood'][2]);c.rect(0,2,30,5,R['wood'][4]);c.hline(0,2,30,R['wood'][5]);c.rect(3,0,9,4,R['white'][4]);c.hline(4,1,7,R['gray'][2]);c.rect(16,0,3,3,R['black'][1]);c.vline(18,-1+1,2,R['white'][3]);c.disc(24,1,2,R['gold'][4]);c.rect(2,9,8,7,R['wood'][1]);c.rect(20,9,8,7,R['wood'][1])
    prop('desk',30,18,desk,0,{'solid':[30,12],'light':[24,1]})
    def anvil(c):
        c.rect(5,8,8,6,R['iron'][1]);c.rect(1,2,16,5,R['iron'][2]);c.hline(1,2,16,R['iron'][4]);c.rect(14,3,4,2,R['iron'][3]);c.rect(3,13,12,2,R['iron'][0])
    prop('anvil',18,15,anvil,0,{'solid':[18,8]})
    def altar(c):
        stone_course(c,0,10,30,14,R['stone'],cw=7,ch=4);c.hline(-1+1,10,30,R['stone'][5]);c.rect(4,5,3,6,R['white'][4]);c.set(5,3,R['fire'][3]);c.set(5,4,R['fire'][4]);c.rect(23,5,3,6,R['white'][4]);c.set(24,3,R['fire'][3]);c.set(24,4,R['fire'][4]);c.line(15,6,15,10,R['gold'][2]);c.disc(15,3,3,R['gold'][3]);c.disc(15,3,1.5,R['stone'][1])
    prop('altar',30,24,altar,0,{'solid':[30,12],'light':[15,3]})
    def cauldron(c):
        c.shaded_disc(10,12,9,R['iron'],ry=7,lo=0,hi=3);c.disc(10,6,8,R['iron'][3],ry=2.5);c.disc(10,6,6.5,R['magic'][2],ry=1.6);c.set(7,3,R['magic'][4]);c.set(12,1,R['magic'][3]);c.rect(4,18,2,2,R['iron'][0]);c.rect(14,18,2,2,R['iron'][0])
    prop('cauldron',20,20,cauldron,0,{'solid':[20,10],'light':[10,5]})
    def runecircle(c):
        m=R['magic']
        for a in range(0,360,4):
            t=math.radians(a);c.set(24+math.cos(t)*22,14+math.sin(t)*13,m[2]);
            if a%8==0: c.set(24+math.cos(t)*16,14+math.sin(t)*9,m[3])
        for k in range(6):
            t=k/6*6.28;c.rect(23+math.cos(t)*19,13+math.sin(t)*11,2,3,m[4])
    c=C(48,28);runecircle(c);c.save(out('env/runecircle.png'));META['props']['runecircle']={'w':48,'h':28,'r':0}
    def blackboard(c):
        c.rect(0,0,40,22,R['wood'][2]);c.rect(2,2,36,18,R['teal'][0]);
        c.line(5,6,16,6,R['white'][3]);c.line(5,10,12,10,R['white'][2]);c.disc(26,10,5,R['white'][2]);c.disc(26,10,4,R['teal'][0]);c.line(21,15,33,5,R['white'][3])
    prop('blackboard',40,22,blackboard,0,{'wall':True})
    def rugbig(rm):
        def f(c):
            c.rect(0,0,c.w,c.h,R[rm][2]);c.rect(2,2,c.w-4,c.h-4,R[rm][1]);c.rect(4,4,c.w-8,c.h-8,R[rm][3]);c.rect(6,6,c.w-12,c.h-12,R[rm][2])
            for i in range(0,c.w,3): c.set(i,0,R['gold'][3]);c.set(i,c.h-1,R['gold'][3])
        return f
    for nm,rm in(('rug_red','red'),('rug_blue','blue'),('rug_purple','purple')):
        c=C(48,32);rugbig(rm)(c);c.save(out('env/%s.png'%nm));META['props'][nm]={'w':48,'h':32,'r':0,'flat':True}
    def wardrobe(c):
        c.rect(0,0,22,30,R['wood'][2]);c.hline(0,0,22,R['wood'][4]);c.vline(11,1,28,R['wood'][0]);c.rect(2,3,7,24,R['wood'][3]);c.rect(13,3,7,24,R['wood'][3]);c.set(9,14,R['gold'][4]);c.set(13,14,R['gold'][4])
    prop('wardrobe',22,30,wardrobe,0,{'solid':[22,12]})
    def banner_w(c):
        banner(c,1,0,12,24,R['blue'],R['gold'][3])
    prop('wall_banner',14,28,banner_w,0,{'wall':True})
    def torch(c):
        c.rect(3,6,2,8,R['wood'][2]);c.rect(2,2,4,5,R['fire'][2]);c.rect(3,0,2,5,R['fire'][3]);c.set(3,3,R['fire'][4])
    prop('torch',8,14,torch,0,{'wall':True,'light':[4,2]})
    def tubb(c):
        c.rect(0,6,18,10,R['wood'][2]);c.hline(0,6,18,R['wood'][4]);c.rect(2,7,14,3,R['water'][3]);c.hline(0,12,18,R['iron'][2])
    prop('washtub',18,16,tubb,0,{'solid':[18,10]})

def icons():
    """16x16 item icons in one atlas; index mapping written to meta."""
    names=[]
    A=C(16*16,16*20)
    def add(name,fn):
        i=len(names);names.append(name);c=C(16,16);fn(c);c.outline();A.blit(c,(i%16)*16,(i//16)*16)
    def sword(col,hilt='gold',l=10):
        def f(c):
            for i in range(l): c.set(3+l-i+1,2+i,R[col][4]);c.set(4+l-i+1,2+i,R[col][3]);c.set(3+l-i,2+i,R[col][2])
            c.line(2,9,7,14,R[hilt][3]);c.line(1,14,4,11,R['wood'][2])
        return f
    add('sword_rust',sword('orange','wood'));add('sword_iron',sword('iron'));add('sword_steel',sword('white'));add('dagger',sword('iron','wood',6))
    def axe(c):
        c.line(3,14,11,3,R['wood'][3]);c.disc(11,5,4,R['iron'][3],ry=3.5);c.disc(13,4,2.5,R['iron'][4]);c.line(8,2,13,8,R['iron'][1])
    add('axe',axe)
    def staff(rm):
        def f(c):
            c.line(3,14,11,4,R['wood'][3]);c.disc(12,3,2.5,R[rm][3]);c.set(11,2,R[rm][4])
        return f
    add('staff_oak',staff('purple'));add('staff_rune',staff('frost'))
    def armor(rm):
        def f(c):
            c.rect(4,3,8,11,R[rm][2]);c.rect(1,3,3,5,R[rm][1]);c.rect(12,3,3,5,R[rm][1]);c.vline(4,3,11,R[rm][3]);c.hline(6,3,4,R['skin1'][2]);c.hline(4,9,8,R['wood'][1])
        return f
    add('armor_rags',armor('brown'));add('armor_leather',armor('wood'));add('armor_chain',armor('iron'));add('armor_robe',armor('purple'));add('armor_student',armor('blue'))
    def pot(rm):
        def f(c):
            c.rect(6,1,4,2,R['wood'][3]);c.rect(7,3,2,2,R['white'][3]);c.disc(8,10,4.5,R['white'][3]);c.disc(8,10.5,3.5,R[rm][3]);c.set(6,9,R['white'][4]);c.set(6,8,R['white'][4])
        return f
    add('potion_hp',pot('red'));add('potion_mp',pot('magic'));add('potion_st',pot('green'));add('antidote',pot('teal'))
    def bread(c): c.shaded_disc(8,9,6,R['thatch'],ry=4,lo=1);c.line(6,7,7,10,R['thatch'][1]);c.line(9,7,10,10,R['thatch'][1])
    add('bread',bread)
    def meat(c): c.shaded_disc(9,7,5,R['red'],ry=4,lo=1,hi=4);c.line(5,10,2,13,R['white'][4]);c.set(2,14,R['white'][3]);c.set(1,13,R['white'][3])
    add('meat',meat);
    def cooked(c): c.shaded_disc(9,7,5,R['wood'],ry=4,lo=1,hi=4);c.line(5,10,2,13,R['white'][4]);c.set(2,14,R['white'][3]);c.set(1,13,R['white'][3])
    add('meat_cooked',cooked)
    def stew(c): c.rect(3,8,10,5,R['wood'][2]);c.disc(8,8,5,R['wood'][3],ry=2);c.disc(8,8,4,R['orange'][3],ry=1.3);c.set(5,4,R['white'][3]);c.set(9,3,R['white'][3])
    add('stew',stew)
    def apple(c): c.shaded_disc(8,9,4.5,R['red'],lo=1,hi=4);c.vline(8,3,2,R['wood'][2]);c.set(9,3,R['leaf_a'][4])
    add('apple',apple)
    def water(c):
        c.rect(5,5,6,9,R['wood'][2]);c.disc(8,7,4,R['wood'][3]);c.rect(7,1,2,3,R['wood'][4]);c.hline(5,8,6,R['iron'][2]);c.set(6,6,R['water'][5])
    add('waterskin',water)
    def beer(c): c.rect(4,6,7,8,R['gold'][3]);c.rect(4,4,7,3,R['white'][4]);c.vline(11,7,5,R['wood'][2]);c.vline(12,7,5,R['wood'][2]);c.vline(4,6,8,R['gold'][4])
    add('ale',beer)
    def pelt(rm):
        def f(c): 
            c.rect(3,4,10,9,R[rm][2]);c.rect(1,3,3,3,R[rm][2]);c.rect(12,3,3,3,R[rm][2]);c.rect(1,12,3,3,R[rm][1]);c.rect(12,12,3,3,R[rm][1]);c.hline(4,5,8,R[rm][3]);c.vline(8,6,6,R[rm][1])
        return f
    add('pelt_wolf',pelt('wolf'));add('pelt_boar',pelt('boar'));add('pelt_mut',pelt('mut'))
    def fang(c): c.line(4,3,10,12,R['white'][4]);c.line(5,3,11,12,R['white'][3]);c.line(6,3,11,10,R['white'][2])
    add('fang',fang)
    def tusk(c): 
        for i in range(10): c.rect(3+i,12-int(i*i/9),2,2,R['white'][4 if i>4 else 3])
    add('tusk',tusk)
    def gel(rm):
        def f(c): c.shaded_disc(8,10,5,R[rm],ry=4,lo=1,hi=4);c.set(6,8,R[rm][4]);
        return f
    add('gel',gel('slime'));add('gel_mut',gel('mut'))
    def ear(c): c.shaded_disc(8,9,4,R['gob'],lo=1,hi=4);c.line(4,9,1,4,R['gob'][3])
    add('goblin_ear',ear)
    def coinbag(c): c.shaded_disc(8,10,5,R['brown'],lo=1,hi=4);c.rect(7,3,3,3,R['brown'][2]);c.disc(8,10,1.5,R['gold'][4])
    add('coin_pouch',coinbag)
    def book(rm):
        def f(c): c.rect(3,2,10,12,R[rm][2]);c.vline(3,2,12,R[rm][1]);c.rect(4,12,9,1,R['white'][4]);c.hline(5,5,6,R['gold'][3]);c.hline(5,7,4,R['gold'][2])
        return f
    add('book',book('blue'));add('book_red',book('red'));add('book_magic',book('purple'));add('book_old',book('brown'))
    def paper(c): c.rect(4,2,8,12,R['white'][4]);c.vline(11,3,11,R['white'][2]);[c.hline(5,4+i*2,6,R['gray'][2]) for i in range(4)]
    add('note',paper)
    def herb(c): c.line(8,14,8,5,R['leaf_a'][3]);c.disc(5,6,2.5,R['leaf_a'][4]);c.disc(11,7,2.5,R['leaf_a'][4]);c.disc(8,3,2,R['magic'][3])
    add('herb',herb)
    def cap(c): c.rect(7,8,3,6,R['white'][3]);c.disc(8,6,5,R['teal'][3],ry=3.5);c.hline(5,4,4,R['frost'][4])
    add('glowcap',cap)
    def gem(rm):
        def f(c):
            c.disc(8,8,4.5,R[rm][2]);c.line(5,5,8,3,R[rm][4]);c.set(6,6,R[rm][4]);c.set(7,7,R[rm][3]);c.set(10,10,R[rm][1])
        return f
    add('gem',gem('red'));add('crystal',gem('magic'));
    def key(c): c.disc(5,5,3,R['gold'][3]);c.disc(5,5,1.2,(0,0,0,0));c.clear_px(5,5);c.line(7,7,13,13,R['gold'][3]);c.hline(10,12,3,R['gold'][2])
    add('key',key)
    def seed(c):
        for x,y in((5,6),(9,5),(7,9),(11,9),(4,11)): c.rect(x,y,2,2,R['thatch'][4]);
    add('seed',seed)
    def bar(c):
        for i in range(8): c.hline(3+(8-i)//2,4+i,8,R['iron'][3 if i<3 else 2])
    add('iron_ore',bar)
    # furniture icons reuse a tiny stamp
    def fur(rm):
        def f(c): c.rect(3,5,10,6,R[rm][3]);c.hline(3,5,10,R[rm][4]);c.rect(4,11,2,3,R['wood'][1]);c.rect(10,11,2,3,R['wood'][1])
        return f
    add('furniture',fur('wood'));
    def flower(c):
        c.vline(8,8,6,R['leaf_a'][3]);[c.set(8+dx,5+dy,R['pink'][4]) for dx,dy in((0,-2),(2,0),(-2,0),(0,2))];c.disc(8,5,1,R['gold'][4])
    add('flower',flower)
    def trophy(c): c.rect(5,3,6,6,R['gold'][3]);c.vline(5,3,6,R['gold'][4]);c.rect(7,9,2,3,R['gold'][2]);c.hline(5,12,6,R['gold'][2])
    add('trophy',trophy)
    def turnip(c): c.shaded_disc(8,10,4.5,R['pink'],lo=1,hi=4);c.set(8,13,R['white'][4]);c.line(8,5,6,1,R['leaf_a'][3]);c.line(8,5,10,1,R['leaf_a'][4])
    add('turnip',turnip)
    def wheat(c):
        for x in (5,8,11): c.line(x,14,x+1,4,R['thatch'][2]);c.rect(x,2,2,4,R['gold'][3])
    add('wheat',wheat)
    def seedb(c): c.rect(4,5,8,9,R['thatch'][2]);c.hline(4,5,8,R['thatch'][4]);c.rect(6,3,4,2,R['brown'][2])
    add('seed_wheat',seedb)
    def ring(c):
        for j in range(16):
            for i in range(16):
                d=((i-8)**2+((j-10)*1.15)**2)**.5
                if 2.6<=d<=4.4: c.set(i,j,R['gold'][4] if i<8 and j<10 else (R['gold'][3] if d<3.6 else R['gold'][2]))
        c.disc(8,5,1.8,R['frost'][3]);c.set(8,4,R['white'][4])
    add('ring',ring)
    def home_meal(c):
        c.disc(8,10,6,R['white'][2],ry=2.5);c.disc(8,9,4.5,R['wood'][3],ry=1.8);c.disc(7,8,1.6,R['red'][3]);c.disc(10,9,1.4,R['leaf_a'][3]);c.set(9,3,R['white'][3]);c.set(6,4,R['white'][3])
    add('home_meal',home_meal)
    def letter(c):
        c.rect(3,5,10,7,R['thatch'][4]);c.line(3,5,8,9,R['thatch'][2]);c.line(12,5,8,9,R['thatch'][2]);c.disc(8,9,1.3,R['red'][3])
    add('love_letter',letter)
    # ---- river life: fish, rod, bait, dishes
    def fishi(body,belly,fin,eye_glow=None,long=False,spots=None):
        def f(c):
            L=12 if long else 10
            for i in range(L):
                t=i/(L-1); h=int(3.2*(1-abs(t-.45)*1.6)) if not long else 2
                for j in range(-h,h+1):
                    c.set(3+i,8+j,R[belly][3] if j>0 else (R[body][3] if j<0 else R[body][2]))
            c.set(3+L,7,R[fin][2]);c.set(3+L,9,R[fin][2]);c.set(4+L,6,R[fin][3]);c.set(4+L,10,R[fin][3]);c.set(3+L,8,R[fin][1])
            c.set(7,5,R[fin][3]);c.set(8,5,R[fin][2])
            c.set(5,7,eye_glow or R['black'][0]);c.set(5,6,R['white'][4])
            if spots:
                for (x,y) in ((8,7),(10,8),(12,7)): c.set(x,y,R[spots][3])
        return f
    add('fish_minnow',fishi('silver','white','silver'))
    add('fish_carp',fishi('gold','thatch','orange'))
    add('fish_trout',fishi('green','white','brown',spots='black'))
    add('fish_catfish',fishi('brown','dirt','dwood'))
    add('fish_rainbow',fishi('teal','pink','pink',spots='red'))
    add('fish_eel',fishi('frost','white','magic',eye_glow=R['magic'][4],long=True))
    add('fish_smelt',fishi('frost','white','silver'))
    add('fish_blackscale',fishi('black','mut','black',eye_glow=R['mut'][4],spots='mut'))
    def rod(c): c.line(2,14,13,2,R['wood'][3]);c.line(3,14,14,2,R['wood'][2]);c.line(13,2,13,10,R['white'][3]);c.set(13,11,R['red'][4]);c.rect(3,11,3,3,R['iron'][2])
    add('rod',rod)
    def worm(c): [c.set(4+i,9+int(1.5*math.sin(i*.9)),R['pink'][3 if i%2 else 4]) for i in range(9)];c.rect(3,11,10,3,R['dirt'][2])
    add('worm',worm)
    def boot(c): c.rect(5,3,5,9,R['brown'][2]);c.rect(5,10,8,3,R['brown'][2]);c.hline(5,3,5,R['brown'][4]);c.set(11,12,R['water'][4])
    add('junk_boot',boot)
    def bottle(col):
        def f(c): c.rect(6,2,4,3,R['wood'][3]);c.rect(5,5,6,9,R['white'][2]);c.rect(6,8,4,5,R[col][2]);c.set(6,6,R['white'][4])
        return f
    add('river_sample',bottle('black'));add('purifier',bottle('frost'))
    def dish(food,food2=None,soup=False):
        def f(c):
            c.disc(8,10,6,R['white'][2],ry=2.6);c.disc(8,9.5,5,R['white'][4],ry=2.2)
            if soup: c.disc(8,9,4,R[food][3],ry=1.6);c.set(6,8,R[food2 or food][4]);c.set(10,9,R[food2 or food][4])
            else: c.disc(8,8,3.4,R[food][3],ry=1.8);c.set(6,7,R[food][4]);c.hline(6,9,5,R[food][2])
            if food2 and not soup: c.set(10,7,R[food2][4]);c.set(5,8,R[food2][4])
            c.set(6,3,R['white'][3]);c.set(9,2,R['white'][3])
        return f
    add('dish_grilled_fish',dish('orange'));add('dish_fish_stew',dish('thatch','orange',True));add('dish_herb_trout',dish('orange','leaf_a'))
    add('dish_catfish_soup',dish('red','leaf_a',True));add('dish_fish_pie',dish('wood','thatch'));add('dish_eel_skewer',dish('magic','frost'))
    add('dish_turnip_soup',dish('pink','white',True));add('dish_hunter_skewer',dish('brown','leaf_a'));add('dish_burnt',dish('black'))
    import gen_expansion; gen_expansion.icons(add)
    import gen_items; gen_items.icons(add)
    A.save(out('icons.png'));META['icons']={n:i for i,n in enumerate(names)}

def ui():
    # 9-slice panels
    def panel(name,bg,bd,hi,lo,corner=None):
        c=C(24,24);c.rect(1,1,22,22,bg)
        c.hline(2,0,20,bd);c.hline(2,23,20,bd);c.vline(0,2,20,bd);c.vline(23,2,20,bd)
        c.set(1,1,bd);c.set(22,1,bd);c.set(1,22,bd);c.set(22,22,bd)
        c.hline(2,1,20,hi);c.vline(1,2,20,hi);c.hline(2,22,20,lo);c.vline(22,2,20,lo)
        if corner:
            for x,y in((3,3),(20,3),(3,20),(20,20)): c.set(x,y,corner)
        c.save(out('ui/%s.png'%name))
    P=hexc
    def mix(a,b,t): return tuple(int(a[i]+(b[i]-a[i])*t) for i in range(3))+(255,)
    def frame(name,top,bot,line,glint,size=32,ornate=True,inner=None,round_=2):
        """Illuminated frame: a vertical wash of colour, a dark rim, a fine gilt line set in from the edge, and (ornate)
        small gilt corner pieces with a bright stud. 9-slice with an 8px margin."""
        S=size; c=C(S,S); rim=P('#0c0912')
        for y in range(S):
            for x in range(S):
                d=min(x,y,S-1-x,S-1-y)
                # rounded outer corners
                cx=min(x,S-1-x); cy=min(y,S-1-y)
                if cx+cy<round_: continue
                col=mix(top,bot,y/(S-1))
                if d==0 or cx+cy==round_: col=rim
                elif d==1: col=mix(col,P('#ffffff'),.10) if y<S//2 else mix(col,P('#000000'),.25)
                elif d==2 and line: col=mix(line,P('#000000'),.15 if y<S//2 else .4)
                elif d==3 and inner: col=inner
                c.set(x,y,col)
        if ornate:
            for (ox,oy,sx,sy) in ((0,0,1,1),(S-1,0,-1,1),(0,S-1,1,-1),(S-1,S-1,-1,-1)):
                for k in range(2,7):
                    c.set(ox+sx*k,oy+sy*2,line); c.set(ox+sx*2,oy+sy*k,line)
                for k in range(3,6):
                    c.set(ox+sx*k,oy+sy*3,mix(line,P('#000000'),.35)); c.set(ox+sx*3,oy+sy*k,mix(line,P('#000000'),.35))
                c.set(ox+sx*4,oy+sy*4,glint); c.set(ox+sx*5,oy+sy*5,mix(line,P('#000000'),.2))
                c.set(ox+sx*7,oy+sy*2,glint); c.set(ox+sx*2,oy+sy*7,glint)
        c.save(out('ui/%s.png'%name))
    gold=P('#8f7646'); gl=P('#d9c592')      # v0.20 dark fantasy: tarnished bronze on black iron, no more indigo
    frame('panel',P('#1a191d'),P('#0e0d10'),gold,gl,inner=P('#060607'),round_=1)
    frame('dialog',P('#1d1b20'),P('#0d0c0f'),P('#a88a52'),gl,inner=P('#060607'),round_=1)
    frame('panel_light',P('#c9bc9c'),P('#a69878'),P('#5a4630'),P('#e8dcc0'),round_=1)
    # v0.19: buttons belong to the same indigo-and-gilt family as the windows (they used to be brown leather)
    frame('button',P('#26252a'),P('#19181c'),P('#3e3c44'),gl,size=24,ornate=False,round_=1)
    frame('button_hi',P('#3a2224'),P('#261618'),P('#b8965a'),gl,size=24,ornate=False,round_=1)
    frame('button_press',P('#121114'),P('#18171a'),P('#2e2c32'),gl,size=24,ornate=False,round_=1)
    frame('tab',P('#17161a'),P('#111013'),None,gl,size=24,ornate=False,round_=1)
    frame('tab_on',P('#34201f'),P('#221516'),P('#b8965a'),gl,size=24,ornate=False,round_=1)
    # keycap: a little raised key for control hints
    c=C(12,13)
    for y in range(13):
        for x in range(12):
            cx=min(x,11-x); cy=min(y,12-y)
            if cx+cy<1: continue
            col=P('#b4ab98') if y<10 else P('#6a6256')
            if y==0 or (cx+cy==1 and y<3): col=P('#d4ccb8')
            if x==0 or x==11 or y==12: col=P('#0c0b0d')
            if y==10: col=P('#8c8474')
            c.set(x,y,col)
    c.save(out('ui/key.png'))
    # small pill behind text drawn over the world
    c=C(12,12)
    for y in range(12):
        for x in range(12):
            cx=min(x,11-x); cy=min(y,11-y)
            if cx+cy<2: continue
            col=(10,10,12,228)
            if cx==0 or cy==0 or cx+cy==2: col=(52,50,56,235)
            c.set(x,y,col)
    c.save(out('ui/pill.png'))
    c=C(12,12)
    for y in range(12):
        for x in range(12):
            cx=min(x,11-x); cy=min(y,11-y)
            if cx+cy<2: continue
            col=(14,12,13,238)
            if cx==0 or cy==0 or cx+cy==2: col=(150,122,72,255)
            c.set(x,y,col)
    c.save(out('ui/pill_gold.png'))
    # speech bubble for barks: parchment with a dark rim
    c=C(12,12)
    for y in range(12):
        for x in range(12):
            cx=min(x,11-x); cy=min(y,11-y)
            if cx+cy<2: continue
            col=(206,196,170,240)
            if cx==0 or cy==0 or cx+cy==2: col=(40,28,40,255)
            elif y>=9: col=(170,160,134,240)
            c.set(x,y,col)
    c.save(out('ui/bubble.png'))
    frame('slot',P('#0e0d10'),P('#151417'),P('#302e34'),gl,size=24,ornate=False,round_=1)
    frame('slot_hi',P('#2e1c1c'),P('#201415'),P('#b8965a'),gl,size=24,ornate=False,round_=1)
    # bars
    # bars: a sunk track with a lit rim, and a glossy fill (bright line near the top, darker foot)
    c=C(6,8)
    for j,x in enumerate((P('#050506'),P('#0c0b0e'),P('#121114'),P('#121114'),P('#121114'),P('#161518'),P('#1a191c'),P('#3a383e'))): c.hline(0,j,6,x)
    c.vline(0,0,8,P('#050506')); c.vline(5,0,8,P('#050506')); c.save(out('ui/bar_bg.png'))
    def bar(nm,cols):
        c=C(4,6)
        for j,x in enumerate(cols): c.hline(0,j,4,P(x))
        c.save(out('ui/bar_%s.png'%nm))
    bar('hp',('#b4483e','#d88a78','#a02c28','#8a2222','#701a1e','#52121a'))
    bar('st',('#7c9a58','#aec088','#5e8040','#4c6c36','#3a562c','#283e22'))
    bar('mp',('#5c7c9c','#94b0c8','#44627e','#365068','#2a3e54','#1e2c40'))
    bar('xp',('#c0a058','#e0cc98','#a4823c','#8a6a2c','#6e5220','#523c16'))
    # tiny HUD glyphs (9x9)
    def sic(nm,rows,pal):
        c=C(9,9)
        for y,row in enumerate(rows):
            for x,ch in enumerate(row):
                if ch!='.': c.set(x,y,P(pal[ch]))
        c.save(out('ui/s_%s.png'%nm))
    sic('hp',[".aa...aa.","abbb.abca","abbbbbbca","abbbbbbca",".abbbbca.","..abbca..","...aba...","....a....","........."],{'a':'#2e0c12','b':'#b03a36','c':'#d88a78'})
    sic('st',["....aaa..","...abba..","..abba...",".abbbbaa.","..aabbba.","...abba..","..abba...","..aaa....","........."],{'a':'#1c2c16','b':'#8aa860'})
    sic('mp',["....a....","...aba...","..abcba..","..abbba..",".abbbbba.",".abcbbba.",".abbbbba.","..aaaaa..","........."],{'a':'#14202e','b':'#5a7c9c','c':'#a8c0d4'})
    # needs icons 12x12
    def nic(nm,fn):
        c=C(12,12);fn(c);c.outline();c.save(out('ui/ic_%s.png'%nm))
    nic('food',lambda c:(c.shaded_disc(6,6,5,R['thatch'],ry=4,lo=1)))
    nic('water',lambda c:(c.disc(6,7,3.5,R['water'][3]),c.line(6,1,6,5,R['water'][4]),c.set(5,6,R['water'][5])))
    def moon(c):
        c.disc(6,6,4,R['gold'][4]);c.disc(8,5,3.5,(0,0,0,0))
        for j in range(12):
            for i in range(12):
                if ((i-8)/3.5)**2+((j-5)/3.5)**2<1: c.clear_px(i,j)
    nic('sleep',moon)
    def coin(c): c.disc(6,6,4.5,R['gold'][3]);c.disc(6,6,3,R['gold'][4]);c.rect(5,4,2,4,R['gold'][2])
    nic('gold',coin)
    def wanted(c): c.disc(6,6,5,R['red'][3]);c.rect(5,2,2,5,R['white'][4]);c.rect(5,8,2,2,R['white'][4])
    nic('wanted',wanted)
    def fame(c):
        for i in range(5):
            t=i/5*6.28-1.57;c.line(6,6,6+math.cos(t)*5,6+math.sin(t)*5,R['gold'][4])
    nic('fame',fame)
    def eye(c): c.disc(6,6,5,R['white'][4],ry=3);c.disc(6,6,2,R['black'][1])
    nic('eye',eye)
    def heart(c): c.disc(4,5,2.4,R['pink'][4]);c.disc(8,5,2.4,R['pink'][4]);[c.hline(2+j,6+j,8-2*j,R['pink'][4]) for j in range(4)]
    nic('heart',heart)
    # title backdrop (v0.17): first light behind the walled city — indigo night still overhead, a rose and gold horizon,
    # sun rays fanning past the keep, ranges of hills fading into haze, the river catching the light, birds on the wing.
    W,H=480,270; t=C(W,H); rnd=random.Random(17)
    def lerp3(a,b,k): return (int(a[0]+(b[0]-a[0])*k),int(a[1]+(b[1]-a[1])*k),int(a[2]+(b[2]-a[2])*k),255)
    stops=[(0,(18,16,44)),(.30,(46,36,84)),(.52,(120,66,104)),(.68,(214,116,96)),(.80,(250,180,110)),(.90,(255,224,160)),(1,(255,236,190))]
    hz=178; sun=(318,hz-2)
    for y in range(H):
        k=min(1,y/hz)
        for a,b in zip(stops,stops[1:]):
            if a[0]<=k<=b[0]:
                col=lerp3(a[1],b[1],(k-a[0])/(b[0]-a[0]));break
        for x in range(W):
            # dithered banding keeps the sky pixel-art, a warm bloom gathers round the sun
            d=math.hypot(x-sun[0],(y-sun[1])*1.25)
            g=max(0,1-d/190)**2
            c2=lerp3(col,(255,226,150,255),min(.85,g*.9))
            if (x+y)%2==0 and int(k*40)%2==0: c2=lerp3(c2,(0,0,0,255),.035)
            t.set(x,y,c2)
    for _ in range(70):   # last stars high up
        x=rnd.randint(0,W-1);y=rnd.randint(0,70)
        t.set(x,y,lerp3(t.get(x,y),(255,250,230,255),rnd.choice((.35,.6,.9))*(1-y/80)))
    # rays
    for k in range(13):
        a=-3.0+k*.24; w=rnd.choice((.02,.035,.05))
        for r in range(20,330):
            for dw in (-w,0,w):
                x=int(sun[0]+math.cos(a+dw)*r); y=int(sun[1]+math.sin(a+dw)*r*.8)
                if 0<=x<W and 0<=y<hz+4: t.set(x,y,lerp3(t.get(x,y),(255,232,170,255),.10*(1-r/330)))
    t.disc(sun[0],sun[1],15,(255,244,206,255)); t.disc(sun[0],sun[1],11,(255,252,232,255))
    # thin clouds lit from below
    nb=Noise(5,64)
    for y in range(30,150):
        for x in range(W):
            v=nb.fbm(x*.011,y*.06,3)
            if v>.6:
                lit=max(0,(y-60)/90)
                t.set(x,y,lerp3(t.get(x,y),lerp3((70,50,96,255),(255,170,120,255),lit),min(.75,(v-.6)*5)))
    def ridge(base,amp,col,seed,fr=0.02,haze=0.0):
        nn=Noise(seed,64)
        for x in range(W):
            h=int(base-nn.fbm(x*fr,1.3,3)*amp)
            for y in range(h,H):
                c0=lerp3(col+(255,),(255,190,140,255),haze*max(0,1-(y-h)/26))
                t.set(x,y,c0)
            t.set(x,h,lerp3(col+(255,),(255,214,150,255),.5 if abs(x-sun[0])<170 else .15))   # rim light on the crest
    ridge(182,34,(150,96,120),21,.012,.5)
    ridge(196,30,(104,70,104),22,.018,.35)
    # the river: a ribbon of light between the far hills and the city's rise
    for x in range(W):
        yy=int(206+math.sin(x*.021)*5+math.sin(x*.007+1)*6)
        for j in range(4): t.set(x,yy+j,lerp3((255,214,150,255),(140,110,150,255),j/4+ (0.25 if (x+j)%5==0 else 0)))
    ridge(214,26,(62,44,78),23,.022,.2)
    # the city on its hill: keep, towers, wall, roofs, a few lit windows
    cc=(34,26,50,255); lit=(255,206,120,255)
    hill=Noise(31,64)
    def ground(x): return int(226-hill.fbm(x*.013,2.1,3)*30-max(0,60-abs(x-150))*.35)
    for x in range(W): t.rect(x,ground(x),1,H-ground(x),cc)
    def tower(x,w,h,cren=True):
        gy=ground(x+w//2); t.rect(x,gy-h,w,h+6,cc)
        if cren:
            for i in range(x,x+w,4): t.rect(i,gy-h-3,2,3,cc)
        t.vline(x+w-1,gy-h,h,lerp3(cc,(255,200,140,255),.35))            # dawn catches the east faces
        for _ in range(max(1,w//7)):
            wx=x+rnd.randint(2,w-3); wy=gy-h+rnd.randint(5,max(6,h-8)); t.rect(wx,wy,1,2,lit)
    tower(118,34,74); tower(88,16,44); tower(160,14,52); tower(60,12,30); tower(186,12,34)
    for x in range(40,230,2): t.rect(x,ground(x)-9-(2 if (x//2)%2 else 0),2,10,cc)
    for (rx,rw,rh) in ((70,18,14),(100,16,18),(150,12,12),(200,16,12)):
        gy=ground(rx+rw//2)
        for j in range(rh):
            half=int((j+1)/rh*rw/2); t.hline(rx+rw//2-half,gy-20-rh+j,half*2,cc)
    t.line(135,ground(135)-74,135,ground(135)-92,cc); t.rect(136,ground(135)-92,10,6,(170,60,60,255))
    # foreground: dark pines and a road winding down
    fg=(20,15,32,255)
    def pine(x,base,h):
        t.vline(x,base-h,h,fg)
        for j in range(h-3):
            w=max(1,int(j/(h-3)*h*.36)); t.hline(x-w,base-h+2+j,w*2+1,fg) if j%3!=2 else None
    nfg=Noise(41,64)
    for x in range(W):
        h=int(252-nfg.fbm(x*.02,3.3,3)*22)
        t.rect(x,h,1,H-h,fg)
    for x in range(4,W,rnd.randint(9,13)):
        if 250<x<400: continue
        pine(x+rnd.randint(-3,3),int(252-nfg.fbm(x*.02,3.3,3)*22)+3,rnd.randint(18,40))
    # birds
    for (bx,by) in ((250,96),(262,90),(276,99),(380,70),(392,76),(214,120)):
        t.line(bx-3,by-1,bx,by+1,(40,28,56,255)); t.line(bx,by+1,bx+3,by-1,(40,28,56,255))
    # valley mist glowing gold
    nm=Noise(51,64)
    for y in range(200,250):
        for x in range(W):
            v=nm.fbm(x*.02,y*.09,3)
            if v>.55: t.set(x,y,lerp3(t.get(x,y),(255,206,150,255),min(.4,(v-.55)*1.6)*(1-abs(y-224)/30)))
    # v0.20 dark-fantasy grade: the dawn is drained to an ashen dusk; only the embers on the horizon keep their red
    for y in range(H):
        for x in range(W):
            p=t.get(x,y); l=p[0]*.3+p[1]*.59+p[2]*.11
            warm=max(0.0,min(1.0,(p[0]-max(p[1],p[2]))/70.0))*(1.0 if y>120 else .4)
            k=.80-.5*warm
            r=p[0]+(l-p[0])*k; g=p[1]+(l-p[1])*k; b=p[2]+(l-p[2])*k
            r,g,b=r*.60+warm*26,g*.58,b*.66+4
            d=math.hypot((x-W/2)/(W/2),(y-H/2)/(H/2)); v=max(0.0,d-.55)*.75
            t.set(x,y,(max(0,min(255,int(r*(1-v)))),max(0,min(255,int(g*(1-v)))),max(0,min(255,int(b*(1-v)))),255))
    t.save(out('ui/title_bg.png'))

def fx():
    # slash arcs: 5 frames, 48x48, facing +x
    S=C(48*5,48)
    for k in range(5):
        c=C(48,48);a0=-70+k*28;
        for a in range(-80,81,2):
            if abs(a-a0)>42: continue
            t=math.radians(a)
            for rr in range(13,22):
                x=20+math.cos(t)*rr;y=24+math.sin(t)*rr
                w=1-abs(a-a0)/42
                col=R['white'][4] if rr>18 and w>.4 else (R['white'][3] if w>.3 else R['frost'][3])
                if rr<15 and w<.6: continue
                c.set(x,y,(col[0],col[1],col[2],int(120+135*w)))
        S.blit(c,k*48,0)
    S.save(out('fx/slash.png'))
    # blood splatter decals: 4 variants 20x12, dark and semi-opaque so they sit in the dirt
    S=C(20*4,12);rr=random.Random(77)
    for k in range(4):
        c=C(20,12)
        for i in range(5+k):
            bx=rr.uniform(5,15);by=rr.uniform(4,8);rad=rr.uniform(1.2,3.4-k*.3)
            for j in range(12):
                for x in range(20):
                    if ((x-bx)/rad)**2+((j-by)/(rad*.6))**2<=1:
                        q=R['blood'][1 if (x+j)%3 else 2]; c.set(x,j,(q[0],q[1],q[2],200))
        for i in range(6):
            c.set(rr.randint(0,19),rr.randint(1,10),(R['blood'][2][0],R['blood'][2][1],R['blood'][2][2],180))
        S.blit(c,k*20,0)
    S.save(out('fx/blood.png'))
    # bolts: 16x16 x4 per element; hits 24x24 x5
    for nm in('magic','fire','frost','wind'):
        S=C(16*4,16);rm=R[nm]
        for k in range(4):
            c=C(16,16);c.disc(9,8,4,(rm[1][0],rm[1][1],rm[1][2],130));c.disc(9,8,3,rm[2]);c.disc(10,8,1.5,rm[4])
            for i in range(3): c.set(5-i*1-k%2,8+((k+i)%3-1),rm[3])
            S.blit(c,k*16,0)
        S.save(out('fx/bolt_%s.png'%nm))
        S=C(32*5,32)
        for k in range(5):
            c=C(32,32);rd=3+k*3
            for a in range(0,360,12):
                t=math.radians(a+k*7);rr=rd+(a%36==0)*2
                c.set(16+math.cos(t)*rr,16+math.sin(t)*rr,rm[max(1,4-k)])
            if k<3: c.disc(16,16,6-k*2,rm[4-k])
            S.blit(c,k*32,0)
        S.save(out('fx/burst_%s.png'%nm))
    # ward ring
    c=C(32,32)
    for a in range(0,360,8):
        t=math.radians(a);c.set(16+math.cos(t)*13,16+math.sin(t)*13,R['frost'][3]);c.set(16+math.cos(t)*11,16+math.sin(t)*11,(120,200,240,120))
    c.save(out('fx/ward.png'))
    # shadow blob, light cone, particles
    c=C(16,6);c.disc(8,3,7.5,(20,14,40,110),ry=2.5);c.save(out('fx/shadow.png'))
    c=C(32,10);c.disc(16,5,15,(20,14,40,110),ry=4.5);c.save(out('fx/shadow_big.png'))
    # radial light
    L=C(128,128)
    for y in range(128):
        for x in range(128):
            d=((x-63.5)**2+(y-63.5)**2)**.5/64
            if d<1:
                a=int(255*(1-d)**1.6)
                L.p[y*128+x]=(255,255,255,a)
    L.save(out('fx/light.png'))
    c=C(3,3);c.set(1,0,R['white'][4]);c.rect(0,1,3,1,R['white'][4]);c.set(1,2,R['white'][4]);c.save(out('fx/spark.png'))
    c=C(2,2);c.rect(0,0,2,2,R['white'][4]);c.save(out('fx/px.png'))
    c=C(1,6);c.rect(0,0,1,6,(170,200,240,170));c.save(out('fx/rain.png'))
    c=C(4,3);c.set(1,0,R['leaf_c'][3]);c.hline(0,1,3,R['leaf_c'][3]);c.set(2,2,R['leaf_c'][2]);c.save(out('fx/leaf.png'))
    # weapon sprite overlays
    for nm,rm,hilt,l in(('sword_rust','orange','wood',14),('sword_iron','iron','gold',15),('sword_steel','white','gold',17),('dagger','iron','wood',9)):
        c=C(24,8)
        c.rect(2,3,4,2,R['wood'][2]);c.rect(6,1,2,6,R[hilt][3]);c.rect(8,3,l,1,R[rm][4]);c.rect(8,4,l,1,R[rm][2]);c.set(8+l,3,R[rm][3]);c.outline();c.save(out('fx/w_%s.png'%nm))
    c=C(24,12);c.rect(1,5,18,2,R['wood'][2]);c.disc(18,5,4,R['iron'][3],ry=5);c.vline(21,1,9,R['iron'][4]);c.outline();c.save(out('fx/w_axe.png'))
    c=C(26,8);c.rect(1,3,20,2,R['wood'][3]);c.disc(22,4,3,R['magic'][3]);c.set(22,3,R['magic'][4]);c.outline();c.save(out('fx/w_staff_oak.png'));c.save(out('fx/w_staff_rune.png'))
    c=C(8,10);c.rect(0,0,8,8,R['gold'][3]);[c.set(i,8,R['gold'][3]) for i in(3,4)];c.outline();
    # interact prompt arrow, exclamation, tracks
    c=C(7,5);[c.hline(j,j,7-2*j,R['gold'][4]) for j in range(3)];c.save(out('fx/arrow.png'))

def main():
    for f in (buildable_house,trees,props,ui,fx):
        f()
    import gen_buildings
    gen_buildings.all_buildings(META)   # v2 two-storey buildings
    import gen_expansion
    gen_expansion.META = META
    gen_expansion.buildings(); gen_expansion.mage_school_big(); gen_expansion.props()
    import gen_vespera
    import gen_continent
    gen_continent.build()                   # the continent sheet for the world map
    gen_vespera.build(META)
    import gen_aurelia
    gen_aurelia.build(META)
    import gen_sylvaren
    gen_sylvaren.build(META)                # Sylvaren's silver giants, moss roofs, moonwell shrine
    import gen_aurelium
    gen_aurelium.build(META)                # the capital: colosseum, forum, baths, insulae; the stable; horses
    icons()                                 # last: furniture icons are shrunk from the props drawn above
    import gen_items; gen_items.bag_ui()       # the satchel window's leather, pockets and seals
    gen_items.life_art()                    # dig cracks, town animals, hearts
    json.dump(META,open(out('world_meta.json'),'w'),indent=0)
if __name__=='__main__': main()
