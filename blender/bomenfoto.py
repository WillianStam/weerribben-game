# Maakt game/map/ver_bomen.bin van de acht foto's die bomenfoto.gd neemt: python blender/bomenfoto.py MAP_MET_FOTOS game/map/ver_bomen.bin
import sys,numpy as np
from PIL import Image
F=sys.argv[1]; out=np.zeros((512,1024,4),float)
for r in range(2):
    for c,(n,k) in enumerate((('alder',0),('alder',1),('willow',0),('willow',1))):
        a=np.asarray(Image.open(f'{F}/{n}_{r}{k}.png').convert('RGBA')).astype(float)/255
        lin=a[...,:3]**2.2; al=(a[...,3:]>.5).astype(float)
        s=lambda q:q.reshape(256,4,256,4,-1).mean((1,3))
        A=s(al); C=s(lin*al)/np.maximum(A,1e-6)
        # Colour runs on under the transparent part, or the edges get dark rims further away.
        have=A[...,0]>.02; C[~have]=0
        for _ in range(40):
            w=have.astype(float); acc=np.zeros_like(C); n_=np.zeros_like(w)
            for dy,dx in ((0,1),(0,-1),(1,0),(-1,0)):
                acc+=np.roll(C*w[...,None],(dy,dx),(0,1)); n_+=np.roll(w,(dy,dx),(0,1))
            new=~have&(n_>0); C[new]=acc[new]/n_[new][:,None]; have|=new
        mean=C[A[...,0]>.5].mean(0); C[~have]=mean
        # Thin twigs would vanish: in winter a little coverage counts for more.
        if r==1: A=np.clip(A*1.9,0,1)
        out[r*256:r*256+256,c*256:c*256+256,:3]=C**(1/2.2); out[r*256:r*256+256,c*256:c*256+256,3:]=A
im=Image.fromarray((out*255+.5).astype('uint8'),'RGBA'); im.save(sys.argv[2],'WEBP',quality=88,alpha_quality=80,method=6,exact=True)
import os; print(os.path.getsize(sys.argv[2]))
