"""blender -b --factory-startup --python-exit-code 1 -P undercroft_065.py -- 1 (or 2)"""
import json
import struct
import sys
from math import pi, sin, cos, radians
from pathlib import Path
import bpy
from mathutils import Matrix, Vector


OUT = Path(__file__).resolve().parents[3] / 'assets/models/traps'
OUT.mkdir(exist_ok=True, parents=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.unit_settings.system = 'METRIC'
palette = dict(shadow='1A1A1F', wood='704732', cut='AA7953', slate='2A2F36',
               rope='BE905C', hemp='916641', straw='C39959', pale='D7B878',
               bronze='B47840', rim='E4B977', red='8A3B2E', iron='616066')
joint = None
def loft(rows, mat, n=8, transform=Matrix.Identity(4)):
    """Closed elliptical sections (height, radii, centre x/y)."""
    start = len(verts)
    for k, (z, rx, ry, x, y) in enumerate(rows):
        for i in range(n):
            a = (i+.5)*2*pi/n
            verts.append(transform @ Vector((x+rx*cos(a), y+ry*sin(a), z)))
        if k:
            for i in range(n):
                a = start+(k-1)*n+i
                b = start+(k-1)*n+(i+1)%n
                faces.append((a,b,b+n,a+n))
    faces.extend([range(start+n-1,start-1,-1),range(len(verts)-n,len(verts))])
    colors.extend([mat]*(len(faces)-len(colors)))
    groups.setdefault(joint, []).extend(range(start,len(verts)))


def bar(a,b,r,mat,n=6,end=None):
    d = Vector(b)-Vector(a)
    m = Matrix.Translation(a) @ d.to_track_quat('Z','Y').to_matrix().to_4x4()
    loft([(0,r,r,0,0),(d.length,end or r,end or r,0,0)],mat,n,m)

palette.update(teal='4F8A7B',gold='E0A84A',stone='818184',mint='99DAC0',mist='91D8BD')
batch = int(sys.argv[-1])
names = 'spike_pit dart_wall falling_net_weight oil_slick stuck_door whistle_pipe pressure_gong false_wall'.split()
sides = (-1,1)

def box(x,y,z,w,d,h,m):
    loft([(v,w*.707107,d*.707107,x,y) for v in (z,z+h)],m,4)

def disc(x,y,z,r,h,m,n=12):
    bar((x,y,z),(x,y,z+h),r,m,n)

def trap(i,s):
    box(0,0,0,.92,.92,.04,'slate')
    for x in sides:
        for y in sides:
            disc(.397*x,.397*y,.04,.032,.018,'gold',6)
    if i==0:
        box(0,0,.04,.74,.74,.02,'shadow')
        for a in sides:
            for j in range(-2,3):
                box(.405*a,.158*j,.04,.075,.15,.06,'red')
                box(.158*j,.405*a,.04,.15,.075,.06,'red')
        for x in (-.23,0,.23):
            for y in (-.23,0,.23):
                disc(x,y,.06,.105,.03,'iron',6)
                bar((x,y,.09),(x,y,.18+.29*s),.084,'stone',5,.004)
    elif i in (1,7):
        start=len(verts)
        for k in range(3):
            n=3+k%2
            for j in range(n):
                box(.84*((j+.5)/n-.5),0,.04+k*.15,.84/n-.009,.21,.143,
                    'red' if i==1 and k==1 else ('iron','slate')[(k+j)%2])
        box(0,0,.49,.89,.25,.055,'stone')
        if i==1:
            for x in (-.28,0,.28):
                for y,r,m in [(.14,.106,'bronze'),(.155,.077,'shadow'),(.17,.034,'gold')][:3-s]:
                    bar((x,.1,.27),(x,y,.27),r,m,8)
        else:
            for y,r,m in [(.14,.173,'teal'),(.15,.095,'gold')]:
                loft([(z,r,r,0,0) for z in (0,.04)],m,4,
                     Matrix.Translation((0,y,.27)) @ Matrix.Rotation(pi/2,4,'X') @ Matrix.Rotation(pi/4,4,'Z'))
            if s:
                for j in range(start,len(verts)):
                    verts[j]=Matrix.Rotation(pi/2,4,'Z') @ verts[j]
    elif i in (2,6):
        for a in sides:
            box(.34*a,0,.04,.08,.1,.52,'wood')
            box(.34*a,0,.04,.12,.14,.1,'teal')
            disc(.34*a,0,.54,.057,.04,'gold',8)
        box(0,0,.49,.85,.09,.065,'cut')
        if i==2:
            z=.25-.21*s
            loft([(z+h,r,r,0,0) for h,r in [(0,.22),(.14,.24),(.21,.17)]],'iron')
            disc(0,0,z+.07,.248,.05,'red',8)
            for a in sides:
                bar((.135*a,0,z+.17),(.07*a,0,.53),.023,'rope')
                bar((.11*a,.205,z),(.08*a,.17,z+.205),.025,'rope')
        else:
            box(0,.29,.04,.42,.23,.06-.04*s,'bronze')
            for a in sides:
                bar((.1*a,0,.39),(.12*a,0,.52),.017,'rope')
            for y,r,m in [(.04,.2,'gold'),(.055,.165,'bronze'),(.097,.068,'gold')]:
                bar((0,0,.26),(0,y,.26),r,m,16)
            bar((.32,.14,.45),(.31*(1-s),.145,.26),.021,'cut')
            disc(.31*(1-s),.145,.21,.055,.1,'pale',8)
    elif i==3:
        for j in range(7):
            a=j*2*pi/7
            r=.09+.135*s
            disc(r*cos(a),r*sin(a),.04,.105+.1*s,.016+j*.001,'shadow')
            if j%2:
                bar((r*cos(a),r*sin(a),.064),(r*cos(a)+.08,r*sin(a),.064),.009,'gold')
        disc(0,0,.04,.14,.025,'shadow')
        if not s:
            loft([(z,r,r,0,-.24) for z,r in [(.04,.08),(.19,.15),(.28,.055),(.34,.06)]],'teal')
            disc(0,-.24,.33,.045,.05,'rope')
    elif i==4:
        for j in range(-3,4):
            box(j*.104,0,.04,.1,.089,.51-.016*j*j,'cut' if j%2 else 'wood')
        for a in sides:
            box(.39*a,0,.04,.075,.15,.52,'iron')
            box(0,.055,.265+.115*a,.73,.04,.04,'shadow')
            bar((.3*a,.07,.26),(.3*a,.09,.26),.038,'gold')
        bar((-.39,.11,.1),(.39,.11,.42-.32*s),.054,'teal',4)
    elif i==5:
        disc(0,0,.04,.31,.09,'teal')
        for j in (-1,0,1):
            x=j*.17
            h=.41+j*.1
            disc(x,0,.13,.066,h-.13,'bronze')
            disc(x,0,h-.03,.08,.035,'gold')
            disc(x,0,h,.054,.008,'shadow')
            if s:
                bar((x,0,h+.02),(x+.055,0,h+.075),.022,'mint',5,.006)
        box(0,.365,.04,.39,.10,.09-.07*s,'gold')
    else:
        extra_trap(i,s)

if batch==2:
    names.extend('mirror_turn cage_drop cellar_mastiff rats canal_eel bats the_restless delver_doorwarden'.split())

def extra_trap(i,s):
    if i==8:
        start=len(verts)
        for a in sides:
            box(a*.31,0,.04,.064,.14,.32,'bronze')
            bar((a*.22,0,.31),(a*.38,0,.31),.046,'gold')
        for y,r,m in [(0,.26,'gold'),(.025,.234,'teal'),(.04,.21,'mint')]:
            bar((0,-.05,.31),(0,y,.31),r,m,16)
        for a in (0,.08):
            bar((-.12+a,.045,.22),(.03+a,.045,.44),.012,'pale')
        for j in range(start,len(verts)):
            verts[j]=Matrix.Rotation(s*pi/2,4,'Z') @ verts[j]
    else:
        z=.04 if s else .28
        for a in sides:
            for b in sides:
                box(.35*a,.35*b,.04,.05,.05,.51,'bronze')
                disc(.35*a,.35*b,.54,.048,.045,'gold',6)
            for j in range(-2,3):
                for x,y in [(a*.35,.12*j),(.12*j,a*.35)]:
                    disc(x,y,z,.02,.53-z,'iron',6)
            for h in (z,.51):
                box(a*.35,0,h,.06,.74,.045,'teal')
                box(0,a*.35,h,.74,.06,.045,'teal')
        for j in range(-2,3):
            box(j*.12,0,.52,.046,.68,.03,'iron')
        box(0,.39,z,.13,.05,.12,'gold')
        box(0,.42,z+.03,.03,.01,.06,'shadow')

def oval(x,y,z,w,d,h,m,n=7):
    loft([(z+h*t,w*r,d*r,x,y) for t,r in [(-1,.42),(-.32,1),(.52,.9),(1,.35)]],m,n)

def creature(i,s):
    alert,reach,down = s==1,s==2,s==3
    if i==10:
        oval(0,-.06,.44,.177,.332,.196,'wood')
        oval(0,.114,.45,.205,.16,.225,'cut')
        y=.233+.085*reach
        z=[.64,.765,.535,.375][s]
        bar((0,.115,.45),(0,y,z),.16,'cut')
        bar((0,y-.07,z-.105),(0,y-.04,z-.039),.19,'teal',9)
        oval(0,y,z,.188,.15,.158,'cut')
        oval(0,y+.127,z-.05,.135,.1,.092,'slate')
        oval(0,y+.21,z-.016,.076,.041,.049,'shadow')
        oval(0,y+.155,z-.135-.04*reach,.101,.061,.038,'wood')
        disc(0,y+.14,z-.207,.041,.069,'gold',6)
        for a in sides:
            oval(a*.085,y+.123,z+.03,.022,.026,.021,'gold')
            bar((a*.14,y-.037,z+.105),(a*.212,y,z-.087+.12*alert),.086,'shadow',5,.025)
            for b in sides:
                x=a*.114
                t=.191*b-.055
                foot=t+.09*b*reach+.045*a
                bar((x,t,.439),(x,foot,.064),.091,'wood',6,.046)
                oval(x,foot+.023,.054,.065,.086,.053,'cut')
        bar((0,-.31,.46),(.105,-.5,.37+.29*alert),.056,'wood',6,.018)
    elif i==11:
        for j in (-1,0,1):
            x=j*(.255+.055*reach)
            y=.17-.23*abs(j)+.12*j*reach
            z=.19+.145*alert+.055*(j+1)-.06*reach
            m=['iron','slate','wood'][j+1]
            oval(x,y,.153,.126,.19,.153,m,6)
            bar((x,y,.157),(x,y+.122,z),.106,m,6,.09)
            bar((x,y+.098,z),(x,y+.298,z-.049),.114,m,7,.024)
            oval(x,y+.297,z-.049,.025,.025,.026,'rope',5)
            for a in sides:
                oval(x+.085*a,y+.117,z+.083,.059,.031,.067,'cut',6)
                oval(x+.058*a,y+.19,z+.017,.02,.02,.019,'gold',5)
                oval(x+.09*a,y+.115,.028,.044,.069,.027,'rope',5)
            bar((x,y-.12,.08),(x-.093,y-.31,.027),.024,'cut')
            bar((x-.093,y-.31,.027),(x+.055,y-.395,.022),.024,'cut',5,.006)
    elif i==12:
        disc(0,0,0,.46,.054,'teal',16)
        for a in sides:
            for j in range(4):
                t=j*.49
                bar((a*.38*cos(t),.36*sin(t),.057),(a*.38*cos(t+.36),.36*sin(t+.36),.057),.012,'mint')
        h=[.48,.76,.53,.22][s]
        y=[.11,.045,.32,.23][s]
        pts=[(-.39,.07,.06),(-.3,-.21,.09),(.07,-.28,.105),(.22,-.13,.167),(.13,0,h*.65),(0,y,h)]
        for j,(a,b) in enumerate(zip(pts,pts[1:])):
            bar(a,b,.023+.02*j,'slate',8,.048+.02*j)
            oval(*b,*([.05+.018*j]*3),'slate',6)
        oval(0,y+.063,h,.134,.19,.108,'slate')
        oval(0,y+.115,h-.075-.043*reach,.106,.148,.041,'pale')
        for a in sides:
            oval(.102*a,y+.13,h+.037,.03,.03,.028,'gold')
            bar((.06*a,y,h-.05),(.245*a,y-.081,h-.125),.069,'teal',4,.009)
    elif i==13:
        for j in sides:
            y=j*.22
            z=.34+j*.14+.13*alert
            oval(0,y,z,.086,.113,.135,'shadow')
            oval(0,y+.08,z+.083,.081,.071,.081,'wood')
            for a in sides:
                bar((a*.047,y+.062,z+.12),(a*.09,y+.05,z+.234),.044,'iron',5,.004)
                oval(a*.038,y+.139,z+.093,.013,.015,.014,'gold',5)
                root=(a*.045,y,z)
                elbow=(a*.21,y+.07,z+.115)
                tip=(a*(.48-.16*down),y+.01,z+[.09,.29,-.18,-.22][s])
                bar(root,elbow,.027,'iron')
                bar(elbow,tip,.022,'iron',5,.006)
                edge=[root,(a*.15,y-.118,z-.086),(a*.24,y-.066,z-.021),(a*.35,y-.12,z-.066),tip]
                for p,q in zip(edge,edge[1:]):
                    k=len(verts)
                    verts.extend(map(Vector,[elbow,p,q,(elbow[0],elbow[1],elbow[2]-.034)]))
                    for f in [(0,1,2),(3,2,1),(0,3,1),(0,2,3)]:
                        faces.append(tuple(k+t for t in (f if a>0 else reversed(f))))
                        colors.append('slate')
    elif i==14:
        loft([(0,.034,.04,-.18,-.26),(.22,.13,.12,.038,-.115),(.42,.15,.12,.025,0),(.71,.26,.16,0,0),(.79,.122,.12,0,0)],'mist')
        oval(0,0,.865,.178,.162,.212,'mist')
        oval(0,.103,.858,.136,.085,.147,'slate')
        for a in sides:
            oval(.05*a,.177,.87,.014,.017,.029,'mint')
            hand=(a*(.33+.065*alert),.19+.21*reach,.45+.4*alert+.25*reach)
            bar((a*.17,0,.69),hand,.11,'mist',7,.078)
            oval(*hand,.052,.068,.092,'mint')
            bar((a*.18,.09,.73),(0,.165,.57),.016,'teal')
        oval(0,.17,.57,.044,.035,.056,'gold')
    else:
        for a in sides:
            box(.14*a,.06*a*reach,0,.212,.29,.36,'iron')
            box(.14*a,.05+.06*a*reach,0,.23,.37,.127,'stone')
        loft([(.29,.37,.26,0,0),(.63,.45,.28,0,0),(.81,.35,.25,0,0)],'iron',4)
        box(0,0,.363,.603,.425,.096,'teal')
        box(0,.226,.35,.145,.048,.122,'gold')
        box(0,0,.78,.357,.31,.293,'stone')
        box(0,0,1.012,.45,.38,.098,'slate')
        box(0,.182,.858,.35,.068,.112,'shadow')
        box(0,.228,.824,.074,.077,.16,'stone')
        for j in range(-2,3):
            box(j*.063,.193,.582+.047*abs(j),.059,.088,.264-.047*abs(j),'stone')
        for a in sides:
            box(a*.093,.223,.904,.078,.014,.026,'gold')
            box(a*.338,0,.632,.22,.363,.195,'stone')
            hand=(a*.345,.126+.22*reach,.42+.215*alert+.14*reach)
            bar((a*.35,0,.681),hand,.108,'iron')
            box(*hand,.19,.195,.154,'stone')
            box(a*.34,0,.744,.234,.38,.04,'teal')
    # Centre the silhouette and fit its cell, including outstretched limbs.
    if down and i in (10,11,15):
        turn=Matrix.Rotation(1.36 if i!=11 else .52,4,'Y')
        for j,v in enumerate(verts):
            verts[j]=turn @ v
    low,high = [Vector([fn(v[k] for v in verts) for k in range(3)]) for fn in (min,max)]
    span=high-low
    for v in verts:
        v.x=(v.x-(low.x+high.x)/2)*min(1,(.91 if down else .98)/span.x)
        v.y=(v.y-(low.y+high.y)/2)*min(1,(.91 if down else .98)/span.y)
        v.z=(v.z-low.z)*((.5 if down else max(.51,span.z))/span.z)
        if down:
            v.x+=.042*v.z
            if i in (10,11,13,15):
                v.y-=.07*v.z

# Build and audit the static pose swaps before arranging the preview.
for index,name in enumerate(names):
    guardian = index>=10
    states = ['idle','alert','strike','downed'] if guardian else ['armed','sprung']
    for s,state in enumerate(states):
        verts, faces, colors, groups = [], [], [], {}
        if guardian:
            creature(index,s)
        else:
            trap(index,s)
        label = ('' if guardian else 'trap_')+name+'_'+state
        if batch==1 and index>=8 or batch==2 and index<8:
            continue
        OUT = OUT.parent / ('guardians' if guardian else 'traps')
        OUT.mkdir(exist_ok=True)
        assert all(abs(v.x)<=.5 and abs(v.y)<=.5 and v.z>=-.00001 for v in verts),label
        assert max(v.z for v in verts)<(.6 if not guardian else 1.201),label
        mesh = bpy.data.meshes.new(label)
        mesh.from_pydata(verts,[],faces)
        obj = bpy.data.objects.new(label,mesh)
        scene.collection.objects.link(obj)
        for material, rgb in palette.items():
            mat = bpy.data.materials.new(material)
            mat.use_nodes = True
            shader = mat.node_tree.nodes['Principled BSDF']
            shader.inputs['Base Color'].default_value = [((v/255+.055)/1.055)**2.4 for v in bytes.fromhex(rgb)]+[1]
            shader.inputs['Roughness'].default_value = .76
            if material=='mist':
                shader.inputs['Alpha'].default_value = .51
                shader.inputs['Emission Color'].default_value = (.06,.33,.24,1)
                shader.inputs['Emission Strength'].default_value = .8
                mat.surface_render_method = 'BLENDED'
            mesh.materials.append(mat)
        for poly, color in zip(mesh.polygons,colors):
            poly.material_index = list(palette).index(color)
        bpy.context.view_layer.objects.active = obj
        bpy.ops.object.select_all(action='DESELECT')
        obj.select_set(True)
        path = OUT / (label+'.glb')
        bpy.ops.export_scene.gltf(filepath=str(path),use_selection=True,export_yup=True,
                                  export_format='GLB',export_animations=False)
        raw = path.read_bytes()
        data = json.loads(raw[20:20+struct.unpack_from('<I',raw,12)[0]])
        tris = sum(data['accessors'][p['indices']]['count']//3 for p in data['meshes'][0]['primitives'])
        print(label,tris,flush=True)
        assert tris < 2000
        slot = (index*2+s if batch==1 else ((index-8)*2+s if index<10 else (index-9)*4+s))
        obj.location = ((1.5-slot%4)*1.46,(slot//4-(1.5 if batch==1 else 3))*2,0)
        obj.rotation_euler.z = radians(45)
bpy.ops.mesh.primitive_plane_add(size=200)
bpy.context.object.data.materials.append(bpy.data.materials['shadow'])
scene.world = bpy.data.worlds.new('Vault')
scene.world.color = (.22,.21,.23)
for pos, power, tint in [((-3,4,5),500,(1,.78,.57)),((3,3,4),290,(.82,.89,1)),
                         ((0,-3,4),580,(1,.87,.69))]:
    bpy.ops.object.light_add(type='AREA',location=pos)
    lamp = bpy.context.object
    lamp.data.energy, lamp.data.size, lamp.data.color = power,4,tint
    lamp.rotation_euler = (Vector((0,0,.8))-lamp.location).to_track_quat('-Z','Y').to_euler()
bpy.ops.object.camera_add(location=(0,6,4.52))
scene.camera = bpy.context.object
scene.camera.rotation_euler = Vector((0,-6,-4.2)).to_track_quat('-Z','Y').to_euler()
scene.camera.data.type = 'ORTHO'
scene.camera.data.ortho_scale = 6.05 if batch==1 else 9.25
scene.render.engine = 'CYCLES'
scene.cycles.samples = 8
scene.cycles.use_denoising = True
scene.render.resolution_x, scene.render.resolution_y = 1440,1240 if batch==1 else 2100
scene.render.resolution_percentage = 100
scene.render.filepath = str(OUT / ('ar065-%d.png' % batch))
bpy.ops.render.render(write_still=True)

