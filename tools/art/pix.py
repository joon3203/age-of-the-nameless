"""Minimal pure-python pixel canvas + PNG writer. No third-party deps so art can be rebuilt anywhere."""
import zlib, struct, math, random, os

def hexc(h):
    h = h.lstrip('#')
    return (int(h[0:2],16), int(h[2:4],16), int(h[4:6],16), 255)

def ramp(*cs): return [hexc(c) for c in cs]

OUT = hexc('#1a1420')
R = {
 'grass': ramp('#1f3d2e','#2c5a36','#3f7a3e','#5f9a47','#8bb85a','#b5d06c'),
 'floor': ramp('#16282a','#1e3a34','#29503c','#366646','#4c7c4c'),
 'dirt':  ramp('#3f2c28','#5f4232','#83603f','#a5824f','#c7a96e','#e0cc92'),
 'cobble':ramp('#3b3640','#57505a','#776d70','#998c84','#baad98','#d9cfb4'),
 'stone': ramp('#2a2a38','#44445a','#646578','#8a8b98','#b2b2b8','#d8d6d2'),
 'wood':  ramp('#2a1a1e','#452a26','#684030','#8e5f3c','#b58650','#d6ad72'),
 'dwood': ramp('#191318','#2b1e20','#3f2a28','#573a30','#74503c'),
 'red':   ramp('#351826','#5a2430','#873638','#b3534a','#d97d60','#efae86'),
 'blue':  ramp('#1a2240','#2a3760','#3c5586','#5a7ca8','#88a9c6','#bcd4dc'),
 'teal':  ramp('#12303a','#1b4a4e','#2a6c66','#469484','#74bb9e'),
 'purple':ramp('#231838','#3a2658','#583a80','#7f58a6','#ab86c6','#d6bce0'),
 'green': ramp('#1a3026','#2a4c32','#3f6e3e','#619450','#8fb86a'),
 'thatch':ramp('#4e3a24','#71552e','#98773c','#bf9e50','#ddc374','#f0e09a'),
 'plaster':ramp('#7c6858','#a68e74','#cdb898','#e8d8b8','#f6ecd4'),
 'water': ramp('#122648','#1b4068','#28648a','#3f8ea6','#6cbdbc','#b4e4d4'),
 'gold':  ramp('#4a3016','#7a5420','#b0822c','#e0b444','#f8e080'),
 'iron':  ramp('#22222e','#3c3e4c','#5e6270','#8a8f9a','#c0c4c8'),
 'gray':  ramp('#26242c','#403e48','#62606a','#8c8a90','#b8b6b8','#e0dcd8'),
 'black': ramp('#141218','#221e28','#34303a','#4a4650','#66626a'),
 'white': ramp('#7a7482','#a4a0a8','#cac6c6','#e8e4dc','#faf6ea'),
 'brown': ramp('#2e1e1c','#4c3026','#6e4a34','#94683f','#b88c58'),
 'orange':ramp('#4a1e1c','#7c3420','#b45c28','#e08c38','#f8bc60'),
 'pink':  ramp('#4a2038','#783450','#a8566a','#d48488','#f0b8a8'),
 'leaf_a':ramp('#17302c','#1f4a34','#2f6a3a','#4c8c42','#78ae50','#a8cc66'),
 'leaf_b':ramp('#162a30','#1c403e','#26584a','#387456','#569468'),
 'leaf_c':ramp('#3a2a20','#6a4426','#a4682a','#d49a3a','#f0c864'),
 'leaf_d':ramp('#10181e','#18262c','#223836','#304a40','#44604c'),
 'skin1': ramp('#5a2e2e','#9a5a48','#d09070','#f0c09a','#fadcc0'),
 'skin2': ramp('#3e2228','#6e3e34','#9e6848','#c8925e','#e4b880'),
 'skin3': ramp('#4e3a48','#8a6a70','#c4a29a','#e8d0b8','#f8ecd8'),
 'magic': ramp('#2c1a5c','#5038b0','#7c64e8','#a8a0ff','#dcdcff'),
 'fire':  ramp('#5a1414','#b83218','#f07020','#ffb838','#fff0a0'),
 'silver':ramp('#3a3a4c','#64667a','#9496a6','#c4c6cc','#eceef0'),
 'frost': ramp('#1c3a70','#3074b8','#58b0e0','#a0e0f0','#f0ffff'),
 'wind':  ramp('#2a5a4a','#4c9c78','#84d0a0','#c0f0c8','#f4fff0'),
 'blood': ramp('#2a0c14','#5a1420','#8e2028','#c03a30'),
 'slime': ramp('#143a30','#1f6a4c','#38a066','#70d088','#c0f4b0'),
 'wolf':  ramp('#1c1a24','#34323e','#55535e','#7e7c82','#aaa8a8','#d4d0ca'),
 'mut':   ramp('#200c30','#44185a','#7c2a7c','#c04a8c','#f088a0','#ffd0c0'),
 'boar':  ramp('#241612','#42281c','#664028','#8c5c38','#b08050'),
 'gob':   ramp('#1c2a18','#30482a','#4e6c36','#769448','#a4b860'),
}

import colorsys
def _mute(rmp, sat=.7, val=.88, hue_shift=0.0):
    """Dark-fantasy grade baked into the palette: less saturation, a little darker."""
    out = []
    for (r, g, b, a) in rmp:
        h, l, s_ = colorsys.rgb_to_hls(r / 255, g / 255, b / 255)
        r2, g2, b2 = colorsys.hls_to_rgb((h + hue_shift) % 1.0, l * val, s_ * sat)
        out.append((int(r2 * 255), int(g2 * 255), int(b2 * 255), a))
    return out
# v0.17 "painted light": the palette keeps its earthy medieval range but is no longer drained — colour lives in the
# art, and the mood (dusk, night, storm) is painted over it by the screen grade instead of being baked in as grey.
for _k, _sv in {'grass': (.86, .98, .015), 'floor': (.8, .96, 0), 'leaf_a': (.88, .98, .01), 'leaf_b': (.85, .96, 0), 'green': (.85, .98, 0),
                'teal': (.8, .95, 0), 'red': (.88, .96, 0), 'blue': (.82, .96, 0), 'plaster': (.8, .99, 0), 'thatch': (.88, .98, 0),
                'cobble': (.75, 1.0, 0), 'dirt': (.88, .97, 0), 'stone': (.8, 1.0, 0), 'water': (.92, .98, 0), 'wood': (.9, .97, 0),
                'orange': (.9, .97, 0), 'pink': (.85, .97, 0), 'purple': (.88, .97, 0), 'gold': (.95, 1.0, 0)}.items():
    R[_k] = _mute(R[_k], *_sv)

class C:
    def __init__(s, w, h):
        s.w, s.h = w, h
        s.p = [None]*(w*h)
    def get(s,x,y):
        if 0<=x<s.w and 0<=y<s.h: return s.p[y*s.w+x]
        return None
    def set(s,x,y,c):
        if c is None: return
        x=int(x);y=int(y)
        if 0<=x<s.w and 0<=y<s.h:
            if len(c)==4 and c[3]<255:
                b=s.p[y*s.w+x]
                if b is None: s.p[y*s.w+x]=c
                else:
                    a=c[3]/255
                    s.p[y*s.w+x]=(int(b[0]+(c[0]-b[0])*a),int(b[1]+(c[1]-b[1])*a),int(b[2]+(c[2]-b[2])*a),max(b[3],c[3]))
            else: s.p[y*s.w+x]=c
    def rect(s,x,y,w,h,c):
        for j in range(int(y),int(y+h)):
            for i in range(int(x),int(x+w)): s.set(i,j,c)
    def hline(s,x,y,w,c): s.rect(x,y,w,1,c)
    def vline(s,x,y,h,c): s.rect(x,y,1,h,c)
    def clear_px(s,x,y):
        if 0<=x<s.w and 0<=y<s.h: s.p[int(y)*s.w+int(x)]=None
    def line(s,x0,y0,x1,y1,c):
        x0,y0,x1,y1=int(x0),int(y0),int(x1),int(y1)
        dx=abs(x1-x0);dy=-abs(y1-y0);sx=1 if x0<x1 else -1;sy=1 if y0<y1 else -1;e=dx+dy
        while True:
            s.set(x0,y0,c)
            if x0==x1 and y0==y1: break
            e2=2*e
            if e2>=dy: e+=dy;x0+=sx
            if e2<=dx: e+=dx;y0+=sy
    def disc(s,cx,cy,r,c,ry=None):
        ry=ry or r
        for j in range(int(cy-ry-1),int(cy+ry+2)):
            for i in range(int(cx-r-1),int(cx+r+2)):
                if ((i-cx)/max(r,.01))**2+((j-cy)/max(ry,.01))**2<=1: s.set(i,j,c)
    def shaded_disc(s,cx,cy,r,rmp,ry=None,lo=0,hi=None,dither=True,lx=-.55,ly=-.65):
        """Sphere-lit disc quantised to a ramp, with light dithering between bands."""
        ry=ry or r; hi=len(rmp)-1 if hi is None else hi
        for j in range(int(cy-ry-1),int(cy+ry+2)):
            for i in range(int(cx-r-1),int(cx+r+2)):
                u=(i-cx)/max(r,.01);v=(j-cy)/max(ry,.01)
                d=u*u+v*v
                if d>1: continue
                t=(u*lx+v*ly+ (1-d)*.5)*.75+.3
                t=max(0,min(.999,t))
                f=t*(hi-lo+1)
                k=int(f)
                if dither and f-k>.72 and (i+j)%2==0: k+=1
                s.set(i,j,rmp[min(hi,lo+k)])
    def blit(s,o,x,y,flip=False):
        for j in range(o.h):
            for i in range(o.w):
                c=o.p[j*o.w+(o.w-1-i if flip else i)]
                if c: s.set(x+i,y+j,c)
    def outline(s,c=OUT,diag=False):
        new=list(s.p)
        ns=[(1,0),(-1,0),(0,1),(0,-1)]+([(1,1),(-1,-1),(1,-1),(-1,1)] if diag else [])
        for y in range(s.h):
            for x in range(s.w):
                if s.p[y*s.w+x] is None:
                    for dx,dy in ns:
                        q=s.get(x+dx,y+dy)
                        if q is not None and q[3]>200:
                            new[y*s.w+x]=c;break
        s.p=new
    def tint_shadow(s,x,y,w,h,alpha=70,col=(20,14,40)):
        s.rect(x,y,w,h,(col[0],col[1],col[2],alpha))
    def save(s,path):
        os.makedirs(os.path.dirname(path),exist_ok=True)
        raw=bytearray()
        for y in range(s.h):
            raw.append(0)
            for x in range(s.w):
                c=s.p[y*s.w+x]
                raw.extend(c if c else (0,0,0,0))
        def chunk(t,d):
            return struct.pack('>I',len(d))+t+d+struct.pack('>I',zlib.crc32(t+d)&0xffffffff)
        with open(path,'wb') as f:
            f.write(b'\x89PNG\r\n\x1a\n'+chunk(b'IHDR',struct.pack('>IIBBBBB',s.w,s.h,8,6,0,0,0))+chunk(b'IDAT',zlib.compress(bytes(raw),9))+chunk(b'IEND',b''))

class Noise:
    """Periodic value noise (period p). Periodic so tiles stay seamless."""
    def __init__(s,seed=1,p=16):
        r=random.Random(seed); s.p=p
        s.g=[[r.random() for _ in range(p)] for _ in range(p)]
    def at(s,x,y):
        p=s.p; xi=int(math.floor(x));yi=int(math.floor(y));fx=x-xi;fy=y-yi
        fx=fx*fx*(3-2*fx);fy=fy*fy*(3-2*fy)
        g=s.g
        a=g[yi%p][xi%p];b=g[yi%p][(xi+1)%p];c=g[(yi+1)%p][xi%p];d=g[(yi+1)%p][(xi+1)%p]
        return a+(b-a)*fx+(c-a)*fy+(a-b-c+d)*fx*fy
    def fbm(s,x,y,o=3):
        t=0;a=.5;f=1
        for _ in range(o):
            t+=a*s.at(x*f,y*f);a*=.5;f*=2
        return t/ (1-.5**o)

def darken(c,k=.75): return (int(c[0]*k),int(c[1]*k),int(c[2]*k),c[3])
ASSET=os.path.join(os.path.dirname(__file__),'..','..','assets','gen')
def out(name): return os.path.normpath(os.path.join(ASSET,name))
