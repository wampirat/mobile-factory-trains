# Contact sheet of the base game's fluid windows and smoke
from PIL import Image
B="D:/SteamLibrary/steamapps/common/Factorio/data/base/graphics/entity/"
s=Image.new("RGBA",(1500,900),(124,106,78,255)); x=0
for d in("north","east","south","west"):
    b=Image.open(B+f"chemical-plant/chemical-plant-{d}-base.png").convert("RGBA"); b=b.crop((0,0,min(b.width,300),min(b.height,330)))
    s.alpha_composite(b,(x,0)); 
    for k,n in enumerate(("liquid","foam")):
        l=Image.open(B+f"chemical-plant/chemical-plant-{n}-{d}.png").convert("RGBA").crop((0,0,150,90)); s.alpha_composite(l,(x,340+k*100))
    x+=300
r=Image.open(B+"oil-refinery/south/oil-refinery-south.png").convert("RGBA"); r.thumbnail((400,340)); s.alpha_composite(r,(0,550))
for i,f in enumerate(("chemical-plant/chemical-plant-smoke-outer.png","chemical-plant/chemical-plant-smoke-inner.png","oil-refinery/south/oil-refinery-smoke-south.png","oil-refinery/oil-refinery-fire-smoke.png")):
    im=Image.open(B+f).convert("RGBA"); print(f,im.size); s.alpha_composite(im.crop((0,0,250,300)),(420+i*260,560))
s.convert("RGB").save("fluid-wagons-work/frames/look.png")
