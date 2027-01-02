"""Simge tablosu: Microsoft Fluent Emoji (MIT), npm paketi @lobehub/fluent-emoji-3d 1.1.0.
Kullanım: python3 tools/make_ikon.py <paket>/assets models/ikon.png ; yazdığı adlar scripts/ikon.gd içindeki sırayla aynıdır."""
import sys
from PIL import Image
L="""ilan 1f697
satis 1f91d
mesaj 1f4ac
defter 1f4d2
garaj 1f3e0
galeri 1f3ec
harita 1f5fa
banka 1f3db
yol 1f4c8
alet 1f9f0
bayrak 1f3c1
ayar 2699
fiyat 1f3f7
giysi 1f455
dunya 1f30d
kitap 1f5dd
dag 1f3d4
ruhsat 1faaa
terazi 2696
posta 1f4e7
gorev 1f3af
magaza 1f48e
yildiz 2b50
kalp 2764
h_acik 2600
h_parcali 26c5
h_bulut 2601
h_yagmur 1f327
h_saganak 26c8
h_kar 1f328
h_tipi 2744
h_sis 1f32b
parts 1f529
mechanic 1f527
expert 1f50d
scrap 267b
depot 1f4e6
cami 1f54c
kilise 26ea
kuafor 1f487
kafe 2615
karakol 26d1
yuva 1f3e1
dugun 1f48d
market 1f6d2
yayla 1f411
lunapark 1f3a1
zincirci 26d3
istasyon 26fd
yikama 1f9fd
igne 1f6a9
araba 1f699
unlem 2757
sahil 1f3d6
saat 1f570
plaza 1f3e2
okul 1f3eb
hastane 1f3e5
liman 2693
stadyum 1f3df
villa 1f3d8
fener 1f4a1
top 26bd
sehir 1f3d9
yaris 1f3ce
hediye 1f381
kilit 1f512
kupa 1f3c6
sure 23f1
park 1f333
taksi 1f695""".split("\n")
import os
d=sys.argv[1]; C=8; N=128
L=[x.split() for x in L]
at=Image.new("RGBA",(C*N,-(-len(L)//C)*N))
names=[]
for i,(n,u) in enumerate(L):
    f=None
    for k in (u,u+"-fe0f"):
        for e in (".webp",".png"):
            if os.path.exists(f"{d}/{k}{e}"): f=f or f"{d}/{k}{e}"
    if not f: print("yok",n,u); names.append(n); continue
    im=Image.open(f).convert("RGBA"); im=im.crop(im.getbbox()); im.thumbnail((N-8,N-8),Image.LANCZOS)
    at.alpha_composite(im,(i%C*N+(N-im.width)//2,i//C*N+(N-im.height)//2)); names.append(n)
at.save(sys.argv[2]); print(len(L),at.size," ".join(names))
