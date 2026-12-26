# Sketch of the frosted vanilla vehicles: python vcomp.py <out.png> <level frames> <ramp frames>
import re, sys
from PIL import Image, ImageChops, ImageFilter, ImageMath
DATA='D:/SteamLibrary/steamapps/common/Factorio/data/'
def sprite(kind,layer,f,ramp):
    n=f'{kind}{"-sloped" if ramp else ""}{layer}'; d=f'{DATA}{"elevated-rails" if ramp else "base"}/graphics/entity/{kind}/{n}'
    t=open(d+'.lua').read(); num=lambda k:int(re.search(k+r'\s*=\s*(\d+)',t).group(1))
    w,h,cols=num('width'),num('height'),num('line_length'); per=cols*num('lines_per_file')
    sx,sy=[float(v) for v in re.search(r'by_pixel\(\s*([-\d.]+),\s*([-\d.]+)',t).groups()]
    i=Image.open(f'{d}-{f//per+1}.png').convert('RGBA'); k=f%per
    i=i.crop((k%cols*w,k//cols*h,k%cols*w+w,k//cols*h+h)); r=Image.new('RGBA',(560,640)); r.paste(i,(int(280+sx*2-w/2),int(360+sy*2-h/2))); return r
LAYERS={'locomotive':[''],'cargo-wagon':[''],'fluid-wagon':[''],'artillery-wagon':['-base','-cannon-base','-cannon-barrel']}
def vehicle(kind,f,ramp):
    r=Image.new('RGBA',(560,640))
    for l in LAYERS[kind]: r=Image.alpha_composite(r,sprite(kind,l,f,ramp))
    return r
def frost(van,under):
    """Only what lies on the sprite. The relief of the sprite shows through: what is darker than its surroundings stays darker in the snow."""
    grey=van.convert('RGB').convert('L'); solid=van.getchannel('A')
    lum=grey.point(lambda v:max(0,min(255,(v-10)*255//45)))
    soft=grey.filter(ImageFilter.GaussianBlur(5)); part=solid.filter(ImageFilter.GaussianBlur(5))
    relief=ImageMath.lambda_eval(lambda a:a['min'](a['max']((a['float'](a['g'])+14)/(a['float'](a['s'])*255/(a['float'](a['p'])+1)+14)*0.95,0.45),1.12),g=grey,s=soft,p=part)
    r,g,b,al=under.split(); ch=[ImageMath.lambda_eval(lambda a:a['convert'](a['min'](a['float'](a['c'])*a['r'],255),'L'),c=c,r=relief) for c in (r,g,b)]
    return Image.merge('RGBA',ch+[ImageChops.multiply(ImageChops.multiply(al,solid),lum)])
if __name__=='__main__':
    L=[(int(f),False) for f in sys.argv[2].split(',')]+[(int(f),True) for f in sys.argv[3].split(',')]
    out=Image.new('RGB',(480*len(L),880*4),(168,182,192))
    for r,k in enumerate(LAYERS):
        for c,(f,ramp) in enumerate(L):
            if f>127 and k[:5] in ("cargo","fluid"): f-=128
            v=vehicle(k,f,ramp); u=Image.frombytes('RGBA',(560,640),open(f'x/v/{k}{"/slope" if ramp else ""}/{f:03d}.under','rb').read())
            for q,i in enumerate((v,Image.alpha_composite(v,frost(v,u)))): i=i.crop((40,110,520,550)); out.paste(i,(c*480,(2*r+q)*440),i)
    out.save(sys.argv[1])
