import json,os,collections
from PIL import Image,ImageDraw
H=os.path.dirname(os.path.abspath(__file__)); X0,Y0,X1,Y1=198800,518700,202800,522300; S=0.4
L=lambda n: json.load(open(os.path.join(H,"raw",n+".json")))
im=Image.new("RGB",(int((X1-X0)*S),int((Y1-Y0)*S)),(205,215,170)); d=ImageDraw.Draw(im)
q=lambda p:((p[0]-X0)*S,(Y1-p[1])*S)
def polys(f):
    g=f["geometry"]; return [g["coordinates"]] if g["type"]=="Polygon" else g["coordinates"] if g["type"]=="MultiPolygon" else []
def fill(fs,col,hole=None):
    for f in fs:
        for p in polys(f):
            d.polygon([q(c) for c in p[0]],fill=col)
            for h in p[1:]:
                if hole: d.polygon([q(c) for c in h],fill=hole)
ter=L("terrein_vlak"); K=[k for k in ter[0]["properties"] if "typelandgebruik" in k.lower() or k=="type_landgebruik"]
print("terrein",K,collections.Counter(f["properties"].get(K[0]) for f in ter) if K else ter[0]["properties"])
col={"bos":(120,160,90),"riet":(200,180,90)}
for f in ter:
    t=str(f["properties"].get(K[0])).lower() if K else ""
    c=(205,185,95) if "riet" in t else (115,160,90) if "bos" in t else None
    if c: fill([f],c)
fill(L("waterdeel_vlak"),(90,150,200),(205,215,170)); fill(L("wegdeel_vlak"),(90,90,90)); fill(L("bgt_overbruggingsdeel"),(230,40,200)); fill(L("gebouw_vlak"),(190,50,40))
for x in range(X0,X1,500):
    for y in range(Y0,Y1,500):
        a=q((x,y)); d.line([a[0]-4,a[1],a[0]+4,a[1]],fill=(0,0,0)); d.line([a[0],a[1]-4,a[0],a[1]+4],fill=(0,0,0)); d.text((a[0]+3,a[1]+2),f"{x-200000},{y-520000}",fill=(0,0,0))
im.save(os.path.join(H,"raw","overview.png"))
w=L("waterdeel_vlak"); print(collections.Counter((f["properties"].get("typewater"),f["properties"].get("breedteklasse"),f["properties"].get("hoofdafwatering")) for f in w)); print(sorted({str(f["properties"].get(k)) for f in w for k in f["properties"] if "naam" in k.lower()}))
wg=L("wegdeel_hartlijn"); print(sorted({str(f["properties"].get(k)) for f in wg for k in f["properties"] if "naam" in k.lower()})[:60])
