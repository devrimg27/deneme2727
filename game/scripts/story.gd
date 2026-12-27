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

static func due() -> int:
	var i: int = Game.s.story.at
	return i if i < CHAPTERS.size() and Game.level() >= CHAPTERS[i][0] and Game.s.story.day != Game.s.day else -1

## Bölüm bir kere okunur; seçilen cevabın karşılığını döner.
static func finish(i: int, pick: int) -> String:
	var q: Array = CHAPTERS[i]
	Game.s.story.at = i + 1
	Game.s.story.day = Game.s.day
	Game.s.xp += 15
	Game.commit()
	return q[3][pick][1]

static func half_price() -> bool:
	return Game.s.story.at >= CHAPTERS.size()
