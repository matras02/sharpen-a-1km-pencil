"""Original models for Sharpen a 1 KM Pencil. Run only in a clean background Blender process.
One Blender unit = one Roblox stud. Build in local right-handed Y-up coordinates.
Export colours and evaluated triangles, keeping modifiers and components in the .blend.
"""
from pathlib import Path
from math import cos, sin, tau, pi, sqrt, radians
from mathutils import Vector as V, Matrix
import bpy, bmesh, sys

if not bpy.app.background:
    raise RuntimeError("Run as a background job with --factory-startup")
ROOT = Path(__file__).resolve().parent
bpy.ops.wm.read_factory_settings(use_empty=True)
S = bpy.context.scene
S.unit_settings.system = 'NONE'
bpy.context.preferences.filepaths.save_version = 0

# Varnish, leather, natural wood, canvas, metal, lacquer
ink=0x20324A
deep=0x142033
coat=0x2F5164
jade=0x158D81
mint=0x42C4A6
pine=0x196461
rust=0xBD482B
red=0xF35D3F
maple=0xBD602F
nut=0x8B3B23
grain=0xD97740
plum=0x64302B
brass=0xEEA839
light=0xFFDC82
bronze=0xA96425
steel=0x8FAFC0
nickel=0xD4E7EA
iron=0x50687F
linen=0xFFE6B7
tan=0xD69955
clay=0xAB6643
amber=0xFFC626
cream=0xFFF4D5
mats={}
models={}
def linear(x):
    v=x/255
    return v/12.92 if v<=.04045 else ((v+.055)/1.055)**2.4

def material(color):
    if color not in mats:
        typ='Enamel'
        rough,metal=.33,0
        if color in (brass,light,bronze,steel,nickel,iron):
            typ='Alloy'
            rough,metal=.33,.84
        if color in (nut,maple,grain,plum):
            typ='Cherrywood'
            rough=.39
        if color in (linen,tan,clay):
            typ='Canvas'
            rough=.74
        m=bpy.data.materials.new(f'{typ} / {color:06X}')
        if bpy.app.version<(5,0,0): m.use_nodes=True
        m.diffuse_color=tuple(linear(color>>i&255) for i in [16,8,0])+(1,)
        p=m.node_tree.nodes.get('Principled BSDF')
        p.inputs['Base Color'].default_value=m.diffuse_color
        p.inputs['Roughness'].default_value=rough
        p.inputs['Metallic'].default_value=metal
        m['rgb']=color
        mats[color]=m
    return mats[color]

def convert(p):
    x,y,z=p
    return V((x,-z,y))

def model(key):
    global parent,col
    col=bpy.data.collections.new(key)
    S.collection.children.link(col)
    parent=bpy.data.objects.new(key+' • origin',None)
    parent.empty_display_size=.1
    col.objects.link(parent)
    models[key]=parent

def geo(name,vs,fs,colors,bevel=0,steps=1):
    if type(colors)==int: colors=[colors]*len(fs)
    palette=list(dict.fromkeys(colors))
    me=bpy.data.meshes.new(name)
    center=sum(map(convert,vs),V())/len(vs)
    me.from_pydata([convert(v)-center for v in vs],[],fs)
    assert not me.validate(verbose=True),name
    for c in palette: me.materials.append(material(c))
    for f,c in zip(me.polygons,colors): f.material_index=palette.index(c)
    bm=bmesh.new()
    bm.from_mesh(me)
    assert all(e.is_manifold for e in bm.edges),name
    bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces))
    if bm.calc_volume(signed=True)<0: bmesh.ops.reverse_faces(bm,faces=list(bm.faces))
    bm.to_mesh(me)
    bm.free()
    me.update()
    ob=bpy.data.objects.new(name,me)
    col.objects.link(ob)
    ob.parent=parent
    ob.location=center
    if bevel:
        md=ob.modifiers.new('Edge catches','BEVEL')
        md.width=bevel
        md.segments=steps
        md.limit_method='ANGLE'
        md.angle_limit=.49
    return ob

def loft(name,rings,c,bevel=0,steps=1):
    n=len(rings[0])
    fs=[]
    cols=[]
    def add(face,i,j):
        fs.append(face)
        cols.append(c(i,j) if callable(c) else c)
    add(tuple(reversed(range(n))),-1,0)
    for i in range(len(rings)-1):
        for j in range(n):
            a=i*n+j
            b=i*n+(j+1)%n
            add((a,b,b+n,a+n),i,j)
    idx=(len(rings)-1)*n
    if name=='Yellow hexagonal barrel':
        for j in range(n): add((idx+j,idx+(j+1)%n,idx+n),len(rings)-1,0)
        rings.append([sum(rings[-1],V())/n])
    else: add(tuple(range(idx,idx+n)),len(rings)-1,0)
    return geo(name,sum(rings,[]),fs,cols,bevel,steps)

X=V((1,0,0))
Y=V((0,1,0))
Z=V((0,0,1))
def axis(d):
    d=V(d).normalized()
    u=d.cross(Y if abs(d.y)<.9 else Z).normalized()
    return u,d.cross(u),d

def lathe(name,p,d,profile,c,n=12,phase=0):
    u,v,d=axis(d)
    rings=[]
    for h,r in profile:
        rings.append([V(p)+d*h+(u*cos(a)+v*sin(a))*(r(j) if callable(r) else r)
                      for j in range(n) for a in [tau*j/n+phase]])
    return loft(name,rings,c)

def rod(name,p,q,r,c,n=12):
    return lathe(name,p,V(q)-V(p),[(0,r),((V(q)-V(p)).length,r)],c,n)

def panel(name,p,u,v,d,outline,c,bevel=0,steps=1):
    return loft(name,[[V(p)+u*x+v*y+s*V(d)*.5 for x,y in outline] for s in [-1,1]],c,bevel,steps)

def box(name,p,sz,c,b=0,steps=1,dirs=(X,Y,Z)):
    x,y,z=[s*.5 for s in sz]
    return panel(name,p,dirs[0],dirs[1],dirs[2]*(2*z),[(-x,-y),(x,-y),(x,y),(-x,y)],c,b,steps)

def roundrect(w,l,r,k=3):
    return [(u*(w/2-r)+r*cos(a),v*(l/2-r)+r*sin(a)) for i,(u,v) in enumerate([(1,1),(-1,1),(-1,-1),(1,-1)]) for j in range(k+1) for a in [(i+j/k)*pi/2]]

def disk(name,p,w,l,h,r,c,b=0,k=3):
    return panel(name,p,X,Z,h*Y,roundrect(w,l,r,k),c,b)

def link(name,p,q,w,h,c,b=0):
    vec=V(q)-V(p)
    box(name,(V(p)+V(q))*.5,(w,h,vec.length),c,b,1,axis(vec))

def screw(p,d,r,slot=True):
    d=V(d).normalized()
    p=V(p)
    lathe('Brass fastener',p,d,[(-.20*r,r),(.12*r,r),(.32*r,.82*r)],lambda i,j: light if i==1 else brass,10)
    if slot:
        u,v,_=axis(d)
        box('Driver cut',p+d*.321*r,(r*1.4,r*.20,r*.035),bronze,dirs=(u,v,d))

def plane():
    model('Plane')
    # A two-part machined sole leaves a real throat for the blade.
    for a,b,nose in [(-1.2,-.33,True),(-.145,1.2,False)]:
        pts=[(x,z) for x,z in roundrect(.88,2.4,.225) if (z<0)==nose]
        if nose: pts=[(-.44,b)]+pts+[(.44,b)]
        else: pts=[(.44,a)]+pts+[(-.44,a)]
        panel('Polished sole',(0,.043,0),X,Z,Y*.086,pts,steel,.016)
    disk('Toe deck',(0,.13,-.774),.838,.837,.112,.19,ink,.017)
    disk('Heel deck',(0,.13,.514),.838,1.33,.112,.19,ink,.017)
    disk('Jade toe insert',(0,.185,-.783),.70,.704,.023,.20,jade,.007)
    disk('Jade heel insert',(0,.185,.769),.68,.7,.023,.19,jade,.006)
    for s in [-1,1]:
        outer=[(-1.032,.065),(1.032,.065),(1.017,.175),(.87,.211),(.636,.245),(.50,.288),(.356,.408),(.264,.46),(.125,.473),(-.05,.427),(-.225,.31),(-.365,.254),(-.84,.22),(-1.012,.178)]
        panel('Cast cheek',(.383*s,0,0),Z,Y,X*.092,outer,ink,.018)
        profile=[(-.925,.108),(.907,.108),(.786,.186),(.572,.207),(.428,.263),(.305,.362),(.204,.397),(.089,.382),(-.074,.304),(-.222,.208),(-.42,.176),(-.797,.161)]
        panel('Enamel side field',(.43*s,0,0),Z,Y,X*.009,profile,jade)
        panel('Gold pinstripe',(.435*s,0,0),Z,Y,X*.005,[(-.81,.121),(.762,.121),(.71,.14),(-.755,.14)],brass)
        rod('Pivot escutcheon',(.427*s,.29,.175),(.441*s,.29,.175),.086,pine)
        screw((.441*s,.29,.175),X*s,.06)
        for z in (-.571,-.492,-.413):
            panel('Maker mark',(.436*s,0,z),Z,Y,X*.007,[(-.032,.156),(.003,.156),(.05,.218),(.015,.218)],light)
    # Turned fore knob with laminated wood and a recessed slotted cap.
    p=(0,0,-.789)
    lathe('Knob pedestal',p,Y,[(.19,.233),(.22,.233),(.266,.189),(.286,.184)],lambda i,j: brass if i==1 else iron,16)
    lathe('Fore grip',p,Y,[(.276,.176),(.31,.196),(.35,.188),(.393,.153),(.461,.143),(.528,.174),(.607,.235),(.692,.254),(.772,.232),(.823,.177),(.848,.112)],
          lambda i,j: nut if i in (0,2,10) else [maple,maple,0xC56A36,maple,0xAC502A,0xB9552E,maple,0xCC6B38][j%8],16)
    rod('Ferrule',(.0,.335,-.789),(.0,.359,-.789),.192,brass,16)
    rod('Countersink',(.0,.837,-.789),(.0,.849,-.789),.103,plum)
    screw((0,.849,-.789),Y,.073)
    # Shaped hardwood tote. Thick neck, hooked horn and saddle allow finger clearance.
    disk('Tote foot',(0,.216,.79),.458,.672,.067,.135,iron,.012)
    disk('Tote brass shoe',(0,.251,.79),.405,.638,.035,.126,brass,.009)
    tote=[(.256,.77,.293,.177),(.288,.77,.30,.18),(.342,.802,.233,.173),
          (.403,.868,.158,.147),(.483,.868,.127,.133),(.58,.81,.128,.139),
          (.708,.73,.147,.147),(.823,.671,.157,.157),(.915,.644,.166,.154),
          (.965,.661,.189,.151),(1.026,.721,.242,.159),(1.079,.718,.205,.135),(1.122,.673,.136,.096),(1.13,.669,.080,.067)]
    loft('Curved tote',[[V((rx*cos(a),y,z+rz*sin(a))) for j in range(12) for a in [tau*j/12]] for y,z,rz,rx in tote],
         lambda i,j: [maple,0xCB6D35,0xB35830,0xA54A27,0xC36535,maple,maple,0xB55B2B,0xC56736,0xB45931,0xA94C29,0xCD703B][j] if i>0 else nut)
    screw((0,1.131,.66),Y,.064)
    # Inclined blade, chip breaker and lever cap.
    t=V((0,.795,.607)).normalized()
    n=V((0,t.z,-t.y))
    o=V((0,.012,-.184))
    def at(h,s=0): return o+t*h+n*s
    box('Blade bed',at(.475,-.066),(.52,.63,.127),iron,.019,dirs=(X,t,n))
    box('High carbon iron',at(.444),(.636,.86,.053),steel,.01,dirs=(X,t,n))
    box('Honed edge',at(.057,.03),(.635,.106,.019),nickel,.004,dirs=(X,t,n))
    box('Breaker lip',at(.30,.055),(.614,.25,.078),nickel,.018,dirs=(X,t,n))
    panel('Lever cap',at(.58,.112),X,t,n*.086,[(-.279,-.235),(.279,-.235),(.268,-.09),(.199,.199),(.14,.258),(-.14,.258),(-.199,.199),(-.268,-.09)],jade,.022,2)
    diskcenter=at(.576,.154)
    rod('Clamp boss',diskcenter,diskcenter+n*.027,.145,pine,16)
    lathe('Knurled dial',diskcenter,n,[(.018,.107),(.043,lambda j: .136 if j%2==0 else .118),(.101,lambda j: .136 if j%2==0 else .118),(.115,.101)],lambda i,j: light if i==2 else brass if j%2==0 else 0xD78728,32)
    screw(diskcenter+n*.115,n,.069)
    for s in (-1,1):
        for i in range(3):
            box('Registration line',at(.424+i*.036,.156)+X*.181*s,(.073,.012,.008),light,dirs=(X,t,n))
    lathe('Cam toggle',at(.788,.164)-X*.162,X,[(0,.054),(.024,.068),(.296,.068),(.324,.054)],lambda i,j: rust if i!=1 else red,12)
    box('Cam tongue',at(.868,.194),(.182,.157,.053),red,.017,dirs=(X,t,n))
    for i in range(3):
        box('Grip flute',at(.866+.028*i,.223),(.126,.012,.007),rust,dirs=(X,t,n))
    rod('Depth spindle',at(.64,-.02),(.0,.492,.508),.044,iron)
    lathe('Depth stop',(0,.49,.406),Z,[(0,.084),(.01,.107),(.051,.107),(.063,.075)],lambda i,j: brass if j%2 else light,16)
    screw((0,.49,.472),Z,.048)
    for x in (-.276,.276):
        screw((x,.198,.87),Y,.033,False)


def center_model():
    corners=[ob.location+V(v) for ob in parent.children for v in ob.bound_box]
    center=V([(min(p[i] for p in corners)+max(p[i] for p in corners))/2 for i in range(3)])
    for ob in parent.children: ob.location-=center

def chips():
    for key,face,back,edge,turns,height in [
      ('Wood',0xF8B77C,0xC47743,0xFFD49D,1.39,.9),
      ('Paint',0xFFCA05,0xFF9A00,0xFFE95B,1.2,.72),
      ('Gold',0xFFA300,0xF26B02,0xFFE352,1.48,1.)]:
        model(key)
        rings=[]
        steps=15 if key=='Gold' else 16
        for i in range(steps+1):
            t=i/steps
            a=t*turns*tau-.37
            r=.355-.279*t
            x,y,z=r*cos(a),height*r*sin(a),.31*(t-.5)
            if i==0: x-=.022; y-=.136
            u=V((cos(a),height*sin(a),0))*.022
            v=V((0.08*t,.085*sin(a),1))*(.123+.037*cos(a*1.6))
            rings.append([V((x,y,z))+u*s+v*f for s,f in [(1,1),(1,-1),(-1,-1),(-1,1)]])
        def shade(i,j):
            if i<0 or i>=steps: return edge
            if key=='Gold' and i in (2,6,9,13): return 0xFFF4AE
            if j==2: return back
            if j!=0: return edge
            return face
        loft('Spiral',rings,shade)
        if key=='Gold':
            # Small integral star that catches light on the upper edge of the foil.
            ct=V((.042,.206,.137))
            star=[ct+V((sin(a)*r,cos(a)*r*1.325,0)) for j in range(8) for a,r in [(j*pi/4,.124 if j%2==0 else .04)]]
            geo('Star crest',star+[ct+Z*.048,ct-Z*.05],[(j,(j+1)%8,k) for k in (8,9) for j in range(8)],[0xFFF5BA,0xFFD52F]*8)
        center_model()
    model('Graphite')
    for k,(x,z,size) in enumerate([(-.156,.098,.192),(.15,.024,.219),(-.093,-.159,.145),(.26,-.168,.082)]):
        rings=[]
        for h,r,dx in [(0,.75,0),(.64,1,.04),(1.4,.51,-.175)]:
            rings.append([(x+size*(r*cos(a)+dx),size*(h+sin(7*a)*.12*h),z+size*.81*r*sin(a)) for j in range(6) for a in [tau*j/6+k+h*.155]])
        loft('Broken flake',rings,lambda i,j: [0x232441,0x414769,0x565875,0x353B5E,0x272F45,0x303454][(i+j+k)%6] if i<2 else 0x999FB8)
    center_model()

def bag():
    model('Bag')
    # Cotton duck canvas, gusseted lower corners, folded mouth and a dark lining.
    def ring(y,w,d,r,flop):
        return [(x,y+flop*(abs(x)*1.5-.6)+.02*flop*z,z) for x,z in roundrect(w,d,r,3)]
    rows=[(.002,1.15,.62,.2,0),(.09,1.35,.8,.2,0),(.21,1.4,.834,.205,0),
          (.39,1.385,.811,.22,.022),(.78,1.32,.803,.226,.029),(.953,1.31,.731,.221,.042),
          (1.,1.372,.791,.248,.041),(1.126,1.371,.789,.248,.041),(1.152,1.315,.736,.21,.041),
          (1.127,1.253,.679,.191,.041),(.964,1.208,.598,.17,.041),(.256,1.221,.637,.176,0)]
    loft('Open canvas body',[ring(*row) for row in rows],
         lambda i,j:[plum,clay,nut,tan,0xDFA663,0xDFAC66,0xBD804A,pine,jade,mint,0x704132,0x643C2E,plum][i+1])
    for s in (-1,1):
        for x in (-.391,.391):
            box('Webbing',(x,.603,.394*s),(.124,.861,.059),nut,.012)
            box('Leather keeper',(x,.934,.425*s),(.156,.249,.043),maple,.014)
            screw((x,.884,.446*s),Z*s,.036,False)
            screw((x,.303,.427*s),Z*s,.034,False)
            for dr in (-1,1):
                box('Seam',(x+.041*dr,.572,s*.425),(.008,.404,.008),linen)
        loft('Carry loop',[[((.393+w)*cos(a),1.02+(.538+w)*sin(a),s*(.402+z-.10*sin(a))) for w,z in [(-.048,-.022),(.048,-.022),(.048,.022),(-.048,.022)]] for i in range(11) for a in [pi*i/10]],
             lambda i,j: nut if j in (0,2) else maple)
    panel('Utility pocket',(0,.585,.432),X,Y,Z*.116,[(-.29,.223),(-.29,-.16),(-.213,-.247),(.213,-.247),(.29,-.16),(.29,.223)],jade,.028)
    box('Welt',(0,.811,.464),(.586,.054,.10),mint,.016)
    panel('Woven patch',(0,.57,.499),X,Y,Z*.025,roundrect(.337,.262,.04,2),linen)
    # Embroidered pencil emblem.
    u=V((.849,.529,0))
    v=V((-.529,.849,0))
    panel('Badge pencil',(0,.57,.513),u,v,Z*.008,[(-.091,-.04),(.087,-.04),(.087,.04),(-.091,.04)],amber)
    panel('Badge point',(0,.57,.514),u,v,Z*.008,[(-.091,-.04),(-.091,.04),(-.152,0)],ink)
    panel('Badge eraser',(0,.57,.514),u,v,Z*.008,[(.085,-.04),(.085,.04),(.13,.04),(.13,-.04)],red)
    for x in (-.652,.652):
        box('Tool sleeve',(x,.553,-.01),(.154,.543,.33),pine,.039)
        box('Sleeve cuff',(x,.786,-.01),(.172,.084,.359),jade,.021)
    for i,c in enumerate((amber,red)):
        p=V((.664,.725,-.094+i*.17))
        d=V((.09,.999,-.07+i*.15))
        lathe('Marking pencil',p,d,[(0,.072),(.441-i*.109,.072),(.567-i*.109,.024),(.603-i*.109,.008)],lambda k,j: c if k<1 else linen if k==1 else deep,6)

def lamp():
    model('Lamp')
    lathe('Weighted foot',(0,0,0),Y,[(0,.529),(.041,.564),(.079,.564),(.11,.557),(.151,.557),(.209,.467),(.241,.272),(.255,.18)],lambda i,j:[deep,ink,brass,pine,jade,jade,jade,brass,ink][i+1],18)
    lathe('Yoke',(0,.236,0),Y,[(0,.179),(.16,.179),(.192,.128),(.225,.126)],lambda i,j:brass if i==1 else ink)
    rod('Toggle sleeve',(-.409,.163,.099),(-.409,.269,.099),.086,pine)
    rod('Toggle',(-.409,.232,.099),(-.409,.291,.099),.057,red)
    a=V((0,.441,0))
    b=V((.488,1.624,-.18))
    c=V((-.62,2.597,.17))
    d=V((-.448,-.813,.372)).normalized()
    for start,end in ((a,b),(b,c)):
        normal=Z.cross(end-start).normalized()
        for s in (-1,1):
            link('Counterbalanced arm',start+.079*s*normal,end+.079*s*normal,.08,.096,ink,.012)
        rod('Spring',start,start+(end-start)*.46,.041,steel,8)
    for p in (a,b,c):
        rod('Hinge',p-Z*.113,p+Z*.113,.15,pine)
        rod('Enamel cap',p+Z*.105,p+Z*.129,.15,jade)
        screw(p+Z*.132,Z,.084)
        screw(p-Z*.118,-Z,.069)
    p=c+.157*d
    lathe('Socket housing',p,d,[(-.084,.119),(.122,.119),(.122,.155),(.18,.155)],lambda i,j:ink if i<1 else brass)
    lathe('Spun bell',p,d,[(.156,.184),(.199,.25),(.276,.292),(.496,.425),(.56,.473),(.609,.478),(.62,.452),(.593,.426),(.288,.255)],lambda i,j: jade if i<3 else pine if i==3 else brass if i<6 else cream,18)
    lathe('Opal diffuser',p,d,[(.297,.14),(.487,.204),(.587,.19),(.639,.127),(.662,.07)],0xFFF6D6,12)
    rod('Switch cord',p+d*.437+Z*.334,p+d*.437+Z*.334-Y*.497,.014,ink,6)
    lathe('Toggle bob',p+d*.437+Z*.334-Y*.558,Y,[(0,.042),(.077,.059),(.106,.033)],brass,8)

def vise():
    model('Vise')
    lathe('Swivel base',(0,0,0),Y,[(0,.543),(.065,.576),(.141,.576),(.164,.525),(.184,.517),(.216,.484)],lambda i,j: ink if i<2 else brass if i==2 else pine,16)
    box('Bed',(0,.319,-.092),(.854,.322,1.109),pine,.073)
    box('Slide',(0,.454,.264),(.658,.314,1.407),iron,.033)
    box('Rail',(0,.605,.281),(.495,.05,1.237),steel,.018)
    for s in (-1,1):
        z=.092+s*.449
        panel('Jaw casting',(0,0,z),X,Y,Z*.365,[(-.439,.274),(.439,.274),(.439,.64),(.627,.832),(.627,1.013),(-.627,1.013),(-.627,.832),(-.439,.64)],jade,.037)
        box('Jaw liner',(0,.957,z-s*.189),(1.3,.274,.14),nickel,.019)
        box('Top ridge',(0,1.028,z+s*.038),(1.25,.076,.192),steel,.018)
        for x in (-.451,.451):
            screw((x,.918,z+s*.184),Z*s,.056)
    lathe('Hub',(0,.458,.696),Z,[(0,.229),(.166,.229),(.198,.19),(.276,.19),(.308,.113),(.43,.113),(.452,.09)],lambda i,j:pine if i<2 else brass if i<=3 else iron,14)
    d=V((.853,.522,0)).normalized()
    p=V((0,.452,1.07))
    rod('Sliding lever',p-d*.621,p+d*.774,.041,nickel,8)
    for s in (-1,1):
        lathe('Turned handle',p+d*(.72 if s==1 else -.56),d*s,[(0,.076),(.071,.109),(.135,.085)],nut,9)

def pencil():
    model('Pencil')
    # Slice a cylindrical sharpening cone against six painted faces. At a flat
    # the knife meets the lacquer earlier, giving a scalloped edge at each seam.
    sample_count=6
    ring={}
    for key in ('point','tip','lead','sap','paint','enamel','shaft','cut'):
        ring[key]=[]
    for i in range(sample_count*6):
        a,b=((i//sample_count+k)*tau/6 for k in (0,1))
        f=(i%sample_count)/sample_count
        y=((1-f)*sin(a)+f*sin(b))*6
        z=((1-f)*cos(a)+f*cos(b))*6
        r=sqrt(y*y+z*z)
        d=V((0,y,z))/r
        for key,x,radius in [('point',0,.169),('tip',.182,.23),('lead',3.5,1.4),
                        ('sap',2.5*r-.37,r-.15),('paint',2.5*r,r),('enamel',2.5*r+.15,r),
                        ('shaft',78.94,r),('cut',79.155,r*.983)]:
            ring[key].append(X*x+d*radius)
    loft('HB point',[ring['point'],ring['tip'],ring['lead']],
         lambda i,j:[0x45495A,0x35384A,0x474C5A,0x494D5A,0x3C4051,0x3E445A][j%6] if i>0 else 0x202335)
    wood=[0xEDBD82,0xE9B87C,0xF5C68B,0xF6CE91,0xE7B47B,0xDFAE74,0xF0C084]
    loft('Cedar',[ring['lead'],ring['sap'],ring['paint']],lambda i,j:wood[(j*19+j//9)%7] if i<=0 else 0xDE9F55)
    loft('Yellow hexagonal barrel',[ring['paint'],ring['enamel'],ring['shaft'],ring['cut']],
         lambda i,j: 0xFFCE29 if i==0 else [0xFFC309,0xFFCA12,0xFFB200,0xF69A09,0xEDA312,0xFFA611][j//sample_count] if i==1 else 0xE18B1A)
    for x,w,c in [(72.23,.9,ink),(73.6,.38,ink),(74.2,.26,linen)]:
        loft('Grade ring',[[V((k,p.y*1.004,p.z*1.004)) for p in ring['shaft'][::sample_count]] for k in [x,x+w]],c)
    profile=[(78.71,5.75),(78.9,6.027),(79.242,6.039),(79.426,5.99)]
    for x in (80.53,81.29,84.931,85.69):
        profile.extend([(x-.306,5.99),(x-.133,6.143),(x+.133,6.143),(x+.29,5.99)])
    profile.extend([(86.393,5.99),(86.591,6.06),(86.855,6.06),(87.038,5.81)])
    lathe('Pressed ferrule',(0,0,0),X,profile,
          lambda i,j: iron if i in (0,3,7,11,15,19,22) else nickel if i in (4,8,12,16,20) else steel,18)
    lathe('Rubber eraser',(0,0,0),X,[(86.866,5.754),(94.51,5.754),(95.27,5.522),(95.792,5.044),(96,4.212)],
          lambda i,j: [0xE86F71,0xF57B7D,0xFF8583,0xFD8880,0xFF9593,0xFF9292][i+1],18)

def export():
    # Triangulate only evaluated meshes. Never overwrite source geometry.
    bpy.context.view_layer.update()
    deps=bpy.context.evaluated_depsgraph_get()
    dest=ROOT.parent/'src'/'shared'/'MeshData.luau'
    modules={'MeshPlane':['Plane'],'MeshChips':['Wood','Paint','Gold','Graphite'],'MeshBag':['Bag'],'MeshProps':['Lamp','Vise'],'MeshPencil':['Pencil','Tail']}
    sections={}
    for name,origin in list(models.items())+[('Tail',models['Pencil'])]:
        out=[]
        vertices=[]
        faces=[]
        palette=[]
        colors={}
        local=origin.matrix_world.inverted()
        for ob in origin.children:
            if name=='Tail' and ob.name not in ['Pressed ferrule','Rubber eraser']: continue
            ev=ob.evaluated_get(deps)
            me=ev.to_mesh()
            me.calc_loop_triangles()
            xf=local@ev.matrix_world
            start=len(vertices)+1
            for v in me.vertices:
                x,y,z=xf@v.co
                vertices.append((round(x,4),round(z,4),round(-y,4)))
            for tri in me.loop_triangles:
                rgb=me.materials[tri.material_index]['rgb']
                if rgb not in colors:
                    palette.append(rgb)
                    colors[rgb]=len(palette)
                a,b,c=(start+i for i in tri.vertices)
                p,q,r=[V(vertices[i-1]) for i in [a,b,c]]
                assert (p-q).cross(p-r).length>1e-8, (name,ob.name,p,q,r)
                faces.append((a,b,c,colors[rgb]))
            ev.to_mesh_clear()
        lo=[min(d) for d in zip(*vertices)]
        hi=[max(d) for d in zip(*vertices)]
        print(name,len(vertices),'vertices',len(faces),'triangles',lo,hi,'colors',len(palette),flush=True)
        def number(x):
            if x==0: return '0'
            return ('%.4f'%x).rstrip('0').rstrip('.').replace('0.','.',1) if abs(x)<1 else ('%.4f'%x).rstrip('0').rstrip('.')
        out.extend([name+' = {','c = {'+','.join(f'0x{c:06X}' for c in palette)+'},','v = {'])
        for i in range(0,len(vertices),10):
            out.append(','.join(number(v) for vert in vertices[i:i+10] for v in vert)+',')
        out.append('}, f = {')
        for i in range(0,len(faces),12):
            out.append(','.join(str(v) for f in faces[i:i+12] for v in f)+',')
        out.append('}},')

        sections[name]=out
    dest.parent.mkdir(parents=True,exist_ok=True)
    hdr=['-- Generated from art/workshop.py via Blender. Vertex xyz, triangle ijk + palette index.']
    index=hdr[:]
    for key,parts in modules.items():
        out=hdr+['return {']+sum((sections[p] for p in parts),[])+['}']
        data='\n'.join(out)+'\n'
        assert len(data)<170000
        dest.with_name(key+'.luau').write_text(data,encoding='utf-8')
        index.append(f'local {key} = require(script.Parent.{key})')
        print(key,len(data),'bytes raw',flush=True)
    index+=['return {']+['    '+p+' = '+key+'.'+p+',' for key,parts in modules.items() for p in parts]+['}']
    dest.write_text('\n'.join(index)+'\n',encoding='utf-8')

def present():
    S.name='Workshop • editable originals'
    all_cols={key:root.users_collection[0] for key,root in models.items()}
    for key,pos in {
        'Bag':(-2.51,0,-.45),'Plane':(0,0,0),'Vise':(2.07,0,.446),'Lamp':(3.35,0,-.63),
        'Wood':(-1.5,.276,1.52),'Paint':(-.5,.234,1.52),'Gold':(.5,.3237,1.52),'Graphite':(1.5,.172,1.52),
        'Pencil':(-9,6.0497,-13)
    }.items():
        models[key].location=convert(pos)
        all_cols[key].instance_offset=convert(pos)
    for screen in bpy.data.screens:
        for area in screen.areas:
            if area.type=='VIEW_3D':
                space=area.spaces.active
                space.shading.color_type='MATERIAL'
                space.overlay.show_extras=False
                space.region_3d.view_distance=6.3
                space.region_3d.view_rotation=(-convert((.96,.79,.53))).to_track_quat('-Z','Y')
                space.region_3d.view_location=convert((0,.63,0))

    def studio(scene_name,view,lookat,width,res=1200):
        scene=bpy.data.scenes.new(scene_name)
        scene.render.engine='CYCLES'
        scene.cycles.samples=4 if '--draft' in sys.argv else 16
        scene.cycles.max_bounces=4
        scene.cycles.use_denoising=True
        scene.render.image_settings.file_format='PNG'
        scene.render.resolution_x=res
        scene.render.resolution_y=int(res*.625)
        scene.render.resolution_percentage=60 if '--draft' in sys.argv else 100
        scene.render.filepath=str(ROOT/(scene_name+'.png'))
        scene.world=bpy.data.worlds.new(scene_name+' • daylight')
        scene.world.color=(.52,.62,.75)
        scene.view_settings.view_transform='AgX'
        scene.view_settings.look='AgX - Medium High Contrast'
        def point(name,kind,p,aim):
            ob=bpy.data.objects.new(name,kind)
            scene.collection.objects.link(ob)
            ob.location=convert(p)
            ob.rotation_euler=convert(V(aim)-V(p)).to_track_quat('-Z','Y').to_euler()
            return ob
        cd=bpy.data.cameras.new('Inspection camera')
        cd.type='ORTHO'
        cd.ortho_scale=width
        scene.camera=point('Camera',cd,view,lookat)
        for label,position,energy,size,color in [
            ('Key',(-4.3,6.5,2.1),580,5,(1,.85,.67)),
            ('Sky',(4.2,6,4.2),375,4,(.77,.92,1)),
            ('Hair',(2,4.5,-4.85),691,3,(1,.92,.79)),
        ]:
            l=bpy.data.lights.new(label,'AREA')
            l.energy=energy
            l.size=size
            l.color=color
            point(label,l,position,(0,0,0))
        me=bpy.data.meshes.new('Paper')
        me.from_pydata([(-60,-60,-.001),(60,-60,-.001),(60,60,-.001),(-60,60,-.001)],[],[(0,1,2,3)])
        me.materials.append(material(0xAAD0D5))
        scene.collection.objects.link(bpy.data.objects.new('Paper',me))
        return scene
    def stage(scene,key,pos,angle=0,scale=1):
        ob=bpy.data.objects.new(key+' • preview',None)
        scene.collection.objects.link(ob)
        ob.instance_type='COLLECTION'
        ob.instance_collection=all_cols[key]
        ob.location=convert(pos)
        ob.rotation_euler.z=angle
        ob.scale=(scale,scale,scale)
    close=studio('Plane',(-4,3.8,-2.62),(0,.421,0),3.7,1440)
    stage(close,'Plane',(0,0,0))
    gallery=studio('Workshop',(0,9.705,10.64),(0,.498,.14),8.88,1600)
    stage(gallery,'Bag',(-3.013,0,.087),.259,1.12)
    stage(gallery,'Plane',(-.244,0,-.121),1.05,1.355)
    stage(gallery,'Vise',(2.634,0,1.392),-.321,1.092)
    stage(gallery,'Lamp',(3.127,0,-1.091),.207)
    stage(gallery,'Pencil',(-3.713,.3327,-2.634),0,.055)
    for i,(key,h) in enumerate([('Wood',.276),('Paint',.234),('Graphite',.171),('Gold',.3237)]):
        stage(gallery,key,(-3.183+i*1.312,h*1.27,2.481),-.31+.18*i,1.27)
    bpy.ops.wm.save_as_mainfile(filepath=str(ROOT/'Workshop.blend'),compress=True)
    for scene in (close,gallery):
        bpy.ops.render.render(write_still=True,scene=scene.name)

if __name__=='__main__':
    plane()
    chips()
    bag()
    lamp()
    vise()
    pencil()
    if '--render-only' not in sys.argv: export()
    if '--data-only' not in sys.argv: present()


