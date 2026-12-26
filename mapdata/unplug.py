"""Takes away moored boats that close off a ditch: with them there, nobody gets through. Run after village.py, then build_nav.py again. python mapdata/unplug.py"""
import json, sys, numpy as np
from PIL import Image
from scipy import ndimage as nd
WIDE = 1.35    # half the width that has to stay free
for f in (('map','giethoorn') if len(sys.argv) < 2 else sys.argv[1:])*4:
    j=json.load(open(f'game/{f}/map.json',encoding='utf8'));v=json.load(open(f'game/{f}/village.json',encoding='utf8'))
    D=(np.array(Image.open(f'game/{f}/tiles.bin').convert('RGBA')).astype(float)[...,0]-128)/8
    B=v['blocks']; A=np.array([(b[0],b[1]) for b in B]); S=.5; R=14; out=[]
    g=np.arange(-R,R+.1,S); gx,gz=np.meshgrid(g,g)
    def bd(b,x,z):
        x=x-b[0];z=z-b[1];u=(np.sin(b[2]),np.cos(b[2]));p=abs(x*u[0]+z*u[1])-b[4]/2;q=abs(x*u[1]-z*u[0])-b[3]/2
        return -(np.hypot(np.maximum(p,0),np.maximum(q,0))+np.minimum(np.maximum(p,q),0))
    ring=np.zeros(gx.shape,bool);ring[0]=ring[-1]=ring[:,0]=ring[:,-1]=True
    for i,b in enumerate(B):
        if b[3]!=1.9 or b[4]!=5.4: continue
        x,z=gx+b[0],gz+b[1]
        w=nd.map_coordinates(D,[(z+650)/2-.5,(x+950)/2-.5],order=1,mode='nearest')
        free=w<-WIDE; L,n=nd.label(free)
        near=np.where(np.hypot(*(A-A[i]).T)<R+8)[0]; m=w.copy()
        for k in near: m=np.maximum(m,bd(B[k],x,z)-0)
        L2,_=nd.label(m<-WIDE); a=set(L[ring])-{0}; 
        for c in a:
            parts=set(L2[ring&(L==c)])-{0}; big=[q for q in parts if (L2==q).sum()>60]
            if len(big)>1:
                m2=w.copy()
                for k in near:
                    if k!=i: m2=np.maximum(m2,bd(B[k],x,z))
                L3,_=nd.label(m2<-WIDE); parts3={q for q in set(L3[ring&(L==c)])-{0} if (L3==q).sum()>60}
                if len(parts3)<len(big): out.append((i,round(b[0]),round(b[1]),[round(q,1) if not isinstance(q,str) else q for q in b[2:]])); break
    # Out of every knot take one boat at a time: the next round looks again.
    gone=[]
    for o in out:
        if all(np.hypot(B[o[0]][0]-B[k][0],B[o[0]][1]-B[k][1])>9 for k in gone): gone.append(o[0])
    bad={tuple(B[k][:3]) for k in gone}
    v['blocks']=[b for b in B if tuple(b[:3]) not in bad]; v['moored']=[q for q in v['moored'] if tuple(q[:3]) not in bad]
    json.dump(v,open(f'game/{f}/village.json','w'),separators=(',',':'))
    print(f,'bootjes weg:',len(gone),'over:',len(v['moored']))
