class_name Story
## Deniz'in hikâyesi: babası dolandırılan bir genç Kaç Eder? uygulamasını yazar. Bölümler seviyeyle açılır, günde en çok bir tane gelir.
## [seviye, başlık, anlatım, [[cevap, karşılık], [cevap, karşılık]]]

const CHAPTERS := [
	[2, "Deniz", "Kapıda sırt çantalı bir genç duruyor. Adı Deniz, üniversitede okuyor.\n\n“Babam Halil bütün birikimini Kurnaz Cemil'e verdi. Aldığı arabanın kilometresi düşürülmüş, değerinin iki katını ödemişiz. Kimse böyle kandırılmasın diye bir program yazıyorum: marka ve kilometreyi yazınca arabanın kaç para ettiğini söyleyecek. Ama arabadan anlamıyorum. Bana öğretir misin?”",
		[["Gel, çayını al, anlatayım.", "Deniz defterini çıkardı, akşama kadar not aldı. “Seviye 5 olduğunda ilk sürüm hazır olur usta!”"], ["Önce babana geçmiş olsun.", "Deniz'in gözleri doldu. “Söylerim. Seviye 5 olduğunda ilk sürüm hazır olur, ilk sana getireceğim.”"]]],
	[5, "İlk sürüm", "Deniz koşarak geldi, telefonunu uzattı.\n\n“Oldu usta! Kaç Eder? çalışıyor. Daha acemi: ucuz modelleri biliyor, biraz da yanılıyor. Sunucu parası çok tutuyor, o yüzden aylık üyelik koydum. Gelirin bir kısmıyla babamın borcunu ödeyeceğim.”",
		[["Hayırlı olsun, telefonuma kurdum bile.", "“Başlangıç paketi açıldı usta. Telefonunda, Kaç Eder? yazan yeşil düğme.”"], ["Fiyatı biraz tuzlu değil mi?", "“Bir kere kazıklanmaktan ucuz usta!” dedi, güldü. Haklıydı."]]],
	[8, "Kurnaz Cemil", "Dükkânın önünde siyah gözlüklü bir adam durdu. Kurnaz Cemil.\n\n“Şu çocuğun programı benim müşterileri uyandırıyor. Sen esnafsın, beni anlarsın. Onunla uğraşma, sana da bir pay veririm.”",
		[["Benim dükkânımda kimse kandırılmaz.", "Cemil gözlüğünü taktı. “Görüşürüz usta.” Arkasından Necati Usta seslendi: “Aferin evlat!”"], ["Kapı orada Cemil.", "Cemil bir şey demeden gitti. Bakkal Hüseyin olanı görmüştü, akşam bir tepsi baklava gönderdi."]]],
	[12, "Esnaf paketi", "Deniz bu sefer babasıyla geldi. Halil Amca elini sıkıca sıktı.\n\n“Borcun yarısı bitti usta. Program da büyüdü: artık bütün arabaları tanıyor, çok daha az yanılıyor. Esnaf için ayrı bir paket yaptım. Pahalı, çünkü her gün binlerce ilanı okuyor.”",
		[["Emeğinin hakkını al, çekinme.", "Halil Amca gülümsedi. “Bu çocuk senin yanında adam oldu.” Esnaf paketi açıldı."], ["Halil Amca, bir çay iç de git.", "Üçünüz tezgâhın başında uzun uzun konuştunuz. Esnaf paketi açıldı."]]],
	[16, "Büyük teklif", "Deniz'in canı sıkkın.\n\n“Cemil bir aracı göndermiş. Programı satın almak istiyorlar, çok para veriyorlar. Alınca fiyatları şişireceklermiş. O parayla ev bile alırız. Ne yapayım usta?”",
		[["O para helal olmaz, satma.", "Deniz uzun süre sustu, sonra telefonu açtı: “Satılık değil.” Ertesi gün bütün mahalle bunu konuşuyordu."], ["Karar senin, ama babanı düşün.", "Deniz babasının o akşamki hâlini hatırladı. “Satmıyorum,” dedi. “Başkasının babası da yanmasın.”"]]],
	[20, "Usta paketi", "Deniz kalın bir dosya getirdi.\n\n“Senden öğrendiğim her şeyi içine koydum usta. Kusuru, takılan parçayı, günün rağbetini hesaplıyor. Hatta ilanlara bakıp hangisinin kelepir olduğunu söylüyor. Adını da Usta koydum, sebebini biliyorsun.”",
		[["Gurur duydum senle.", "Deniz utandı, başını eğdi. Usta paketi açıldı."], ["Beni işsiz bırakacaksın!", "“Arabayı sen elden geçiriyorsun usta, program sadece hesap yapıyor.” Usta paketi açıldı."]]],
	[25, "Hesap günü", "Program, Cemil'in sattığı kırk arabanın kilometresini tek tek yakaladı. Esnaf odası dükkânını kapattı, aldığı paraları geri ödetti. Halil Amca'nın parası da geldi.\n\nCemil başı önde dükkânına girdi. “Kimse iş vermiyor. Hata ettim.”",
		[["Süpürge orada, yarın sabah gel.", "Cemil inanamadı. Artık sabahları kaldırımı süpürüyor, kimseye de kazık atmıyor."], ["Önce kandırdıklarından helallik al.", "Cemil kapı kapı dolaştı. Halil Amca bile sonunda elini sıktı."]]],
	[30, "Mezuniyet", "Deniz kep ve cübbeyle dükkâna geldi, yanında ailesi var.\n\n“Mezun oldum usta. Kaç Eder? artık yüzlerce şehirde. İlk günden beri yanımdaydın, bundan sonra üyeliğin hep yarı fiyatına. Duvara bir de fotoğraf asalım mı?”",
		[["As bakalım, tam girişe.", "Fotoğrafın altına şunu yazdı: “Dürüst ustam.” Üyelikler artık yarı fiyat."], ["Sen hep gel, o yeter.", "Deniz sarıldı. “Her cuma çaydayım.” Üyelikler artık yarı fiyat."]]]]

## Eski cevaplar sonradan karşına çıkar. bölüm: [[hangi bölümdeki cevap, [birinciyi seçene, ikinciyi seçene]]]
const RECALL := {
	1: [[0, ["“O gün anlattıklarını tek tek yazmıştım, hepsi bunun içinde.”", "“Geçmiş olsun dileğini babama söyledim, hâlâ anlatır.”"]]],
	3: [[2, ["“Cemil'e ‘Benim dükkânımda kimse kandırılmaz’ demişsin. Bütün mahalle bunu konuşuyor.”", "“Cemil'e kapıyı göstermişsin. Duyunca içim rahatladı.”"]]],
	5: [[4, ["“‘O para helal olmaz’ demiştin ya, onu açılış ekranına yazdım.”", "“O gün kararı bana bırakmıştın. İlk defa biri bana bu kadar güvendi.”"]]],
	7: [[6, ["Kapıyı Cemil açtı, elinde süpürge: “Tebrikler mühendis!”", "Cemil de gelmiş, Halil Amca'yla yan yana oturuyor. Helalleştiklerinden beri beraber çay içiyorlar."]]]}

static func _recall(list: Array, picks: Array, col: int) -> Array:
	return list.filter(func(e): return e[0] < picks.size() and int(picks[e[0]]) in [0, 1] and e.size() > col).map(func(e): return e[col][int(picks[e[0]])])

## Bölümün anlatımı, eski cevapların izleriyle.
static func tale(i: int) -> String:
	return "\n\n".join([CHAPTERS[i][2]] + _recall(RECALL.get(i, []), Game.s.story.get("picks", []), 1))

static func due() -> int:
	var i: int = Game.s.story.at
	return i if i < CHAPTERS.size() and Game.level() >= CHAPTERS[i][0] and Game.s.story.day != Game.s.day else -1

## Bölüm bir kere okunur; seçilen cevabın karşılığını döner.
static func finish(i: int, pick: int) -> String:
	var q: Array = CHAPTERS[i]
	Game.s.story.at = i + 1
	var l: Array = Game.s.story.get_or_add("picks", [])
	while l.size() < i: # eski kayıtta cevaplar tutulmuyordu
		l.append(-1)
	l.append(pick)
	Game.s.story.day = Game.s.day
	Game.s.xp += 15
	Game.commit()
	return q[3][pick][1]

static func half_price() -> bool:
	return Game.s.story.at >= CHAPTERS.size()

# --- Büyük hikâye: Yadigâr ---
## Dededen kalan araba parça parça geri toplanır. Oyuncu önce haber alır, haritada pembe işaretli yere gider, olay orada yaşanır.
## place: haritadaki yer, who/look: orada bekleyen kişi, call: haber, text: orada anlatılan, picks: [cevap, karşılık, etki], part: bulunan parça.
## Bölüm bitince kasaya giren ödül; son bölümün ödülü Yadigâr'ın kendisidir.
const GIFT := [3000, 5000, 7500, 12000, 20000, 35000, 60000, 80000, 120000, 200000, 300000, 0]

## Ekranda yazan ödül: para, tecrübe, parça.
static func reward(i: int) -> String:
	var l := []
	if GIFT[i] > 0:
		l.append(Data.money(GIFT[i]))
	l.append("20 tecrübe")
	if SAGA[i].has("part"):
		l.append("dedenin arabası Yadigâr" if i == SAGA.size() - 1 else SAGA[i].part)
	return ", ".join(l)

const YOL := {"at": 0, "call": false, "day": 0, "picks": [], "old": []}
const SAGA := [
	{"level": 1, "place": "mechanic", "who": "Necati Usta", "look": "bekir", "title": "Eski fotoğraf",
		"call": "“Evlat, ilk arabanı da sattın ha! Tamirhaneye bir uğra. Dedenden kalan bir şey var bende, yıllardır bu günü bekliyordu.”",
		"text": "Necati Usta yağlı bir zarftan soluk bir fotoğraf çıkardı. Senin dükkânın önü, yıl 1974. Deden Osman Usta kırmızı bir Çekirge'nin yanında gülüyor.\n\n“Adını Yadigâr koymuştu. Her cıvatasını kendi sıktı. Sonra ortağı Cevdet kasayı alıp kayboldu. Deden esnafa borçlu kalmamak için Yadigâr'ı parça parça sattı. Bana son sözü şuydu: Bir gün torunum gelirse, anlat.”",
		"picks": [["O arabayı bulup toplayacağım.", "Usta'nın gözleri doldu. “Dedenin inadı var sende. Sahilde çay ocağı işleten İdris'i bul, o günleri en iyi o bilir.”", {"rep": 4}], ["Cevdet şimdi nerede?", "“Kimse bilmez. Ama soyadını oğlu sürdürüyor: karşı yakadaki büyük galerinin sahibi, Tayfun. Dikkatli ol evlat. Önce sahile git, İdris'i dinle.”", {"xp": 20}]], "part": "Fotoğraf"},
	{"level": 3, "place": "sahil", "who": "Çaycı İdris", "look": "riza", "title": "Çaycı İdris",
		"call": "Bir çocuk koşarak geldi: “Usta, çaycı İdris seni soruyor! Osman Usta'nın torunu sahile gelsin, çayı benden dedi.”",
		"text": "İdris bardağı önüne koydu, uzun uzun yüzüne baktı.\n\n“Deden o gün burada oturdu. Direksiyonu saatçi Vehbi aldı, motoru okula bağışladı, kaporta limana gitti. Kontak anahtarını kimseye vermedi. Denize baktı, 'anahtar sende dursun İdris' dedi.”\n\nCebinden küçük, paslı bir anahtar çıkardı.",
		"picks": [["Bunca yıl sakladın ha! Sağ ol İdris amca.", "“Emanete hıyanet olmaz evlat.” Anahtarı avucuna bıraktı. Çayın parasını da almadı.", {"rep": 4}], ["Çaylar bugün benden, bütün masalara.", "Sahildeki herkes sana çay bardağını kaldırdı. İdris güldü: “Aynı deden!”", {"cash": -1500, "rep": 8}]], "part": "Kontak anahtarı"},
	{"level": 4, "place": "kule", "who": "Saatçi Vehbi", "look": "haydar", "title": "Saat kulesinin altında",
		"call": "Necati Usta aradı: “Saatçi Vehbi'yi buldum. Yeni Şehir'de, saat kulesinin altında bekliyor. Çevre yolundan geç, haritaya işaretledim. O tarafta da artık satıcılar var, gözünü aç.”",
		"text": "Vehbi Usta kadranı temizliyordu. Seni görünce merdivenden indi, çantasından ince ahşap bir direksiyon çıkardı.\n\n“Bunu dedenden aldım ama duvara asamadım, elim varmadı. Kulenin saati elli yıldır bir dakika geri kalmaz. Söz de öyle olmalı. Karşılığını sen biç.”",
		"picks": [["Hakkını vereyim: 10.000 TL.", "Vehbi parayı saydı, yarısını geri uzattı. “Yarısı dedenin hatırına.”", {"cash": -5000, "rep": 6}], ["Param az, ama arabanı ömür boyu bedava bakarım.", "“İşte bu Osman Usta'nın torunu!” dedi, direksiyonu eline verdi.", {"xp": 25, "rep": 3}]], "part": "Ahşap direksiyon"},
	{"level": 6, "place": "tayfun", "who": "Tayfun", "look": "cengiz", "title": "Tayfun Motors",
		"call": "Parlak kâğıtlı bir davetiye geldi: “Sayın meslektaşım, kahvemi içmeye beklerim. Tayfun Motors, Yeni Şehir.”",
		"text": "Cam salonun ortasında takım elbiseli bir adam seni karşıladı.\n\n“Demek mahallenin yeni ustası sensin. Bak, uzatmayayım. O eski dükkânı bana sat, yerine otopark yapacağım. Kurnaz Cemil de benim için çalışıyor, sen de çalış. Bu şehirde ya benimlesin ya karşımdasın.”",
		"picks": [["Dedemin dükkânı satılık değil.", "Tayfun'un gülüşü dondu. “Deden de böyle konuşurdu, babam anlatırdı.” Sonra sustu, fazla konuştuğunu anladı.", {"rep": 5}], ["Karşındayım o zaman. Kahve için sağ ol.", "Fincanı yarım bıraktın. Kapıdaki satıcılar arkandan birbirine baktı. Kimse Tayfun'a böyle konuşmamıştı.", {"xp": 30}]]},
	{"level": 9, "place": "okul", "who": "Öğretmen Zeynep", "look": "y1", "title": "Okulun motoru",
		"call": "“Merhaba, Çınar Ortaokulu'ndan Zeynep öğretmen ben. Atölyemizde dedenizin adının yazılı olduğu bir motor var. Ama önce sizden bir ricam olacak, okula gelebilir misiniz?”",
		"text": "Çocuklar bahçede servis minibüsünün başına toplanmış. Kaputundan duman çıkıyor.\n\n“Servisi geçen ay Tayfun Motors'tan aldık, ‘tertemiz’ dediler. Fren tutmuyor, su kaynatıyor. Paramız bitti.” Zeynep öğretmen kapıyı açtı. İçeride camekânda bir motor duruyor, üstünde iki harf: O.U.\n\n“Osman Usta bunu çocuklar öğrensin diye bağışlamış.”",
		"picks": [["Servisi ben toplarım, para istemem.", "Üç gün uğraştın. Çocuklar motoru kendi elleriyle paketleyip kurdele bağladı: “Yadigâr'a selam söyle!”", {"cash": -12000, "rep": 12}], ["Çocuklar, tulumları giyin. Birlikte yapıyoruz!", "On iki çocuk, bir minibüs, bir sürü yağ lekesi. Akşam servis çalıştı. Motoru sana alkışla verdiler.", {"xp": 60, "rep": 5}]], "part": "O.U. damgalı motor"},
	{"level": 12, "place": "hastane", "who": "Cevdet Bey", "look": "riza", "title": "Eski ortak",
		"call": "Tanımadığın bir ses: “Ben Cevdet. Osman'ın ortağı. Hastanedeyim, bahçede oturuyorum. Gelmezsen anlarım. Ama anlatmam gereken bir şey var.”",
		"text": "Hastanenin önünde, dizinde battaniyeyle yaşlı bir adam oturuyor. Elleri titriyor.\n\n“Kasayı ben aldım. Oğlum küçüktü, hastaydı. Osman'a söylesem verirdi, bilirim. Söyleyemedim, kaçtım. O parayla iyileşti, o parayla büyüdü. Tayfun'a hiç anlatmadım.” Bir defter uzattı. “Her kuruşu burada yazılı. Kırk yıldır.”",
		"picks": [["Dedem olsa affederdi. Ben de ediyorum.", "Cevdet Bey yüzünü ellerine kapadı. Uzun süre sonra ilk kez rahat nefes aldı.", {"rep": 8}], ["Affetmek kolay değil. Ama oğluna sen anlat.", "“Haklısın. Bu borç da benim.” Defteri sana bıraktı, telefonuna uzandı.", {"xp": 50}]], "part": "Cevdet'in defteri"},
	{"level": 15, "place": "liman", "who": "Kaptan Cem", "look": "y8", "title": "Son konteyner",
		"call": "Çaycı İdris telaşlı: “Limana koş! Kaptan Cem, konteynerlerden birinde kırmızı bir Çekirge kaportası görmüş. Gemi bu gece kalkıyor!”",
		"text": "Vinçlerin altında kaptan seni bekliyordu. Konteynerin kapısı gıcırdayarak açıldı: tozun altında kırmızı bir kaporta. Kapısında küçük bir çentik, fotoğraftakiyle aynı.\n\n“Hurdaya gidiyordu. Alıcısı da Tayfun Motors yazıyor. Kâğıtlara göre 60.000 TL. Ama gece uzun, kâğıtlar da karışabilir usta.”",
		"picks": [["Kâğıt neyse o. Parası burada.", "Makbuzu imzaladın. Kaptan şapkasını çıkardı: “Doğru adammışsın.” Kaportayı kendi vinciyle kamyona yükledi.", {"cash": -60000, "rep": 12}], ["Alıcısını arayalım, hakkı neyse konuşalım.", "Telefonda uzun bir sessizlik oldu. Sonra Tayfun, “Al senin olsun,” dedi ve kapattı. Sesi eskisi gibi değildi.", {"xp": 70}]], "part": "Kırmızı kaporta"},
	{"level": 18, "place": "stadyum", "who": "Seyirciler", "look": "y5", "title": "Herkesin önünde",
		"call": "Şehrin her yerinde afiş var: “Büyük Oto Şenliği, stadyumda! Tayfun Motors sunar.” Altına biri kalemle yazmış: “Mahallenin ustası gelmeye cesaret edebilir mi?”",
		"text": "Stadyumun önü insan dolu. Tayfun mikrofonu sana uzattı.\n\n“İşte mahallenin ustası! Bu arabada kusur bulursan bütün şehrin önünde özür dilerim.” Gösterdiği araba pırıl pırıl. Eğildin, kapının altına baktın, parmağını gezdirdin. Boya kalın, kilometre de düşürülmüş. Kalabalık susmuş, seni bekliyor.",
		"picks": [["Kusuru tek tek, sakince anlat.", "Her cümlende kalabalık biraz daha sana döndü. Sonunda biri bağırdı: “Ben arabamı bu ustadan alırım!” Tayfun mikrofonu bıraktı.", {"rep": 15}], ["Kulağına eğil: “Gel, bunu içeride konuşalım.”", "Onu rezil edebilirdin, etmedin. Tayfun uzun uzun baktı. “Neden?” dedi. “Çünkü mesele sen değilsin,” dedin.", {"xp": 90, "rep": 6}]]},
	{"level": 22, "place": "tepe", "who": "Tayfun", "look": "cengiz", "title": "Tepedeki ev",
		"call": "Tayfun'dan kısa bir mesaj: “Babam bana her şeyi anlattı. Evdeyim. Gelirsen sevinirim.”",
		"text": "Büyük bahçenin ortasında, örtünün altında bir şey duruyor. Tayfun örtüyü çekti: dört klasik tel jant.\n\n“Çocukken babam bunları saklardı, neden ağladığını sormaya korkardım. Meğer senin dedeninmiş. Ben o parayla büyümüşüm.” Sustu. “Kaybetmekten korktuğum için herkesi ezdim galiba.”",
		"picks": [["Jantlar yerine gidecek. Sen de gel, takalım.", "“Ben mi? Ben hiç araba tamir etmedim ki.” “Öğrenirsin,” dedin.", {"rep": 8}], ["Sattığın kusurlu arabaları geri al, ödeşelim.", "Ertesi hafta Tayfun Motors'un camına yazı asıldı: “Aldanan herkesin parası iade edilir.” Kuyruk sokağın sonuna kadar uzandı.", {"xp": 80, "rep": 8}]], "part": "Dört tel jant"},
	{"level": 27, "place": "fener", "who": "Tayfun", "look": "cengiz", "title": "Fenerin ışığı",
		"call": "Züleyha Sare aradı: “Tayfun Bey kafede çok üzgündü. İadeler yüzünden dükkânı kapanıyormuş. Fenere yürüyüşe gitti, bir konuşsan iyi olur.”",
		"text": "Tayfun dalgakıranın başında, ceketi omzunda.\n\n“Herkese parasını ödedim. Salon da gitti. İlk defa borcum yok, ilk defa rahat uyudum, inanır mısın?” Fenerin ışığı üstünüzden geçti. “Ama yarın sabah ne yapacağımı bilmiyorum.”",
		"picks": [["Yarın sabah dokuzda dükkânda ol. Tulumun hazır.", "Dokuzda değil, sekizde geldi. Elinde simit vardı. Selim ona süpürgeyi verdi, kimse gülmedi.", {"rep": 10}], ["Beraber çalışalım. Dedem ile babanın yarım kalanını tamamlarız.", "Tayfun elini uzattı. Kırk yıl önce bozulan ortaklık, fenerin altında bir el sıkışmayla düzeldi.", {"xp": 120, "rep": 5}]]},
	{"level": 31, "place": "mechanic", "who": "Necati Usta", "look": "bekir", "title": "Uzun gece",
		"call": "Necati Usta: “Bütün parçalar burada evlat. Kepengi indirdim, çayı koydum, kimi bulduysam çağırdım. Bu gece Yadigâr'ı topluyoruz!”",
		"text": "Tamirhanede iğne atsan yere düşmez. Vehbi direksiyonu takıyor, okulun çocukları motoru siliyor, Tayfun yerde yatıp jantları sıkıyor, Cevdet Bey sandalyesinden talimat veriyor.\n\nGece yarısı son cıvata kaldı. Necati Usta anahtarı sana uzattı. “Bunu sen sıkacaksın.”",
		"picks": [["Cevdet Bey, gelin beraber sıkalım.", "İki el, bir anahtar. Cevdet Bey “Tamam Osman,” diye fısıldadı. Kimse konuşmadı, herkesin gözü doluydu.", {"rep": 10}], ["Son cıvata çocukların hakkı!", "En küçükleri iki eliyle asıldı, cıvata “tık” dedi. Tamirhane alkıştan inledi.", {"rep": 10}]]},
	{"level": 35, "place": "garaj", "who": "Herkes", "look": "bekir", "title": "Zirve",
		"call": "Sabah dükkânın önünden sesler geliyor. Mahalle toplanmış, Yeni Şehir'den gelenler de var. Necati Usta el sallıyor: “Çık dışarı evlat, seni bekliyorlar!”",
		"text": "Kalabalık ikiye ayrıldı. Ortada, güneşin altında, kıpkırmızı Yadigâr duruyor. Elli yıl önceki fotoğrafın aynısı, bu sefer yanında sen varsın.\n\nCebindeki paslı anahtarı çevirdin. Motor bir öksürdü, sonra pırpır diye çalıştı. Necati Usta gülerek ağladı: “Duyuyor musun Osman? Torunun zirveye çıktı.”",
		"picks": [["Haydi, herkes binsin! Sahile gidiyoruz.", "Yadigâr o gün sahile on iki sefer yaptı. Artık senin, hiç satılmayacak.", {"rep": 20, "car": true}], ["Dedemin fotoğrafının yanına yenisini asalım.", "İki fotoğraf yan yana duruyor: 1974 ve bugün. Yadigâr artık senin, hiç satılmayacak.", {"rep": 20, "car": true}]], "part": "Yadigâr"}]

## Cevapların sonraki bölümlere etkisi. bölüm: [[hangi cevap, [birinciyi seçene, ikinciyi seçene], [etki, etki]]]
## Etki: rep, xp ve paralı cevabın fiyat farkı (cost).
const ECHO := {
	1: [[0, ["“Necati anlattı, arabayı toplayacağım demişsin. Bu mahallede söz çabuk duyulur.”", "“Necati anlattı, önce Cevdet'i sormuşsun. Kızgınlık insanı yorar evlat, sen önce arabayı bul.”"], [{"rep": 2}, {"xp": 10}]]],
	2: [[1, ["“İdris seni övdü, emanetin kıymetini bilir dedi.”", "“Sahilde herkese çay ısmarlamışsın, haberi buraya kadar geldi.”"], [{"xp": 10}, {"rep": 3}]]],
	3: [[2, ["“Vehbi'ye bir direksiyon için para saymışsın. Demek paran var.”", "“Vehbi'ye ömür boyu bedava bakım sözü vermişsin. Bu kafayla zengin olunmaz.”"]]],
	4: [[2, ["Saatçi Vehbi de bahçede, okulun saatini kuruyor. Seni görünce şapkasını kaldırdı.", "Kapıda saatçi Vehbi göründü, elinde alet çantası: “Sen benim arabama bakacaktın ya, bu sefer ben sana bakayım.” Masrafın 5.000 TL'sini üstlendi."], [{"rep": 2}, {"cost": -5000}]]],
	5: [[3, ["“Tayfun eve gelince senden bahsetti: ‘Dükkânını satmıyor,’ dedi. Osman'ın torunu olduğunu o an anladım.”", "“Tayfun eve öfkeyle geldi: ‘Karşıma dikildi,’ dedi. Osman'ın torunu olduğunu o an anladım.”"]]],
	6: [[3, ["“Tayfun fiyatı artırmamı istedi. Dükkânını satmayan adama saygım var dedim, artırmadım.”", "“Bir de Tayfun'un notu var: sen gelirsen 80.000 istenecek. Karşısına dikilmişsin, unutmamış.”"], [{}, {"cost": 20000}]]],
	7: [[4, ["En önde Çınar Ortaokulu'nun çocukları: “Servisimizi o yaptı!” diye bağırıyorlar.", "En önde tulumlu çocuklar var. Biri fısıldadı: “Kapının altına bak usta, bize sen öğretmiştin.”"], [{"rep": 3}, {"xp": 30}]]],
	8: [[5, ["“Babam onu affettiğini anlatırken ağladı.”", "“Babam, ‘Oğluna sen anlat dedi, sözünü tuttum,’ dedi.”"]], [7, ["“Stadyumda herkesin önünde söyledin, ağır geldi. Ama haklıydın.”", "“Stadyumda beni rezil edebilirdin, etmedin. Bunu unutmadım.”"], [{"xp": 15}, {"rep": 4}]]],
	9: [[8, ["“Seninle jantları taktığımız gün ellerim yağ içindeydi. Yıllar sonra ilk defa bir işe yaradım.”", "“‘Ödeşelim’ demiştin ya, son müşteri de dün parasını aldı.”"]]],
	10: [[9, ["Tayfun'un tulumunda kocaman “Çırak” yazıyor, gelene gidene gururla gösteriyor.", "Tayfun eski bir tabela getirmiş: “Osman ile Cevdet”. Kırk yıl sonra yeniden duvarda."], [{"rep": 2}, {"rep": 2}]]]}
## Üç son: Cevdet'i ve Tayfun'u ne kadar bağışladığına göre.
const MERCY := [[5, 0], [7, 1], [9, 1]]
const ENDS := [
	["Sözünün eri", "Kimsenin hatasını örtmedin, herkese doğrusunu söyledin. Tayfun yanına geldi: “Bana kimse yalan söylemeden konuşmamıştı. Sayende adam oldum.”", {"xp": 150}],
	["Mahallenin ustası", "Cevdet Bey ile Tayfun kalabalığın arasından yürüyüp yanında durdular. Kimi alkışladı, kimi ağladı, kimi “Osman Usta görse” dedi.", {"rep": 10, "xp": 80}],
	["Gönül alan usta", "Cevdet Bey dedenin fotoğrafını göğsüne bastırdı. Tayfun kalabalığa döndü: “Bu adam bizi yıkabilirdi, elimizden tuttu.” Mahalle hep bir ağızdan adını bağırdı.", {"rep": 20}]]

## Hikâyenin gittiği son: 0, 1 ya da 2.
static func end() -> int:
	var n := 0
	for m in MERCY:
		n += int(saga().picks.size() > m[0] and int(saga().picks[m[0]]) == m[1])
	return [0, 1, 2, 2][n]

## Tayfun'un sonu kalıcıdır: çırak olursa tamir ucuzlar, ortak olursa alıcılar fazla verir.
static func ally() -> String:
	var l: Array = saga().picks if Game.s.has("yol") else []
	return "" if l.size() < 10 else ["cirak", "ortak"][clampi(int(l[9]), 0, 1)]

static func text(i: int) -> String:
	var l: Array = [SAGA[i].text] + _recall(ECHO.get(i, []), saga().picks, 1)
	return "\n\n".join(l + ([ENDS[end()][1]] if i == SAGA.size() - 1 else []))

## Cevabın parası, eski cevapların getirdiği farkla.
static func cash(i: int, k: int) -> int:
	var n := int(SAGA[i].picks[k][2].get("cash", 0))
	if n < 0:
		for e in _recall(ECHO.get(i, []), saga().picks, 2):
			n -= int(e.get("cost", 0))
	return n

## Cevaptan sonra söylenen: ne kazandın, ileride ne olur.
static func note(i: int, k: int) -> String:
	if i == 9:
		return ["Tayfun artık çırağın: bütün tamirler %10 ucuz.", "Tayfun artık ortağın: alıcılar %2 fazla veriyor."][k]
	if i == SAGA.size() - 1:
		return "Hikâyenin sonu: " + ENDS[end()][0]
	return "Bu cevabın ileride karşına çıkacak." if i in [0, 2, 3, 5, 7] else ""

static func saga() -> Dictionary:
	return Game.s.yol

## Haberi gelecek bölümün sırası; yoksa -1. İlk bölüm ilk satıştan sonra gelir, günde en çok bir bölüm yaşanır.
static func call_due() -> int:
	var q := saga()
	var i := int(q.at)
	if q.call or i >= SAGA.size() or Game.level() < SAGA[i].level or int(q.day) == int(Game.s.day) or Game.s.sold < 1:
		return -1
	return i

## Haritada bekleyen durak: {i, name, pos, about}
static func stop() -> Dictionary:
	var q := saga()
	if not q.call or int(q.at) >= SAGA.size():
		return {}
	var c: Dictionary = SAGA[int(q.at)]
	return {"i": int(q.at), "name": c.who if c.who != "Herkes" else "Dükkânın önü", "pos": place(c.place), "about": "Hikâye: " + c.title}

static func place(id: String) -> Vector3:
	if World.SIGHTS.has(id):
		return World.new_pos(World.SIGHTS[id][1], World.SIGHTS[id][2])
	if id == "mechanic":
		return World.new_pos(World.MECHANIC.x, World.MECHANIC.y) + Vector3(-3.5, 0, 6.0)
	return Harita.home_pos()

## Cevap verilebilir mi? Parası yetmeyen öteki cevabı seçer.
static func can(i: int, k: int) -> bool:
	return Game.s.cash + mini(0, cash(i, k)) >= 0 or cash(i, k) == 0

## Bölümü bitirir, etkisini işler, karşılığını döner.
static func live(i: int, k: int) -> String:
	var q := saga()
	if int(q.at) != i or not can(i, k):
		return ""
	var c: Dictionary = SAGA[i]
	var e: Dictionary = c.picks[k][2]
	var paid := cash(i, k)
	var more: Array = _recall(ECHO.get(i, []), q.picks, 2) + ([ENDS[end()][2]] if i == SAGA.size() - 1 else [])
	q.at = i + 1
	q.call = false
	q.day = Game.s.day
	q.picks.append(k)
	if paid + GIFT[i] != 0:
		Game.s.cash += paid + GIFT[i]
		Game._log("diger")
	Game.s.xp += 20
	for x in [e] + more:
		Game.s.rep = clampi(Game.s.rep + int(x.get("rep", 0)), 0, 100)
		Game.s.xp += int(x.get("xp", 0))
	if e.get("car", false):
		Game.heirloom()
	Game.commit()
	return c.picks[k][1]

static func parts() -> Array:
	return SAGA.slice(0, int(saga().at)).filter(func(c): return c.has("part")).map(func(c): return c.part)
