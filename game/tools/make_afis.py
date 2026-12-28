# Duvar afişleri ve sprey yazılar: 4x3 göz, 1024x1024, saydam. Hepsi uydurma; telefon numaraları gerçek değil.
from PIL import Image, ImageDraw, ImageFont, ImageFilter, ImageChops
import numpy as np, random, glob, os
SEHIR=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','models','sehir')
rnd=random.Random(4); np.random.seed(4)
F='/usr/share/fonts/'; B=F+'opentype/inter/Inter-ExtraBold.otf'; M=F+'opentype/inter/Inter-SemiBold.otf'; Z=F+'truetype/liberation/LiberationSerif-Bold.ttf'; C=F+'truetype/crosextra/Carlito-Bold.ttf'
K=2; W,H=256*K,341*K
def yaz(d,y,t,f,s,col,x=W//2,a='mm',mx=W-50):
    ft=ImageFont.truetype(f,s)
    while d.textlength(t,font=ft)>mx: s-=2; ft=ImageFont.truetype(f,s)
    d.text((x,y),t,font=ft,fill=col,anchor=a)
def kagit(c): i=Image.new('RGB',(W,H),c); return i,ImageDraw.Draw(i)
P=[]
i,d=kagit((22,24,60)); d.ellipse((90,60,422,392),fill=(236,120,40)); d.ellipse((140,110,372,342),fill=(250,190,70))
for k in range(9): d.rectangle((0,250+k*17,W,256+k*17),fill=(22,24,60))
yaz(d,440,'GRUP YAKAMOZ',B,60,(255,240,210)); yaz(d,505,'SAHİL KONSERİ',M,44,(250,190,70)); yaz(d,580,'14 HAZİRAN CUMARTESİ',C,38,(255,240,210)); yaz(d,625,'Saat 21.00  •  Giriş ücretsiz',C,30,(255,240,210)); P.append(i)
i,d=kagit((248,214,30)); d.rectangle((0,0,W,150),fill=(190,20,20)); yaz(d,75,'BÜYÜK MEZAT',B,70,'white')
yaz(d,215,'HER CUMA 20.00',B,52,(20,20,20)); d.rounded_rectangle((90,330,422,430),20,fill=(30,30,30)); d.polygon([(150,335),(195,275),(325,275),(375,335)],fill=(30,30,30)); d.polygon([(170,333),(205,288),(255,288),(255,333)],fill=(248,214,30)); d.polygon([(265,333),(265,288),(318,288),(352,333)],fill=(248,214,30))
for x in(165,347): d.ellipse((x-38,392,x+38,468),fill=(30,30,30)); d.ellipse((x-16,414,x+16,446),fill=(200,200,200))
yaz(d,530,'Araba • Motor • Parça',M,40,(20,20,20)); yaz(d,590,'Sanayi Mezat Deposu',M,38,(190,20,20)); yaz(d,640,'Kapora şart değil',C,28,(20,20,20)); P.append(i)
i,d=kagit((240,238,230)); yaz(d,90,'KİRALIK',B,96,(200,20,25)); yaz(d,190,'3+1 DAİRE',B,72,(20,20,20))
for k,t in enumerate(['Doğalgazlı, asansörlü','Çarşıya 5 dakika','Güney cephe','Sahibinden']): yaz(d,290+k*56,t,C,42,(40,40,40))
yaz(d,560,'0555 000 00 00',B,54,(20,30,120)); 
for x in range(0,W,64): d.line((x,600,x,H),fill=(120,120,120),width=2)
P.append(i)
i,d=kagit((244,243,238)); yaz(d,60,'KAYIP KEDİ',B,80,(20,20,20)); d.rectangle((90,120,422,430),fill=(120,125,120)); d.ellipse((175,205,337,360),fill=(60,58,56)); d.polygon([(185,250),(190,165),(245,215)],fill=(60,58,56)); d.polygon([(327,250),(322,165),(267,215)],fill=(60,58,56)); d.ellipse((160,335,352,520),fill=(60,58,56)); d.rectangle((90,431,422,525),fill=(244,243,238))
for x in(222,290): d.ellipse((x-15,262,x+15,290),fill=(190,190,60)); d.ellipse((x-5,263,x+5,289),fill=(0,0,0))
yaz(d,475,'Adı DUMAN, gri tekir',M,40,(20,20,20)); yaz(d,530,'Boynunda mavi tasma var',C,34,(40,40,40)); yaz(d,590,'Görenler Nazar Kuaför’e',C,34,(40,40,40)); yaz(d,632,'haber versin',C,34,(40,40,40)); P.append(i)
i,d=kagit((20,110,170)); yaz(d,90,'HALI',B,120,'white'); yaz(d,200,'YIKAMA',B,100,(255,225,60))
for k in range(60): x,y,r=rnd.uniform(0,W),rnd.uniform(280,470),rnd.uniform(6,40); d.ellipse((x-r,y-r,x+r,y+r),outline=(190,225,245),width=4)
yaz(d,530,'Kapıdan alır, kapıya bırakır',C,38,'white'); yaz(d,595,'Metrekaresi 40 TL',B,46,(255,225,60)); P.append(i)
i,d=kagit((238,230,205)); d.rectangle((18,18,W-18,H-18),outline=(120,20,20),width=8); yaz(d,100,'EVDEN EVE',Z,76,(120,20,20)); yaz(d,185,'NAKLİYAT',Z,84,(120,20,20)); d.rectangle((110,300,330,420),fill=(40,60,110)); d.polygon([(335,420),(335,330),(385,330),(415,372),(415,420)],fill=(40,60,110))
for x in(165,290,372): d.ellipse((x-24,400,x+24,448),fill=(25,25,25))
yaz(d,520,'Asansörlü • Sigortalı',M,40,(30,30,30)); yaz(d,590,'0555 000 00 00',B,50,(30,30,30)); P.append(i)
i,d=kagit((230,60,90)); yaz(d,110,'SEZON SONU',B,76,'white'); yaz(d,290,'%50',B,220,(255,235,80)); yaz(d,440,'İNDİRİM',B,90,'white'); yaz(d,560,'Lale Giyim, Çarşı Caddesi',C,38,'white'); P.append(i)
i,d=kagit((30,90,50)); yaz(d,90,'GÜREŞ ŞENLİĞİ',B,62,(250,240,200)); d.ellipse((120,170,392,442),fill=(230,190,80)); yaz(d,306,'48.',Z,170,(30,90,50)); yaz(d,500,'Yağlı güreş • Halk oyunları',C,38,(250,240,200)); yaz(d,560,'5 TEMMUZ PAZAR',B,46,(230,190,80)); yaz(d,620,'Stadyum',M,36,(250,240,200)); P.append(i)
def nz(s,sd=1): 
    a=np.random.rand(s,s); im=Image.fromarray((a*255).astype('u1')).resize((W,H),Image.BICUBIC); return np.asarray(im).astype('f')/255
sheet=Image.new('RGBA',(1024,1024),(0,0,0,0))
def koy(im,k):
    im=im.resize((256,341),Image.LANCZOS); sheet.paste(im,((k%4)*256,(k//4)*341))
for k,p in enumerate(P):
    a=np.asarray(p).astype('f')/255; age=nz(7)*.6+nz(40)*.4
    grey=a.mean(2,keepdims=True); a=a*.72+grey*.13+.1*np.array([1,.96,.84]); a*=(.72+.4*age)[...,None]   # güneşte solmuş
    for t in range(3): x=int(rnd.uniform(.1,.9)*W); a[:,x:x+3]*=.8; a[:,x+3:x+6]*=1.08      # kırışık
    y=int(H*.5); a[y:y+3]*=.82
    X,Y=np.meshgrid(np.linspace(0,1,W),np.linspace(0,1,H)); e=np.minimum(np.minimum(X,1-X),np.minimum(Y,1-Y)*1.3)
    tear=nz(9)*.5+nz(30)*.35+nz(90)*.15
    q=e*2.2+tear; al=(q>.34).astype('f'); corner=(X if k%2 else 1-X)+Y*.9; 
    if k in(1,4,6): al*= (corner+tear*.55<1.72)
    rim=np.clip((q-.34)/.05,0,1); 
    if k in(1,4,6): rim=np.minimum(rim,np.clip((1.72-corner-tear*.55)/.05,0,1))
    a=a*rim[...,None]+np.array([.72,.7,.64])*(1-rim[...,None])   # yırtık kenarda kâğıdın beyazı
    koy(Image.fromarray((np.dstack([np.clip(a,0,1),al])*255).astype('u1'),'RGBA'),k)
def sprey(satir,col,k,s=112):
    m=Image.new('L',(W,H),0); d=ImageDraw.Draw(m); f=glob.glob(F+'**/Purisa-BoldOblique.otf',recursive=True)+glob.glob(F+'**/Purisa*.otf',recursive=True)+[C]
    y=H/2-(len(satir)-1)*s*.62
    for t in satir:
        ss=s; ft=ImageFont.truetype(f[0],ss)
        while d.textlength(t,font=ft)>W-20: ss-=2; ft=ImageFont.truetype(f[0],ss)
        l=Image.new('L',(W,H),0); ImageDraw.Draw(l).text((W/2,y),t,font=ft,fill=255,anchor='mm',stroke_width=3); l=l.rotate(rnd.uniform(-4,4),resample=Image.BICUBIC); m=ImageChops.lighter(m,l); y+=s*1.3
    a=np.asarray(m.filter(ImageFilter.GaussianBlur(2.2))).astype('f')/255; h=np.asarray(m.filter(ImageFilter.GaussianBlur(16))).astype('f')/255
    drip=a.copy()
    for x in rnd.sample(range(60,W-60),9):
        c=np.where(a[:,x]>.6)[0]
        if len(c): y0=c[-1]; L=rnd.randint(30,110); drip[y0:y0+L,x-2:x+3]=np.maximum(drip[y0:y0+L,x-2:x+3],np.linspace(.9,.2,len(drip[y0:y0+L]))[:,None])
    al=np.clip(drip*1.05+h*.12*(np.random.rand(H,W)>.6),0,1)*(.75+.3*nz(60))
    im=np.dstack([np.ones((H,W,3))*np.array(col)/255,np.clip(al,0,1)]); koy(Image.fromarray((im*255).astype('u1'),'RGBA'),k)
sprey(['Seni','seviyorum','Zeynep'],(150,25,25),8); sprey(['ÇÖP','DÖKMEYİN'],(25,40,110),9,116); sprey(['MEMO','BURDAYDI'],(25,25,25),10); sprey(['SATILIK','ARSA →'],(170,30,25),11,120)
# saydam yerlerin rengi komşusundan gelsin
r=np.asarray(sheet).astype('f'); rgb=r[...,:3]*(r[...,3:]/255); al=r[...,3:]/255
bl=np.dstack([np.asarray(Image.fromarray(np.clip(rgb[...,i],0,255).astype('u1')).filter(ImageFilter.GaussianBlur(9))).astype('f') for i in range(3)]); ba=np.asarray(Image.fromarray((al[...,0]*255).astype('u1')).filter(ImageFilter.GaussianBlur(9))).astype('f')[...,None]/255
r[...,:3]=np.where(al>.02,r[...,:3],np.clip(bl/np.maximum(ba,.02),0,255)); Image.fromarray(r.astype('u1'),'RGBA').save(os.path.join(SEHIR,'afis.png'))
