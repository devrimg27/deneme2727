"""Her arabanın ön takımının tarifi (tools/make_kokpit.py okur). Yıl ve sınıf scripts/data.gd'deki modele uyar.
kesit: gövdenin biçimi. siper: gösterge yuvası. orta: orta sütunun sıraları, yukarıdan aşağı. petek: havalandırma. teker: direksiyon."""
IKI = [(90, .02, .013), (-90, .02, .013)]
DORT = [(75, .024, .016), (-75, .024, .016), (125, .024, .016), (-125, .024, .016)]
UC = [(90, .02, .016), (-90, .02, .016), (180, .02, .016)]
GENC = [(82, .030, .018), (-82, .030, .018), (180, .034, .02)]
ESKI = dict(kalin=.0105, tutma=0, dikis=False, tus=False)
CAR = {
 # 1974-88, hava soğutmalı: boyalı sac konsol, tek yuvarlak saat, krom radyo, iki kollu ince direksiyon
 "cekirge": dict(ad="Çekirge", kesit="ince", boyali=True, siper="tek", petek="yok", en=.2, orta=["radyo", "dugme"], orta_y=-.045, yatik=2, cikik=.006, karin=0, orta_renk="gece", orta_cerceve="krom", dugme_say=4, dugme_renk="krem", goz=(-.06, -.175), mandal="dugme", tutamak=-.03, tutamak_renk="krem", ad_y=-.155, kol_renk="krem", petek_renk="krom",
    teker=dict(ESKI, yari=.196, kol=IKI, gobek=(.036, .036, 1), kol_renk="krem", cember="krem", gobek_renk="krem", sus=None, korna=True, amblem=.022)),
 # 1978-88 büyük sedan: boydan boya ceviz, üç yuvarlak saat, krom petek, kocaman direksiyon
 "yoruk": dict(ad="Yörük 2.5", kesit="kutu", siper="genis", petek="kare", petek_renk="krom", petek_y=-.085, en=.25, orta=["petek", "radyo", "surgu", "dugme"], orta_renk="ahsap", dugme_say=5, seritler=[(-.066, -.112, "ahsap", .003), (-.062, -.0655, "krom", .004), (-.1125, -.116, "krom", .004)], goz=(-.125, -.205), mandal="dugme", ad_y=-.089, kol_renk="krom", ayak=True,
    teker=dict(ESKI, yari=.2, kalin=.0125, kol=DORT, gobek=(.05, .078, .55), sus=None, amblem=.024)),
 # 1984-94 mahalle arabası: ince konsol, siyah kadran, krom çerçeveli teyp, iki kollu direksiyon
 "serce": dict(ad="Serçem", kesit="kutu", siper="kutu", petek="kare", petek_renk="gece", petek_y=-.09, en=.21, orta=["petek", "radyo", "surgu"], orta_renk="gece", karin=0, yatik=3, cikik=.004, seritler=[(-.066, -.108, "ahsap", .002), (-.0625, -.0655, "krom", .003)], goz=(-.122, -.2), mandal="dugme", ad_y=-.087, ad_en=.12, kol_renk="krom",
    teker=dict(ESKI, yari=.194, kol=[(100, .018, .012), (-100, .018, .012)], gobek=(.04, .06, .6), sus="krom", amblem=.02)),
 # 1989-2000: gri plastik, köşeli, kasetli teyp, açık raf
 "toros": dict(ad="Toras", kesit="dik", siper="kutu", petek="kare", petek_renk="alt", petek_y=-.075, en=.21, orta=["petek", "surgu", "kaset", "goz"], orta_renk="alt", lcd="lcd_yesil", karin=0, yatik=3, cikik=.006, seritler=[(-.052, -.058, "gri", .003)], goz=(-.12, -.2), ad_y=-.085, ad_en=.11,
    teker=dict(ESKI, yari=.19, kalin=.012, kol=[(105, .034, .022), (-105, .034, .022)], gobek=(.045, .07, .5), sus=None, amblem=.02)),
 # 1988-2002: siyah köşeli büyük siper, ortada yan yana petek, sürgülü kalorifer, kırmızı çizgi
 "sahin": dict(ad="Şahan 1.6", kesit="kutu", siper="kutu", petek="kare", petek_renk="gece", petek_y=-.092, en=.24, orta=["petek", "dugme", "kaset", "surgu"], orta_renk="gece", dugme_say=5, lcd="lcd_turuncu", karin=.5, yatik=6, seritler=[(-.066, -.112, "gece", .0025), (-.1135, -.117, "kirmizi", .003)], goz=(-.125, -.205), ad_y=-.09, ad_en=.13, ayak=True,
    teker=dict(ESKI, yari=.19, kalin=.0125, kol=DORT, gobek=(.05, .072, .4), sus=None, amblem=.02)),
 # 1995-2004 küçük hatchback: yuvarlak gri plastik, üç düğmeli klima, yeşil teyp
 "poyraz": dict(ad="Poyraz 1.4", kesit="yumusak", siper="yay", petek="kare", petek_renk="gri", en=.23, orta=["petek", "teyp", "klima3", "goz"], orta_renk="gri", lcd="lcd_yesil", seritler=[], goz=(-.1, -.215), ad_y=-.082, ad_en=.12, renk={"alt": "gri"},
    teker=dict(kalin=.0135, dikis=False, tus=False, kol=[(80, .03, .018), (-80, .03, .018), (150, .02, .014), (-150, .02, .014)], gobek=(.062, .075, .55), sus=None, tutma=.1)),
 # 2004-14 şehir arabası: yuvarlak petekler, gövde renginde şerit, neşeli
 "fistik": dict(ad="Fıstık", kesit="yumusak", siper="tek", petek="yuvar", petek_renk="krem", en=.2, orta=["petek_yuvar", "teyp", "klima3"], orta_petek=2, orta_renk="krem", orta_cerceve="gri", lcd="lcd_turuncu", dugme_renk="gri", seritler=[(-.078, -.118, "boya", .003, "boya")], goz=(-.13, -.215), ad_y=-.098, ad_en=.1, renk={"alt": "gri"},
    teker=dict(yari=.182, kalin=.014, dikis=False, tus=False, kol=GENC, gobek=(.055, .055, 1), sus="krem", tutma=.1)),
 # 2006-16 aile hatchback'i: gümüş orta sütun, mavi ekran, dik petek
 "ruzgar": dict(ad="Rüzgâr", kesit="yumusak", siper="ikiz", petek="kare", en=.235, orta=["petek", "lcd", "dugme", "klima3"], orta_renk="gumus", orta_cerceve="ust", lcd="lcd_mavi", seritler=[(-.074, -.090, "gumus")], goz=(-.115, -.215), ad_y=-.104, ad_en=.1, ayak=True,
    teker=dict(dikis=False, kol=GENC, gobek=(.055, .062, .7))),
 # 2000-12 steyşın: iki renk bej, açık ahşap, küçük harita ekranı
 "yayla": dict(ad="Yayla SW", kesit="yumusak", siper="kemer", petek="kare", petek_renk="gumus", en=.25, orta=["petek", "harita", "dugme", "klimalcd"], ekran=.72, orta_renk="acikahsap", klima="klima", seritler=[(-.076, -.108, "acikahsap", .003), (-.073, -.0755, "gumus", .004)], goz=(-.118, -.215), goz_renk="bej", ad_y=-.092, renk={"alt": "bej"}, ayak=True, dikis=True,
    teker=dict(kol=[(85, .028, .018), (-85, .028, .018), (150, .018, .013), (-150, .018, .013)], gobek=(.06, .07, .6), sus="acikahsap")),
 # 2000-12 orta sınıf sedan: piyano siyahı, turuncu ışık, çift bölgeli klima
 "karayel": dict(ad="Karayel", kesit="raf", siper="kemer", petek="ince", petek_y=-.082, en=.245, orta=["petek_ince", "lcd", "dugme", "klimalcd", "dugme"], orta_renk="piyano", lcd="lcd_turuncu", klima="klima_k", seritler=[(-.112, -.122, "gumus", .003)], goz=(-.128, -.225), ad_y=-.082, ad_en=.12, ayak=True,
    teker=dict(kol=DORT, gobek=(.055, .07, .6), sus="gumus", dikis=False)),
 # 1996-2010 arazi: dik düz konsol, tutamak, eğimölçer, iri düğme
 "keci": dict(ad="Keçi 4x4", kesit="dik", siper="kutu", petek="yuvar", petek_renk="gece", petek_y=-.08, en=.23, orta=["saatler", "petek", "kaset", "klima3"], saatler=["egim", "g_yag", "g_amper"], orta_renk="alt", lcd="lcd_yesil", karin=0, yatik=2, cikik=.008, tutamak=-.075, goz=(-.125, -.215), ad_y=-.112, ad_en=.12,
    teker=dict(ESKI, yari=.198, kalin=.0135, kol=UC, gobek=(.045, .05, .7), sus="gumus")),
 # 2004-16 V8 kamyonet: geniş, iri petek, kocaman düğme, gümüş çerçeve
 "bozkir": dict(ad="Bozkır V8", kesit="dik", siper="genis", petek="yuvar", petek_y=-.082, en=.29, orta=["petek_yuvar", "teyp", "klima3", "dortlu"], orta_petek=3, orta_renk="gumus", orta_cerceve="alt", lcd="lcd_turuncu", seritler=[(-.05, -.056, "gumus", .003)], goz=(-.125, -.235), ad_y=-.085, renk={"alt": "gri"}, ayak=True, karin=1,
    teker=dict(yari=.198, kalin=.0165, kol=DORT, gobek=(.062, .078, .5), sus="gumus", dikis=False)),
 # 1979-85 coupe: sürücüye dönük, üç ek saat, delikli üç kollu metal direksiyon
 "firtina": dict(ad="Fırtına GT", kesit="kutu", siper="ikiz", petek="kare", petek_renk="gece", petek_y=-.09, en=.235, orta=["saatler", "petek", "radyo", "surgu"], orta_renk="gece", don=-.14, cikik=.022, saatler=["g_yag", "g_hararet", "g_amper"], seritler=[(-.068, -.108, "gumus", .002), (-.1095, -.113, "gece", .003)], goz=(-.124, -.205), mandal="dugme", ad_y=-.088, ayak=True, kol_renk="krom",
    teker=dict(ESKI, yari=.18, kalin=.0145, kol=UC, delik=3, gobek=(.03, .03, 1), kol_renk="gumus", sus=None, amblem=.022, cember="deri")),
 # 1986-94 turbo: kama gibi, sürücüye dönük, turuncu ekran, turbo saati
 "atmaca": dict(ad="Atmaca Turbo", kesit="pist", siper="kutu", petek="kare", petek_renk="gece", petek_y=-.105, en=.235, orta=["petek", "lcd", "dugme", "saatler", "surgu"], don=-.2, cikik=.03, orta_renk="gece", lcd="lcd_turuncu", saatler=["g_turbo", "g_yag", "g_hararet"], seritler=[(-.098, -.103, "kirmizi", .002)], goz=(-.112, -.2), ad_y=-.128, ad_en=.13, ayak=True,
    teker=dict(yari=.182, kalin=.0155, kol=UC, gobek=(.045, .055, .5), sus=None, tus=False, dikis=False, tutma=.15)),
 # 2009-16 sıcak hatchback: altı düz direksiyon, kırmızı dikiş, üstte üç yuvarlak petek
 "lodos": dict(ad="Lodos RS", kesit="yumusak", siper="ikiz", petek="yuvar", petek_renk="kirmizi", en=.245, orta=["petek_yuvar", "harita", "klima3"], orta_petek=3, ekran=.8, orta_renk="karbon", seritler=[(-.078, -.112, "karbon", .003), (-.1135, -.117, "kirmizi", .0035)], goz=(-.125, -.215), ad_y=-.096, ad_en=.12, dikis=True, renk={"dikis": "kirmizi"}, ayak=True,
    teker=dict(duz=True, kalin=.0175, kol=GENC, gobek=(.05, .056, .8), sus="gumus", isaret="kirmizi", vites="gumus")),
 # 2005-16 minivan: yüksek raflı konsol, konsoldan çıkan vites yuvası
 "kafile": dict(ad="Kafile 8+1", kesit="raf", siper="kemer", petek="kare", petek_renk="gri", petek_y=-.082, en=.25, orta=["petek", "teyp", "klima3", "dugme", "goz"], orta_renk="gri", lcd="lcd_mavi", seritler=[], goz=(-.128, -.235), ad_y=-.142, ad_en=.13, renk={"alt": "gri"}, ayak=True, karin=1,
    teker=dict(yari=.194, kol=GENC, gobek=(.06, .066, .6), sus=None, tus=False, dikis=False)),
 # 2006-17 servis minibüsü: dik kamyon konsolu, bol raf, kasetçalar yerine geniş teyp, saat
 "minibus": dict(ad="Kafile 16+1", kesit="dik", siper="yay", petek="yuvar", petek_renk="gece", petek_y=-.078, en=.27, orta=["petek_yuvar", "dortlu", "teyp", "klima3", "goz"], orta_petek=2, orta_renk="alt", lcd="lcd_kirmizi", seritler=[(-.12, -.128, "gri", .006)], goz=(-.14, -.24), ad_y=-.085, ad_en=.14, karin=1,
    teker=dict(ESKI, yari=.204, kalin=.0145, kol=[(95, .03, .018), (-95, .03, .018), (180, .03, .018)], gobek=(.055, .07, .5), sus=None)),
 # 2007-17 lüks cip: ceviz ve bej deri, büyük harita, analog saat
 "doruk": dict(ad="Doruk V8", kesit="raf", siper="kemer", petek="kare", petek_renk="krom", petek_y=-.083, en=.27, orta=["petek", "saat", "harita", "klimalcd", "dugme"], ekran=.8, orta_renk="ahsap", seritler=[(-.112, -.146, "ahsap", .003), (-.108, -.1115, "krom", .004)], goz=(-.158, -.24), goz_renk="bej", ad_y=-.129, dikis=True, renk={"alt": "bej"}, ayak=True, ayak_renk="ahsap",
    teker=dict(yari=.192, kol=DORT, gobek=(.06, .07, .6), sus="ahsap")),
 # 2004-14 kasa: kamyon direksiyonu, geniş gösterge, sıra sıra düğme
 "kervan": dict(ad="Kervan Kasa", kesit="dik", siper="genis", petek="kare", petek_renk="gece", petek_y=-.08, en=.3, orta=["petek", "dugme", "teyp", "dugme", "klima3", "goz"], orta_petek=3, dugme_say=8, orta_renk="alt", lcd="lcd_yesil", don=-.12, cikik=.03, seritler=[(-.05, -.056, "gri", .003)], goz=(-.13, -.24), ad_y=-.09, tutamak=-.03, karin=1,
    teker=dict(ESKI, yari=.215, kalin=.0145, kol=[(85, .026, .016), (-85, .026, .016), (140, .02, .014), (-140, .02, .014)], gobek=(.06, .072, .5), sus=None, amblem=.024)),
 # 1990-98 pist arabası: karbon, tepede üç saat, çıplak yarış direksiyonu
 "akbaba": dict(ad="Akbaba Pist", kesit="pist", siper="yay", petek="yuvar", petek_renk="gece", petek_y=-.105, en=.225, orta=["petek", "saatler", "dortlu", "klima3"], don=-.15, cikik=.026, orta_renk="karbon", saatler=["g_turbo", "g_yag"], ustsaat=["g_turbo", "g_yag", "g_hararet"], seritler=[(-.096, -.19, "karbon", .003)], ad_y=-.14, dikis=True, renk={"dikis": "kirmizi"}, ayak=True,
    teker=dict(yari=.17, kalin=.0165, kol=UC, delik=2, gobek=(.032, .032, 1), kol_renk="gece", sus=None, tus=False, isaret="kirmizi", amblem=.022, tutma=.1)),
 # 2010-18 makam: boydan boya ceviz, tek parça geniş ekran, analog saat, sayısal gösterge
 "makam": dict(ad="Makam 3.5", kesit="raf", siper="ekran", petek="ince", petek_renk="krom", petek_y=-.084, en=.27, orta=["petek_ince", "saat", "klimalcd", "rolik"], orta_petek=3, tablet=("genis", .3, .016), orta_renk="ahsap", seritler=[(-.112, -.150, "ahsap", .003), (-.108, -.1115, "krom", .0045), (-.1505, -.154, "krom", .0045)], goz=(-.165, -.24), goz_renk="deri", ad_y=-.131, dikis=True, ayak=True, ayak_renk="ahsap",
    teker=dict(kol=[(88, .026, .017), (-88, .026, .017), (180, .036, .02)], gobek=(.055, .062, .75), sus="krom", vites="krom")),
 # 1996-2004 süper araba: alçak, deri kaplı, sade alüminyum, açık vites plakası duygusu
 "kasirga": dict(ad="Kasırga X", kesit="pist", siper="yay", petek="yuvar", petek_renk="gumus", petek_y=-.108, en=.22, orta=["petek_yuvar", "lcd", "klima3", "rolik"], orta_petek=3, orta_renk="gumus", orta_cerceve="deri", lcd="lcd_kirmizi", dugme_say=5, seritler=[(-.098, -.104, "gumus", .003)], goz=(-.114, -.19), ad_y=-.13, dikis=True, renk={"dikis": "turuncu"}, ayak=True, ayak_renk="gumus",
    teker=dict(yari=.176, kalin=.0165, kol=UC, delik=2, gobek=(.04, .04, 1), kol_renk="gumus", sus=None, tus=False, amblem=.03)),
 # 2019-23 arazi pikabı: dik tablet, turuncu dikiş, sayısal gösterge, tutamak
 "yirtici": dict(ad="Yırtıcı 4x4", kesit="raf", siper="genis", petek="kare", petek_renk="turuncu", petek_y=-.083, en=.25, orta=["petek_ince", "dik", "dortlu"], ekran=.72, orta_petek=2, orta_renk="piyano", seritler=[(-.112, -.146, "karbon", .003), (-.148, -.152, "turuncu", .0035)], goz=(-.165, -.245), ad_y=-.129, dikis=True, renk={"dikis": "turuncu"}, tutamak=-.045, ayak=True,
    teker=dict(yari=.19, kalin=.0175, kol=GENC, gobek=(.055, .062, .6), sus="karbon", isaret="turuncu", vites="gumus")),
 # 2018-24 konsept: sürücü ortada, yalnız cam ekran ve karbon kanat
 "simsek": dict(ad="Şimşek", kesit="pist", siper="ekran", petek="yok", en=.0, orta=[], seritler=[], teker=dict(yari=.172, duz=True, kalin=.017, kol=[(90, .03, .024), (-90, .03, .024)], gobek=(.045, .055, .5), sus="karbon", isaret="kirmizi", vites="karbon")),
 # 1985-90 dağ arabası: dimdik sac konsol, tutamak, eğimölçer, ince büyük direksiyon
 "yaban": dict(ad="Yaban 4.2", kesit="dik", siper="kutu", petek="kare", petek_renk="gece", petek_y=-.082, en=.24, orta=["saatler", "petek", "radyo", "surgu"], saatler=["egim", "g_yag", "g_amper"], orta_renk="gece", karin=0, yatik=2, cikik=.008, tutamak=-.06, seritler=[(-.1, -.106, "gumus", .003)], goz=(-.125, -.22), ad_y=-.118, ad_en=.12,
    teker=dict(ESKI, yari=.203, kalin=.0135, kol=UC, gobek=(.05, .055, .6), sus="gumus")),
 # 2018-24 lüks arazi: boydan ekran, krom çıta, bal rengi deri, ceviz
 "kartalkaya": dict(ad="Kartalkaya V8", kesit="raf", siper="ekran", petek="yuvar", petek_renk="krom", petek_y=-.084, en=.28, orta=["petek_yuvar", "saat", "klimalcd", "rolik"], orta_petek=3, tablet=("genis", .3, .016), orta_renk="piyano", seritler=[(-.112, -.150, "ahsap", .003), (-.108, -.1115, "krom", .0045), (-.1505, -.154, "krom", .0045)], goz=(-.165, -.245), goz_renk="deri", ad_y=-.131, dikis=True, renk={"dikis": "turuncu"}, tutamak=-.045, ayak=True, ayak_renk="piyano",
    teker=dict(yari=.19, kol=GENC, gobek=(.058, .062, .7), sus="krom", vites="krom")),
 # 2022-25 keşif arabası: dik tablet, eğimölçer ve yağ saati, turuncu çizgiler, iri düğmeler
 "zirve": dict(ad="Zirve Keşif", kesit="dik", siper="ekran", petek="yuvar", petek_renk="turuncu", petek_y=-.08, en=.27, orta=["saatler", "petek_ince", "dik", "dortlu"], orta_petek=2, ekran=.66, saatler=["egim", "g_yag", "g_hararet"], orta_renk="karbon", seritler=[(-.1, -.104, "turuncu", .0035)], goz=(-.135, -.23), ad_y=-.12, dikis=True, renk={"dikis": "turuncu"}, tutamak=-.05, ayak=True,
    teker=dict(yari=.195, kalin=.018, kol=GENC, gobek=(.055, .062, .6), sus="karbon", isaret="turuncu", vites="gumus")),
}
AMBLEM = {"yaban": "oval", "zirve": "kalkan", "kartalkaya": "kalkan", "yoruk": "kalkan", "firtina": "kalkan", "kasirga": "kalkan", "akbaba": "kalkan", "lodos": "oval", "bozkir": "oval", "yirtici": "oval", "keci": "oval", "kervan": "oval", "minibus": "oval", "kafile": "oval", "sahin": "kalkan", "toros": "oval"}
for k, v in AMBLEM.items(): CAR[k]["amblem"] = v
