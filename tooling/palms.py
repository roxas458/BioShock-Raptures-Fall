"""Pose the CC0 MakeHuman base mesh at the wrist and finger joints.
python3 tooling/palms.py path/to/base.obj && godot --headless -s tooling/palms.gd
"""
import sys, json
from pathlib import Path
import numpy as np

v = [(0,0,0)]
faces, groups = [], {}
for line in open(sys.argv[1]):
    a = line.split()
    if not a: continue
    if a[0]=='v': v.append([float(x) for x in a[1:4]])
    if a[0]=='g': group = a[1]
    if a[0]=='f':
        ix = [int(i.split('/')[0]) for i in a[1:]]
        if group=='body': faces.append(ix)
        else: groups.setdefault(group,set()).update(ix)
v = np.array(v)
def joint(name):
    return v[list(groups["joint-l-"+name])].mean(0)

def unit(x):
    return x / np.maximum(1e-8,np.linalg.norm(x,axis=-1,keepdims=True))

w = joint("hand")
joints = np.array([[joint(f"finger-{f}-{k}") for k in range(1,5)] for f in range(1,6)])
y = unit(joints[2,0]-w)
z = unit(np.cross(joints[1,0]-joints[-1,0],y))
x = unit(np.cross(y,z))
basis = np.array([x,y,z]).T
bones = (joints-w)@basis
faces = [q for q in faces if np.min(v[q,0])>3.1 and np.min(v[q,2])>.42]
inds = np.unique(sum(faces,[]))
p = (v[inds]-w)@basis
idx = {point:i for i,point in enumerate(inds)}
# The source is counter-clockwise. Godot uses clockwise front faces.
tri = np.array([[idx[q[0]],idx[q[j+1]],idx[q[j]]] for q in faces for j in range(1,len(q)-1)])
def normals(pos, triangles):
    result = np.zeros_like(pos)
    a,b,c = pos[triangles].transpose((1,0,2))
    for j in range(3): np.add.at(result,triangles[:,j],np.cross(c-a,b-a))
    return unit(result)

def ease(x):
    t = np.clip(x,0,1)
    return t*t*(3-2*t)

distances = []
for finger in bones:
    spans = []
    for a,b in zip(finger,finger[1:]):
        d = unit(b-a)
        s = np.clip((p-a)@d,0,np.linalg.norm(b-a))
        spans.append(np.linalg.norm(p-a-s[:,None]*d,axis=1))
    distances.append(np.min(spans,axis=0))
weights = np.exp(-np.array(distances)**2/.0036)
weights /= np.maximum(1e-14,np.sum(weights,axis=0))
# Avoid a seam between the thumb and palm and reduce the spread of fingers in a fist.
def pose(grip, relax=0.):
    q = p.copy()
    for i, centers in enumerate(bones):
        a,b,c,end = centers
        u = p.copy()
        for k in (2,1,0):
            joint = centers[k]
            d = unit(centers[k+1]-joint)
            dist = (p-joint)@d
            influence = ease((dist+.115)/.23)
            if i==0:
                # The thumb opposes the curled fingers.
                axis = unit(np.array([.14,-.94,.27]))
                angle = ([.87,.36,.19] if grip else [-.08,-.29,-.46])[k]
            else:
                axis = unit(np.array([1.,-.06*(2-i),0.]))
                angle = (([.27,.99,.67] if i==1 else [.8,1.26,.71]) if grip else
                         [.09+.14*(i-1),.87+.05*i,.74])[k] * (1.-.84*relax)
            angle = -angle*influence[:,None]
            rel = u-joint
            u = joint+np.cos(angle)*rel+np.sin(angle)*np.cross(axis,rel)+(1-np.cos(angle))*(rel@axis)[:,None]*axis
        q += (u-p)*weights[i,:,None]
    # Straighten the forearm to run into the camera frustum rather than across it.
    X,Y,Z = q.T
    arm = np.maximum(0,-Y)
    if grip:
        # Wrap around the forward edge of the grip. Correct the pose at each
        # phalanx with continuous weights, including across interdigital webs.
        raw = np.stack((.051+.159*Z+.094*arm, -.042+.177*X-.105*arm-.024*np.maximum(0,(.72-Y)),
                        .122-.174*Y-.039*X),axis=-1)
        targets = np.array([
            [[ .023,-.026, .082],[-.028,-.013, .065],[-.054,-.004, .011],[-.055,-.017,-.037]],
            [[ .056, .004,-.055],[ .033, .009,-.092],[ .003, .005,-.103],[-.027, .003,-.079]],
            [[ .051,-.043,-.043],[ .005,-.048,-.061],[-.044,-.046,-.037],[-.051,-.042, .006]],
            [[ .053,-.075,-.029],[ .006,-.079,-.048],[-.039,-.079,-.024],[-.048,-.077, .018]],
            [[ .048,-.105,-.006],[ .006,-.113,-.035],[-.030,-.113,-.009],[-.046,-.110, .019]]])
        delta = np.zeros_like(raw)
        for i,f in enumerate(bones):
            d = np.linalg.norm(p[:,None]-f[None],axis=-1)
            w = np.exp(-d**2/.021)
            move = targets[i]-np.array([raw[np.argsort(col)[:17]].mean(0) for col in d.T])
            w = w/np.maximum(np.sum(w,axis=1,keepdims=True),1e-8)
            delta += (weights[i]*ease((p[:,1]-.1)/.32))[:,None]*(w@move)
        return raw+delta
    return np.stack((X-.19*arm,Y,Z+.47*arm),axis=-1)

def support(pinching):
    """Left wrist and finger pads relative to the forend or loose cartridge."""
    x, y, z = pose(False).T
    arm = np.maximum(0., -y)
    # Keep a generous cuff outside the wrist when the arm swings past the lens.
    cuff = 1. + .17*ease((arm-.19)/.06)
    X, Z = (x+.19*arm)*cuff, (z-.47*arm)*cuff
    raw = np.stack((-.094+.143*np.maximum(y,0)-.071*X-.22*arm,
                    -.072-.179*Z-.217*arm, .091-.097*np.maximum(y,0)-.157*X+.205*arm),axis=-1)
    targets = np.array([
        [[-.076,-.049,.030],[-.077,-.012,-.011],[-.074,.020,-.061],[-.063,.043,-.092]],
        [[.013,-.070,-.060],[.054,-.038,-.062],[.072,.002,-.059],[.056,.042,-.056]],
        [[.016,-.070,-.024],[.063,-.038,-.024],[.075,.008,-.020],[.053,.052,-.020]],
        [[.018,-.070,.012],[.064,-.037,.013],[.073,.003,.018],[.053,.042,.021]],
        [[.018,-.070,.047],[.056,-.042,.051],[.069,-.012,.055],[.063,.023,.059]]])
    if pinching:
        targets = np.array([
            [[-.074,-.047,.047],[-.061,-.026,.007],[-.037,-.004,-.009],[-.022,.013,.024]],
            [[.006,-.047,-.053],[.035,-.028,-.043],[.038,.002,-.039],[.021,.022,-.032]],
            [[.013,-.054,-.018],[.045,-.026,-.010],[.045,.007,-.001],[.025,.018,.009]],
            [[.012,-.054,.015],[.041,-.028,.027],[.038,.002,.034],[.018,.007,.036]],
            [[.007,-.054,.049],[.029,-.035,.059],[.024,-.009,.070],[.001,-.003,.069]]])
    delta = np.zeros_like(raw)
    for i, joints in enumerate(bones):
        d = np.linalg.norm(p[:,None]-joints[None],axis=-1)
        affinity = np.exp(-d**2/.021)
        source = np.array([raw[np.argsort(col)[:17]].mean(0) for col in d.T])
        affinity /= np.maximum(affinity.sum(1,keepdims=True),1e-10)
        delta += (weights[i]*ease((p[:,1]-.03)/.32))[:,None]*(affinity@(targets[i]-source))
    return raw+delta

normal = normals(p,tri)
dorsal = ease(normal[:,2]+.32)
nail = np.zeros(len(p))
for i,(a,b,c,end) in enumerate(bones):
    s = (p-c)@unit(end-c)
    top = normal[:,2] if i else normal[:,0]
    nail += weights[i]*ease((s-.044)/.025)*ease((top-.29)/.37)
creases = sum(np.exp(-(((p-c)@unit(b-a))/.023)**2)*weights[i] for i,(a,b,c,d) in enumerate(bones))
colour = np.stack((dorsal,nail,creases,np.ones(len(p))),axis=-1)
data = dict(uv=p[:,:2].ravel().tolist(), color=colour.ravel().tolist())
for name,grip,amount in [('grip',True,0),('charge',False,0),('release',False,1)]:
    pts = pose(grip,amount)
    indices = tri[:,::-1] if grip else tri
    data[name] = [pts.ravel().tolist(),normals(pts,indices).ravel().tolist(),indices.ravel().tolist()]
print(len(p),"vertices",len(tri),"triangles")
for name in ['support','feed']:
    pts = support(name=='feed')
    data[name] = [pts.ravel().tolist(),normals(pts,tri).ravel().tolist(),tri.ravel().tolist()]
Path("tooling/palms.json").write_text(json.dumps(data))
