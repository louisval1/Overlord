"""Shared metre-scale crew skeleton. Rest coordinates are X across, +Y forward."""
from math import pi, sin, cos, radians
import bpy
from mathutils import Matrix, Vector, Euler

SIDES = [(-1, '.L'), (1, '.R')]
CLIPS = dict(idle=40, walk=24, dig=32, sleep=44, carry=28, build=20, downed=30)


def build_rig():
    data = bpy.data.armatures.new("Crew")
    rig = bpy.data.objects.new("Crew", data)
    bpy.context.collection.objects.link(rig)
    bpy.context.view_layer.objects.active = rig
    rig.select_set(True)
    bpy.ops.object.mode_set(mode='EDIT')

    def bone(name, a, b, parent=None):
        joint = data.edit_bones.new(name)
        joint.head, joint.tail = a, b
        if parent:
            joint.parent = data.edit_bones[parent]

    bone('root', (0,0,0), (0,0,.2))
    bone('hips', (0,0,.62), (0,0,.77), 'root')
    bone('spine', (0,0,.77), (0,.035,1.12), 'hips')
    bone('head', (0,.035,1.12), (0,.09,1.53), 'spine')
    bone('tool', (0,-.29,1), (0,-.29,1.35), 'spine')
    for s, side in SIDES:
        hip, knee, ankle = (s*.137,0,.62), (s*.137,.026,.37), (s*.137,0,.12)
        shoulder, elbow, wrist = (s*.273,.02,1.025), (s*.347,.035,.795), (s*.35,.12,.60)
        bone('thigh'+side, hip, knee, 'hips')
        bone('shin'+side, knee, ankle, 'thigh'+side)
        bone('foot'+side, ankle, (s*.137,.18,.07), 'shin'+side)
        bone('arm'+side, shoulder, elbow, 'spine')
        bone('forearm'+side, elbow, wrist, 'arm'+side)
        bone('hand'+side, wrist, (s*.35,.15,.51), 'forearm'+side)
    bpy.ops.object.mode_set(mode='OBJECT')
    return rig


def animate(rig, body):
    scene = bpy.context.scene
    scene.render.fps = 24
    scene.frame_start, scene.frame_end = 0, max(CLIPS.values())
    anim = rig.animation_data_create()
    for clip, length in CLIPS.items():
        action = bpy.data.actions.new(clip)
        anim.action = action
        for frame in range(length+1):
            scene.frame_set(frame)
            t = frame / length
            phase = 2*pi*t
            wave, beat = sin(phase), (1-cos(phase))/2

            # Express rotations in rest-world axes about each joint.
            def pose(name, x=0, y=0, z=0, offset=(0,0,0), rotation=None):
                p = rig.pose.bones[name]
                basis = p.bone.matrix_local.to_3x3()
                rot = rotation if rotation is not None else Euler(tuple(map(radians, (x,y,z))), 'YXZ').to_matrix()
                p.rotation_quaternion = (basis.transposed() @ rot @ basis).to_quaternion()
                p.location = basis.transposed() @ Vector(offset)
                for key in ('location','rotation_quaternion'):
                    p.keyframe_insert(key, frame=frame, group=name)

            moving = clip in ('walk','carry')
            fall = min(1,t*1.32)**2
            # Prone rest keeps the equipment on the upper side.
            prone = 1 if clip == 'sleep' else fall if clip == 'downed' else 0
            angle = prone*pi/2
            lift = .34*sin(angle)
            pose('root', -90*prone, offset=(0,-.80*sin(angle),lift))
            bob = .032*wave**2 if moving else .009*beat
            pose('hips', offset=(0,0,bob))
            swing = beat**2
            lean = {'dig':-48*swing, 'build':-9-8*beat, 'idle':2*wave,
                    'walk':-5, 'carry':5, 'sleep':-1.5*wave}.get(clip,0)
            pose('spine', lean, 3*wave if moving else 0)
            pose('head', -lean*.5, 0, 74*prone + (9*wave if clip=='idle' else 0))
            for s, side in SIDES:
                stride = s*wave if moving else 0
                bend = max(0,s*cos(phase))*37 if moving else 0
                pose('thigh'+side, 30*stride+bend*.48, -s*6*prone)
                pose('shin'+side, -bend)
                pose('foot'+side, -30*stride+bend*.52-48*prone)
                arm, elbow, inward = -24*stride, 6, 0
                if clip == 'carry':
                    arm, elbow, inward = 30, 49, 14
                elif clip == 'dig':
                    arm, elbow, inward = 74-30*swing, 4, 29
                elif clip == 'build':
                    arm, elbow, inward = 48+s*21*wave, 30+s*17*wave, 18
                elif prone:
                    arm, inward = 24*prone, -34*prone
                pose('arm'+side, arm, s*inward, 0)
                pose('forearm'+side, elbow)
                pose('hand'+side)
            if clip == 'dig':
                # Rotate the stowed diagonal shaft across the palms.
                bpy.context.view_layer.update()
                palms = [rig.pose.bones['hand'+side] for _, side in SIDES]
                grip = sum(((p.head+p.tail)*.5 for p in palms), Vector())*.5
                spine = rig.pose.bones['spine']
                local = spine.bone.matrix_local @ spine.matrix.inverted() @ grip
                tilt = Matrix.Rotation(radians(100-52*swing),3,'X')
                pose('tool', offset=local-rig.data.bones['tool'].head_local,
                     rotation=tilt @ Matrix.Rotation(radians(57),3,'Y'))
            else:
                pose('tool')
            # Keep the support foot or prone silhouette on the floor.
            bpy.context.view_layer.update()
            evaluated = body.evaluated_get(bpy.context.evaluated_depsgraph_get())
            floor = min(v.co.z for v in evaluated.data.vertices)
            pose('root', -90*prone, offset=(0,-.80*sin(angle),lift-floor))
        anim.action = None
