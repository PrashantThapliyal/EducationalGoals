# Copies only the pictures the chosen kit models use, at 512 px, and drops the normal and
# roughness maps, which the two-band look does not use. Usage: prepare.py <kit gltf folder> <walk asset folder>
import json,glob,os,sys
from PIL import Image
src,dst=sys.argv[1:3]
for f in glob.glob(glob.escape(dst)+'/*.gltf'):
    g=json.load(open(f))
    keep={}
    for m in g.get('materials',[]):
        m.pop('normalTexture',None);m.pop('occlusionTexture',None);m.pop('emissiveTexture',None)
        m.get('pbrMetallicRoughness',{}).pop('metallicRoughnessTexture',None)
        t=m.get('pbrMetallicRoughness',{}).get('baseColorTexture')
        if t: keep.setdefault(t['index'],len(keep)); t['index']=keep[t['index']]
    tex=g.get('textures',[]); images=[]
    g['textures']=[]
    for i in sorted(keep,key=keep.get):
        uri=g['images'][tex[i]['source']]['uri']; images.append({'uri':uri}); g['textures'].append({'source':len(images)-1})
        out=os.path.join(dst,uri)
        if not os.path.exists(out):
            im=Image.open(os.path.join(src,uri)); im.thumbnail((512,512),Image.LANCZOS); im.save(out)
    g['images']=images
    if not images: g.pop('images');g.pop('textures')
    json.dump(g,open(f,'w'))
