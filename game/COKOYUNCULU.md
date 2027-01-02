# Çok oyunculu planı

## Bugün çalışan (0.9.0, sunucusuz)
**Arkadaş yarışı.** Yarış kaydı kısa bir koda sığar, mesajla gider; arkadaş aynı sürüşe karşı yarışır.
Bununla birlikte gelen temel (`scripts/net.gd`):
- `Net.me()`: rastgele oyuncu kimliği ve ad. Telefon bilgisi içermez.
- `Net.letter(tür, veri)`: her mesajın aynı zarfı, sürüm numarasıyla.
- `Net.Link`: gönder ve al. Şimdilik pano (`Clipboard`); sunucu gelince yalnız `Link`'in yeni bir türü yazılır, oyun değişmez.
- `Net.rival()`: dışarıdan gelen veriye güvenmez, bilinmeyeni atar. Sunucudan gelene de aynısı uygulanır.

**Usta kartı (0.17.0).** Oyuncunun adı, garajı, kıyafeti, arabası ve başarıları (`Net.card()`, `Net.safe_card()`). Bugün kodla arkadaşa gider; sunucu gelince rakibin tanıtım kartı olur. Telefondaki "Çok oyunculu" sayfası geleceği "yakında" diye anlatır, tarih vermez.

## Sıradaki adımlar
1. **Lider tablosu ve otomatik rakip.** Aynı yarış kaydı sunucuya gider, benzer arabalı rakip gelir. Küçük sunucu yeter.
2. **Ortak pazar.** Oyuncular birbirine araba satar. Para ve araba burada sunucuda tutulmalı; telefondaki kayda güvenilmez, yoksa hile olur. Tek kişilik kayıt ayrı kalır.
3. **Aynı mahallede gezme.** En pahalısı ve en zoru; ilk ikisi tutarsa.

Sunucu gelince gerekenler: hesap (Google/Apple ile giriş), ad ve sohbet için şikâyet düğmesi, gizlilik metninin güncellenmesi, aylık sunucu gideri.
