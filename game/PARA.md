# Oyundan nasıl para kazanılır

Oyun bedava indirilir. Kod tarafı 0.9.0'da hazır; para akması için hesapların açılması gerekir (`YAYIN.md`).

## Oyunda hazır olanlar
| Yol | Nerede çıkar | Kural |
|---|---|---|
| Ödüllü reklam | Çekici, benzin, ilanı öne çıkar, sabah kiranın yarısı, satışta bahşiş | Oyuncu isterse izler. Her hak oyun gününde bir kere, gerçek günde en çok 15 |
| Ara reklam | Gün bitince, araba satılınca | İlk 2 oyun gününde yok, araları en az 6 dakika, gerçek günde en çok 8 |
| Reklamsız paket | Telefondaki Mağaza | Tek ödeme. Ara reklam kalkar, ödüllü haklar reklamsız gelir |
| **Özel motor paketi** | Motor listesinin en başı, Mağaza | Fişek (420), Boğa (760), Anka (1000 beygir); her arabaya takılır |
| **Özel yükseltme paketi** | Modifiye, egzoz, Mağaza | Çift turbo, yazılım, lastik, fren, amortisör, egzoz |
| **Özel jant ve boya paketi** | Jant ve boya ekranı, Mağaza | Kral altın, Neon, Elmas jant; Lav ve Elmas tozu boya |
| **Özel tampon ve hava paketi** | Tampon ve yükseklik ekranı, Mağaza | Spor tampon, marşpiyel, difüzör, kanat..., düğmeyle inip kalkan havalı süspansiyon; ön dudak ve sis farı oyun parasıyla da alınır |
| **Efsane arabalar paketi** | Mağaza | Şahan, Toras, Serçem modifiyeli gelir, satılmaz; modeller ilanlara da düşer |
| **Arazi canavarı paketi** | Mağaza | Yırtıcı 4x4, aynı kural |
| Büyük usta paketi | Mağaza | Hepsi + reklamsız oyun |
| Koleksiyon paketi | Mağaza ve boya ekranı | Yalnız görünüş. Almadan arabada denenir |

Paketleri herkes görür; almayan altın anahtara basınca satın alma sayfası açılır. Motorun sesi ve kazancı almadan görülür.
Özel parça bedava takılır, seviye istemez, arabanın değerini oranla artırır (`worth`, `scripts/data.gd`): Anka motor %35, bütün set yaklaşık %80. Araba satılınca paket oyuncuda kalır, yeni arabaya yine takılır.
Önerilen fiyatlar: motor 99,99, yükseltme 89,99, jant ve boya 59,99, tampon ve hava 79,99, efsane arabalar 149,99, arazi canavarı 99,99, büyük paket 1199,99 TL (oyun sahibinin kararı). Dikkat: ayrı ayrı toplam bugün 978,93 TL, yani büyük paket daha pahalı; yayından önce tek paketlerin fiyatı yükseltilmeli ya da büyük paket indirilmeli.

Sürüşün, pazarlığın ve yarışın ortasında reklam çıkmaz. Fiyatı mağaza söyler, oyunda yazılı fiyat yoktur.

## Öneriler (kazanca etkisine göre)
1. **Ödüllü reklamı ana gelir yap.** Tür olarak en çok ödenen reklamdır ve oyuncuyu kızdırmaz.
2. **Reklamsız paket 349 TL** (oyun sahibinin kararı). Mağazada sonradan değiştirilebilir.
3. **Her ay yeni bir görünüş paketi.** Koleksiyon paketi ilk örnek. 29,99 ile 59,99 TL arası; bayram, milli takım renkleri, retro gibi temalar. Gerçek marka ve kulüp adı kullanılmaz.
4. **Büyük paketi öne çıkar.** Kişi başı en çok geliri genelde toplu paket getirir.
5. **Arkadaş yarışı oyuncu getirir.** Paylaşılan her kod bedava reklamdır.
6. **Türkçeden sonra İngilizce.** Zengin ülkelerde bir reklam izlenmesi Türkiye'dekinin birkaç katı öder.
7. **Çok oyunculu gelince aylık sezon kartı** (yalnız görünüş ödülleri).

## Kabaca hesap
Aşağıdaki birim fiyatlar **varsayımdır**, gerçeğini AdMob ekranı gösterir.
Günde 1000 oyuncu, kişi başı 2 ödüllü (binde 3 dolar) ve 2 ara reklam (binde 1,5 dolar): günde yaklaşık 9 dolar, ayda yaklaşık 270 dolar. Üstüne satın almalar. Yani asıl iş oyuncu sayısını büyütmek.

## Yapılmayacaklar
- Oyun parası gerçek parayla satılmaz. (Güç veren özel parçalar oyun sahibinin kararıyla paket olarak satılır.)
- Reklama tıklatmak, kendi reklamına tıklamak: hesap kapanır, para yanar.

## Bahisli yarışlar
Karar: **bahisli** ve **ruhsatına** yarış oyunda kalıyor. Yalnız oyun parasıyla oynanır; oyun parası gerçek parayla satılmaz ve gerçek paraya çevrilmez. Yaş anketinde "simüle bahis" doğru işaretlenir. Bilinen risk: yaş sınırı yükselebilir ya da mağaza ret verebilir; o zaman yerine sabit ödüllü yarış konur.
