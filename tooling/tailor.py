"""Build the uniform, street clothes and evening dress on a shared skeleton. Input is MakeHuman CC0 hm08 base.obj.
Run python3 tooling/tailor.py /path/to/base.obj then godot --headless -s tooling/pack.gd
No MakeHuman runtime or add-on is required."""
import json,sys,math,copy
from collections import defaultdict
import numpy as np
from math import sin,cos,pi,exp
verts=[(0,0,0)]
faces=[]
for line in open(sys.argv[1]):
    a=line.split()
    if not a:continue
    if a[0]=='v':verts.append(list(map(float,a[1:])))
    if a[0]=='g':group=a[1]
    if a[0]=='f' and group=='body':faces.append([int(k.split('/')[0]) for k in a[1:]])
v=np.asarray(verts)
parts=defaultdict(lambda:[[],[],[],[],[],[]])
# Wound for Godot's clockwise convention. Smooth normals generated from shared indices.
def point(part,pos,bone,col=(1,1,1),uv=None):
    points,indices,weights,bones,colors,tex=parts[part]
    if isinstance(bone,int): bone=(bone,bone,1.)
    weights.extend([bone[2],1.-bone[2],0,0])
    bones.extend([bone[0],bone[1],0,0])
    if part in ('coat','pants','shirt','leather','band'):
        x,y,z=pos
        x*=.93
        if part in ('coat','shirt') and y>1.31:x*=1.-.068*min(1,(y-1.31)/.18)
        pos=x,y,z
    points.extend(pos)
    colors.extend([*col,1.])
    tex.extend(uv or (pos[0]*2,pos[1]*2))
    return len(points)//3-1
def face(part,ids):
    for i in range(1,len(ids)-1):parts[part][1].extend([ids[0],ids[i+1],ids[i]])
# Keep only the head and neck. Vary skin tones at the brow, mouth, beard and cheeks.
lookup={}
for f in faces:
    if min(v[f,1])<5.68 or max(abs(v[f,0]))>1.05:continue
    ids=[]
    for j in f:
        if j not in lookup:
            x,y,z=v[j]
            a=abs(x)
            eye=exp(-((a-.33)/.24)**2-((y-7.31)/.18)**2)*min(1,max(0,z))
            lip=exp(-((y-6.64)/.081)**2-(a/.235)**4)*max(0,min(1,(z-1.21)*5))
            jaw=exp(-((y-6.37)/.38)**2)*.24
            cheek=exp(-((y-7.02)/.23)**2-((a-.44)/.21)**2)
            base=1-eye*.62-jaw
            col=(base-lip*.18,base-lip*.53-cheek*.16,base-lip*.36-cheek*.1)
            # Fold the cropped shoulder seam into the collar.
            neck=max(0,min(1,(6.22-y)/.54))
            nx=np.clip(x,-.56,.56)*neck+x*(1-neck)
            nz=np.clip(z-.53,-.42,.51)*neck+(z-.53)*(1-neck)
            lookup[j]=point('face',(nx*.119,1.697+(y-7.28)*.108-.026*neck,-nz*.109-.018),(3,2,min(1,max(0,(y-5.8)/.57))),col)
        ids.append(lookup[j])
    face('face',ids[::-1])
def ring(group,bone,rows,x=0,n=28,wrinkle=.0):
    # Sections run from bottom to top. Textile gathers at the elbow and waist.
    prev=None
    for j,row in enumerate(rows):
        y,w,d,z,*shift=row
        ids=[]
        for i in range(n):
            angle=2*pi*i/n
            b=bone(y) if callable(bone) else bone
            factor=1+wrinkle*(.4*sin(angle*11+3*y)+.45*sin(5*angle-7*y)+.24*cos(7*angle+y*40))
            ids.append(point(group,(x+(shift[0] if shift else 0)+w*sin(angle)*factor,y+wrinkle*.061*cos(angle*3+13*y),z+d*cos(angle)*factor),b,uv=(i/n,y*1.6)))
        if prev is not None:
            for i in range(n):face(group,[prev[i-1],prev[i],ids[i],ids[i-1]])
        prev=ids
        if not j:face(group,ids[::-1])
    face(group,prev)
def mix(a,b,y,c,d):return (a,b,max(0,min(1,.5+(c-y)/d)))
def chest(y):return mix(0,1,y,1.12,.36)
ring('coat',chest,[(.849,.244,.191,.005),(.864,.244,.185,.005),(.94,.234,.18,.012),(1.01,.176,.141,.018),(1.07,.19,.156,.01),(1.085,.182,.148,.01),(1.16,.19,.148,.006),(1.26,.209,.154,0),(1.32,.224,.165,-.006),(1.39,.229,.152,-.007),(1.446,.222,.118,.004),(1.486,.148,.094,0),(1.51,.086,.084,0)],wrinkle=.032)
ring('leather',chest,[(1.003,.185,.153,.018),(1.011,.192,.16,.018),(1.075,.193,.162,.018),(1.082,.184,.152,.018)])
ring('shirt',1,[(1.471,.115,.105,-.003),(1.498,.097,.088,-.003),(1.524,.083,.086,-.007)])
tail=len(parts['coat'][0])//3

for side,leg,arm in [(-1,4,10),(1,7,13)]:
    x=.108*side
    ring('pants',lambda y:mix(leg+1,leg,y,.51,.22),[(.11,.073,.085,.012),(.191,.079,.094,.009),(.25,.084,.085,.009),(.27,.073,.078,.009),(.34,.083,.103,.015),(.424,.081,.087,.002),(.46,.081,.094,-.01),(.49,.08,.102,-.017),(.52,.079,.086,-.013),(.57,.094,.101,0),(.68,.1,.112,.002),(.751,.095,.113,.002),(.82,.096,.114,.004),(.94,.089,.111,.008)],x,wrinkle=.048)
    ring('leather',leg+2,[(.014,.082,.166,-.05),(.043,.085,.169,-.05),(.089,.083,.164,-.049),(.118,.076,.129,-.018),(.167,.081,.106,.017),(.262,.089,.1,.01),(.28,.093,.104,.01),(.293,.087,.097,.01)],x)
    x=.261*side
    ring('coat',lambda y:mix(arm+1,arm,y,1.106,.12),[(.796,.066,.063,-.015),(.822,.068,.071,-.014),(.94,.069,.076,-.01),(1.,.075,.085,0),(1.07,.071,.074,.01),(1.09,.076,.086,.012),(1.115,.073,.078,.012),(1.15,.079,.086,.01),(1.26,.086,.099,0),(1.36,.091,.102,0),(1.402,.096,.105,0,-.015*side),(1.467,.075,.081,0,-.036*side),(1.477,.051,.056,0,-.057*side)],x,wrinkle=.036)
    ring('band',arm,[(1.185,.089,.099,0),(1.274,.095,.105,0)],x)
    ring('leather',arm+1,[(.785,.067,.067,-.014),(.86,.074,.076,-.013)],x)
    ring('leather',arm+2,[(.652,.031,.047,-.044),(.664,.037,.057,-.038),(.718,.05,.062,-.026),(.785,.043,.045,-.02),(.821,.046,.048,-.018)],x,18)
    for k in range(4):
        z=-.076+.026*k
        ring('leather',arm+2,[(.639+.005*k,.011,.01,z,-.022*side),(.651+.005*k,.024,.014,z,-.017*side),(.69,.027,.014,z,.012*side)],x,10)
    ring('leather',arm+2,[(.684,.015,.013,-.089),(.72,.023,.021,-.077),(.762,.019,.016,-.05)],x-.031*side,12)
# Deform only the torso cut of the shared pattern, never moving the wrists or knees.
def pattern(kind):
    suit=copy.deepcopy(parts)
    if kind=='watch':return suit
    suit.pop('band')
    for layer in ('coat','pants','face','shirt','leather'):
        data=suit[layer][0]
        for j in range(0,len(data),3):
            x,y,z=data[j:j+3]
            if layer=='coat' and j<3*tail:
                if y<1.005:
                    drop=max(0,(1.005-y)/.156)
                    x*=1+drop*(.27 if kind=='evening' else .14)
                    z*=1+drop*(.31 if kind=='evening' else .14)
                    y-=drop*(.386 if kind=='evening' else .187)
                if kind=='evening':
                    waist=exp(-((y-1.11)/.17)**2)
                    x*=1-.14*waist
                    z*=1-.1*waist
                    if z<0:z-=.024*exp(-((y-1.365)/.09)**2)
            elif layer=='coat' and kind=='evening':
                x=.242*np.sign(x)+(x-.242*np.sign(x))*.8
                z*=.84
            elif layer=='pants' and kind=='evening':
                x=.10*np.sign(x)+(x-.1*np.sign(x))*.775
                z*=.84
            elif layer=='face' and kind=='evening':
                x*=1-.107*exp(-((y-1.619)/.071)**2)
                if z<-.05:z*=.973
            elif layer=='leather' and 1.<y<1.1 and kind=='evening':
                x*=.91
                z*=.923
            data[j:j+3]=x,y,z
    return suit

def finish(suit):
  for group,part in suit.items():
    p,idx,w,b,c,uv=part
    points=np.array(p).reshape(-1,3)
    tri=np.array(idx).reshape(-1,3)
    norm=np.zeros_like(points)
    a,h,d=points[tri].transpose((1,0,2))
    fn=np.cross(d-a,h-a)
    for j in range(3):np.add.at(norm,tri[:,j],fn)
    norm/=np.maximum(1e-10,np.linalg.norm(norm,axis=1)[:,None])
    part.append(norm.flatten().tolist())
    print(group,len(points),len(tri))
  return suit
with open('tooling/suit.json','w') as stream:
    json.dump({k:finish(pattern(k)) for k in ('watch','street','evening')},stream)
