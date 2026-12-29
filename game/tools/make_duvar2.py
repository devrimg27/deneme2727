"""İkinci duvar resmi: siyah zeminli kaynaktan (oyunun sahibinin verdiği resim) dış zemini atar.
python -I tools/make_duvar2.py kaynak  ->  models/sehir/duvar2.png"""
import sys, numpy as np
from PIL import Image, ImageDraw, ImageFilter
a=np.asarray(Image.open(sys.argv[1]).convert('RGB')).astype('f4'); mx=a.max(-1)
b=Image.fromarray(np.asarray(Image.fromarray(np.clip(mx*12,0,255).astype('u1')).filter(ImageFilter.GaussianBlur(1))))
m=Image.fromarray(((np.asarray(b)>70)*255).astype('u1')).filter(ImageFilter.MaxFilter(5)).filter(ImageFilter.MinFilter(5))
W,H=m.size; p=Image.new('L',(W+2,H+2),0); p.paste(m,(1,1)); ImageDraw.floodfill(p,(0,0),128)
fg=(np.asarray(p)[1:-1,1:-1]!=128)
al=np.asarray(Image.fromarray((fg*255).astype('u1')).filter(ImageFilter.MinFilter(3)).filter(ImageFilter.GaussianBlur(1)),'f4')
o=Image.fromarray(np.dstack([a,al]).astype('u1'),'RGBA').crop((290,0,910,630)); o.resize((768,768),Image.LANCZOS).save('models/sehir/duvar2.png',optimize=True)
