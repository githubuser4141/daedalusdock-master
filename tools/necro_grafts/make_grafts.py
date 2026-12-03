"""Builds mojave/icons/wip/terrain_hivemind/necro_grafts.dmi.

Usage: python make_grafts.py <DS13-2.0 deadspace/icons/necromorphs dir> <repo mojave/icons/mob dir> <output .dmi>
Parts come from DS13-2.0 (CC BY-SA 3.0, see DS13_ATTRIBUTION.md); bodies are this repo's mob sprites.
States "<body>-<n>" draw over the host and "<body>-<n>_back" behind it; 64x64 with the 32x32 mob at (16,16), dirs S,N,E,W.
"""
# States: "<body>-<n>" (drawn over the body) and "<body>-<n>_back" (drawn behind it); 64x64, mob at (16,16), dirs S,N,E,W.
import sys, random
from PIL import Image, PngImagePlugin, ImageOps
import sys
from PIL import Image, ImageDraw
def load(p):
    im=Image.open(p); d=im.info['Description']; w=h=32; st=[]
    for l in d.splitlines():
        l=l.strip(); k,_,v=l.partition('='); k=k.strip(); v=v.strip()
        if k=='width': w=int(v)
        elif k=='height': h=int(v)
        elif k=='state': st.append([v.strip('"'),1,1])
        elif k=='dirs': st[-1][1]=int(v)
        elif k=='frames': st[-1][2]=int(v)
    im=im.convert('RGBA'); cols=im.width//w; idx=0; out={}
    for n,dr,fr in st:
        out.setdefault(n,(idx,dr,fr)); idx+=dr*fr
    def get(n,d=0):
        i,dr,fr=out[n]; i+=min(d,dr-1); return im.crop(((i%cols)*w,(i//cols)*h,(i%cols)*w+w,(i//cols)*h+h))
    return get,out,(w,h)
N, MOB, OUT = sys.argv[1], sys.argv[2], sys.argv[3]
human=load(MOB+'/humanoid.dmi')[0]; animals,ainfo,_=load(MOB+'/ms13animals.dmi')
slasher=load(N+'/slasher/fleshy.dmi')[0]; exploder=load(N+'/exploder/exploder.dmi')[0]
malo=load(N+'/lurker/lurker_malo.dmi')[0]; lurker=load(N+'/lurker/lurker.dmi')[0]
brute=load(N+'/brute.dmi')[0]; divider=load(N+'/divider.dmi')[0]
leaper=load(N+'/leaper.dmi')[0]; hopper=load(N+'/leaper_hopper.dmi')[0]; carrion=load(N+'/slasher/carrion.dmi')[0]
S_,N_,E_,W_=0,1,2,3
def crop(img): return img.crop(img.getbbox())
def scale(img,k): return img.resize((max(1,round(img.width*k)),max(1,round(img.height*k))),Image.NEAREST)
def mirror(img): return ImageOps.mirror(img)

class Body:
    def __init__(s,img): s.img=img; s.a=img.getchannel('A'); s.bb=img.getbbox()
    w=property(lambda s:s.bb[2]-s.bb[0]); h=property(lambda s:s.bb[3]-s.bb[1])
    def top(s,x):  # first opaque row in column x (nearest filled column)
        for dx in range(0,8):
            for xx in (x-dx,x+dx):
                if 0<=xx<32:
                    for y in range(32):
                        if s.a.getpixel((xx,y)): return y
        return s.bb[1]
    def mid(s,x):  # middle of the body's column at x
        top=s.top(x); ys=[y for y in range(32) if 0<=x<32 and s.a.getpixel((x,y))]
        return (top+max(ys))//2 if ys else top+s.h//3
    def along(s,d,f):  # f=0 rear, 1 front (side views); left->right otherwise
        return round(s.bb[2]-1-f*(s.w-1)) if d==W_ else round(s.bb[0]+f*(s.w-1))
    def k(s): return max(0.5,min(1.0,max(s.w,s.h)/30))

# parts: return (image, (anchor_x, anchor_y)) for direction d
def tentacles(d,k):
    t=scale(crop(malo('tentacles',d)),k); return t,(t.width//2,t.height-1)
def spike(d,k):
    t=scale(crop(lurker('spine',0)),k*0.55)  # tip up-left, root bottom-right
    if d==W_: t=mirror(t); return t,(0,t.height-1)
    if d in (S_,N_): t=crop(t.rotate(-45,expand=True,resample=Image.NEAREST)); return t,(t.width//2,t.height-1)
    return t,(t.width-1,t.height-1)
def pustule(d,k,v=0):
    t=scale(crop(exploder('exploder_l_arm',[2,0,3,1][v%4])),k*0.38); return t,(t.width//2,t.height//2)
def edge(img,right):  # topmost opaque pixel of the left/right-most column: where a limb joins
    a=img.getchannel('A'); xs=[x for x in range(img.width) if any(a.getpixel((x,y)) for y in range(img.height))]
    x=max(xs) if right else min(xs); return x,min(y for y in range(img.height) if a.getpixel((x,y)))
def blade(d,k,side=0):  # side 0 = screen-left shoulder in S/N views
    if d in (E_,W_):
        t=scale(crop(slasher('slasher_r_arm',E_)),k*0.75); t=mirror(t) if d==W_ else t
        return t,edge(t,d==W_)
    t=scale(crop(slasher('slasher_r_arm' if side==0 else 'slasher_l_arm',S_)),k*0.75)
    return t,edge(t,side==0)
def bone_crest(d,k):  # the brute's back spikes, bone pixels only; points up and back from its lower front corner
    src=brute('brute_chest',E_); bb=src.getbbox(); src=src.crop((bb[0],bb[1],bb[0]+20,bb[1]+26))
    px=src.load()
    for y in range(src.height):
        for x in range(src.width):
            r,g,b_,a=px[x,y]
            if a and not (min(r,g,b_)>120 and max(r,g,b_)-min(r,g,b_)<70): px[x,y]=(0,0,0,0)
    t=scale(crop(src),k*0.85)
    if d==W_: t=mirror(t); return t,lowest(t,False)
    return t,lowest(t,True)
def div_limb(d,k,part='divider_l_arm'):
    t=scale(crop(divider(part,E_)),k*0.7)
    return side_limb(t,W_ if d==W_ else E_,True)

def lowest(img,rightmost=True):  # attachment end of a limb that grows upward
    a=img.getchannel('A'); y=max(yy for yy in range(img.height) for xx in range(img.width) if a.getpixel((xx,yy)))
    xs=[xx for xx in range(img.width) if a.getpixel((xx,y))]; return (max(xs) if rightmost else min(xs)),y
def side_limb(img,d,rightmost):  # E-facing art; mirrored for W, root kept at its attached end
    if d==W_: img=mirror(img); rightmost=not rightmost
    return img,lowest(img,rightmost)
def tail(d,k):
    return side_limb(scale(crop(leaper('leaper_r_leg',E_)),k*0.55),W_ if d==W_ else E_,True)
def hook(d,k,flip=False):
    img=scale(crop(hopper('hopper_r_arm',E_)),k*0.8)
    return side_limb(mirror(img) if flip else img,W_ if d==W_ else E_,flip)
def eye(k):
    t=scale(crop(carrion('head',S_)),max(0.5,k*0.6)); return t,(t.width//2,t.height//2)
def maw(d,k):
    t=scale(crop(carrion('torso',S_ if d in (S_,N_) else E_)),k*0.42); return t,(t.width//2,t.height//2)
def tendril(d,k):
    return side_limb(scale(crop(carrion('r_arm',E_)),k*0.6),W_ if d==W_ else E_,False)

def flank(d,b,f,part,fr=0.4):
    if d==E_: x=b.along(d,fr); put(f,part,x,b.mid(x))
    elif d==S_: put(f,part,b.bb[0]+1,b.bb[1]+b.h*3//5)
    elif d==N_: put(f,part,b.bb[2]-2,b.bb[1]+b.h*3//5)
def mouth(d,b):  # front of the head in side views
    x=b.along(d,0.9); return x,b.mid(x)

def put(canvas,part,x,y):
    img,(ax,ay)=part; canvas.alpha_composite(img,(16+x-ax,16+y-ay))

def build(body_get, recipe):
    front=[];back=[]
    for d in range(4):
        b=Body(body_get(d)); f=Image.new('RGBA',(64,64)); bk=Image.new('RGBA',(64,64)); recipe(d,b,b.k(),f,bk); front.append(f); back.append(bk)
    return front,back

def sideways(d): return d in (E_,W_)
# --- recipes: (d, body, scale, front layer, back layer)
def r_tentacle_pustule(d,b,k,f,bk):
    if sideways(d):
        x=b.along(d,0.42); put(bk,tentacles(d,k),x,b.top(x)+2)
    else:
        cx=(b.bb[0]+b.bb[2])//2; put(bk if d==S_ else f,tentacles(d,k),cx,b.bb[1]+b.h*2//5)
    flank(d,b,f,pustule(d,k,1))
def r_spines_blades(d,b,k,f,bk):
    if sideways(d):
        for i,fr in enumerate((0.25,0.42,0.58)):
            x=b.along(d,fr); put(bk,spike(d,k*(0.8+0.15*i)),x,b.top(x)+1)
        x=b.along(d,0.82); put(f,blade(d,k),x,b.top(x)+2)
    else:
        for fr in (0.3,0.5,0.7):
            x=round(b.bb[0]+fr*(b.w-1)); put(bk if d==S_ else f,spike(d,k),x,b.bb[1]+b.h*2//5)
        y=b.bb[1]+b.h*2//5
        put(f if d==S_ else bk,blade(d,k,0),b.bb[0]+b.w//6,y); put(f if d==S_ else bk,blade(d,k,1),b.bb[2]-b.w//6,y)
def r_pustule_cluster(d,b,k,f,bk):
    pts=(0.3,0.55,0.75) if sideways(d) else (0.25,0.5,0.75)
    for i,fr in enumerate(pts):
        x=b.along(d,fr) if sideways(d) else round(b.bb[0]+fr*(b.w-1))
        put(f,pustule(d,k*(1.1 if i==1 else 0.8),i),x,b.top(x)+2)
    if sideways(d):
        x=b.along(d,0.15); put(bk,spike(d,k),x,b.top(x)+1)

def r_tail_maw(d,b,k,f,bk):
    if sideways(d):
        x=b.along(d,0.12); put(bk,tail(d,k),x,b.top(x)+2)
        put(f,eye(k),b.along(d,0.62),b.top(b.along(d,0.62))+2)
    else:
        cx=(b.bb[0]+b.bb[2])//2; put(bk if d==S_ else f,tail(E_,k),cx,b.bb[1]+b.h//2)
    flank(d,b,f,maw(E_,k*(1 if d==E_ else 0.6)),0.5)
def r_mouth_blade(d,b,k,f,bk):
    if sideways(d):
        x=b.along(d,0.12); put(bk,tail(d,k),x,b.top(x)+2)
        put(f,blade(d,k*0.8),*mouth(d,b))
    elif d==S_:
        put(f,blade(d,k*0.7,0),(b.bb[0]+b.bb[2])//2+2,b.bb[1]+b.h//3)
    else:
        put(f,tail(E_,k),(b.bb[0]+b.bb[2])//2,b.bb[1]+b.h//2)
def r_hooks_eyes(d,b,k,f,bk):
    if sideways(d):
        for i,fr in enumerate((0.35,0.6)):
            x=b.along(d,fr); put(bk,hook(d,k*(0.8+0.2*i)),x,b.top(x)+1)
        for fr in (0.25,0.75): x=b.along(d,fr); put(f,eye(k),x,b.top(x)+1)
    else:
        for i,fr in enumerate((0.3,0.7)):
            x=round(b.bb[0]+fr*(b.w-1)); put(bk if d==S_ else f,hook(E_,k,flip=i==0),x,b.bb[1]+b.h//3)
        put(f,eye(k),(b.bb[0]+b.bb[2])//2,b.bb[1]+b.h//2)

def r_bone_crest(d,b,k,f,bk):
    if sideways(d):
        for fr in (0.3,0.55):
            x=b.along(d,fr); put(bk,bone_crest(d,k),x,b.top(x)+2)
        put(f,blade(d,k*0.7),*mouth(d,b))
    else:
        cx=(b.bb[0]+b.bb[2])//2
        for dx in (-3,3): put(bk if d==S_ else f,bone_crest(E_ if dx>0 else W_,k),cx+dx,b.bb[1]+b.h*2//5)
def r_divider_legs(d,b,k,f,bk):
    if sideways(d):
        for fr,part in ((0.35,'divider_r_leg'),(0.6,'divider_l_arm')):
            x=b.along(d,fr); put(bk,div_limb(d,k,part),x,b.top(x)+2)
    else:
        cx=(b.bb[0]+b.bb[2])//2
        put(bk if d==S_ else f,div_limb(E_,k),cx+2,b.bb[1]+b.h*2//5); put(bk if d==S_ else f,div_limb(W_,k,'divider_r_leg'),cx-2,b.bb[1]+b.h*2//5)
    flank(d,b,f,eye(k))

# humans: chest-aligned slasher blades, plus outline-rooted recipes
def human_body(d):
    img=Image.new('RGBA',(32,32))
    for p in ['human_l_leg','human_r_leg','human_chest_m','human_l_arm','human_r_arm','human_head_m']: img.alpha_composite(human(p,d))
    return img
def r_human_blades(d,b,k,f,bk):
    cb=human('human_chest_m',d).getbbox(); sb=slasher('slasher_chest',d).getbbox()
    ox=(cb[0]+cb[2])//2-(sb[0]+sb[2])//2; oy=cb[1]-sb[1]
    for l in ('slasher_l_arm','slasher_r_arm'): (bk if d==N_ else f).alpha_composite(slasher(l,d),(16+ox,16+oy))
    put(f,pustule(d,0.8,2),(cb[0]+cb[2])//2+(2 if d!=W_ else -2),cb[1]+4)
def r_human_tentacles(d,b,k,f,bk):
    cb=human('human_chest_m',d).getbbox(); cx=(cb[0]+cb[2])//2
    put(f if d==N_ else bk,tentacles(d,0.8),cx+(-2 if d==E_ else 2 if d==W_ else 0),cb[1]+3)
    put(f,pustule(d,0.7,1),cb[0]+1 if d!=W_ else cb[2]-2,cb[1]+1)
def r_human_spines(d,b,k,f,bk):
    cb=human('human_chest_m',d).getbbox(); cx=(cb[0]+cb[2])//2
    if sideways(d):
        bx=cb[0]+1 if d==E_ else cb[2]-2
        for i in range(3): put(bk,spike(d,0.9),bx,cb[1]+2+i*3)
    else:
        for dx in (-3,0,3): put(f if d==N_ else bk,spike(d,0.85),cx+dx,cb[1]+3)
    for i,(dx,dy) in enumerate(((-2,6),(2,9))): put(f,pustule(d,0.65,i),cx+dx,cb[1]+dy)

def r_human_maw(d,b,k,f,bk):
    cb=human('human_chest_m',d).getbbox(); cx=(cb[0]+cb[2])//2
    if d!=N_: put(f,maw(d,0.85),cx,cb[1]+6)
    sx=cb[2]-1 if d in (S_,E_) else cb[0]
    put(f if d!=W_ else bk,tendril(E_ if d in (S_,E_) else W_,1.0),sx,cb[1]+2)
    put(f,eye(0.8),cb[0]+1 if d!=W_ else cb[2]-2,cb[1])
def r_human_tail(d,b,k,f,bk):
    cb=human('human_chest_m',d).getbbox(); cx=(cb[0]+cb[2])//2
    if sideways(d): put(bk,tail(d,1.0),cb[0]+1 if d==E_ else cb[2]-2,cb[3]-2)
    else: put(bk if d==S_ else f,tail(E_,1.0),cx,cb[3]-2)
    put(f,eye(0.7),cx+2,cb[1]+3)

def r_human_bones(d,b,k,f,bk):
    cb=human('human_chest_m',d).getbbox()
    if sideways(d):
        bx=cb[0]+1 if d==E_ else cb[2]-2
        put(bk,bone_crest(d,1.0),bx,cb[1]+3)
    else:
        for x,dd in ((cb[0]+1,W_),(cb[2]-2,E_)): put(f if d==N_ else bk,bone_crest(dd,0.9),x,cb[1]+2)
def r_human_divider(d,b,k,f,bk):
    cb=human('human_chest_m',d).getbbox(); cx=(cb[0]+cb[2])//2
    if sideways(d):
        bx=cb[0]+1 if d==E_ else cb[2]-2
        put(bk,div_limb(d,1.0),bx,cb[1]+2); put(bk,div_limb(d,0.9,'divider_r_leg'),bx,cb[1]+5)
    else:
        put(bk if d==S_ else f,div_limb(E_,1.0),cx+2,cb[1]+2); put(bk if d==S_ else f,div_limb(W_,1.0),cx-2,cb[1]+2)
    put(f,eye(0.7),cx-2,cb[1]+5)

states=[]
def add(name,body_get,recipe):
    fr,bk=build(body_get,recipe); states.append((name,fr)); states.append((name+'_back',bk))
for i,r in enumerate((r_human_blades,r_human_tentacles,r_human_spines,r_human_maw,r_human_tail,r_human_bones,r_human_divider),1): add(f'human-{i}',human_body,r)
quad={'wolf','mongrel','boar','radstag','brahmin','molerat','pigrat','gecko','icegecko','goldgecko','clucker'}
bugs={'radroach','glowroach','ant','mantis','honeybeast','barkscorpion','cavelurk','radlurk'}
for st,(i,dirs,fr) in ainfo.items():
    if dirs!=4 or fr!=1 or st.endswith('_dead'): continue
    get=lambda d,st=st: animals(st,d)
    if st in quad: recipes=(r_tentacle_pustule,r_spines_blades,r_tail_maw,r_mouth_blade,r_bone_crest,r_divider_legs)
    elif st in bugs: recipes=(r_pustule_cluster,r_tentacle_pustule,r_hooks_eyes,r_tail_maw,r_bone_crest)
    else: continue
    for n,r in enumerate(recipes,1): add(f'{st}-{n}',get,r)
cols=4; sheet=Image.new('RGBA',(64*cols,64*len(states)))
desc='# BEGIN DMI\nversion = 4.0\n\twidth = 64\n\theight = 64\n'
for r,(name,frames) in enumerate(states):
    desc+=f'state = "{name}"\n\tdirs = 4\n\tframes = 1\n'
    for d,f in enumerate(frames): sheet.alpha_composite(f,(d*64,r*64))
desc+='# END DMI\n'
info=PngImagePlugin.PngInfo(); info.add_text('Description',desc,zip=True); sheet.save(OUT,format='PNG',pnginfo=info)
print(len(states),'states')
