class_name Gorev
## Oyuncunun önündeki ana görev: ekranda hep durur, ne yapacağını, ne kazanacağını ve ne kadar süreceğini söyler.

## Şimdiki görev: {icon, title, text, gift, time, pos (yer varsa), bar (0..1, varsa), id}
static func now() -> Dictionary:
	var stop := Story.stop()
	if not stop.is_empty():
		var c: Dictionary = Story.SAGA[stop.i]
		return {"id": "hikaye", "icon": "unlem", "title": "%s seni bekliyor" % c.who if c.who != "Herkes" else "Mahalle kapında bekliyor", "text": "Yanına git ve konuş: %s." % Harita.sight(c.place), "gift": Story.reward(stop.i), "time": trip(stop.pos), "pos": stop.pos, "name": stop.name}
	var z := Zirve.stop()
	if not z.is_empty() and Zirve.block() == "":
		return {"id": "zirve", "icon": "dag", "title": "Zirve: %s" % z.name, "text": Zirve.STEPS[Zirve.step()].hint, "gift": "60 tecrübe, sonunda Zirve arazi arabası", "time": trip(z.pos), "pos": z.pos, "name": z.name}
	var at := int(Story.saga().at)
	var left := at < Story.SAGA.size()
	if Game.s.sold < 1:
		return {"id": "sat", "icon": "ilan", "title": "İlk arabanı al ve sat", "text": "İlanlardan ucuza al, kusurunu gider, kârla sat.", "gift": "Dedenin hikâyesi başlar", "time": "yaklaşık 15 dakika"}
	if left and Game.level() >= Story.SAGA[at].level:
		return {"id": "bekle", "icon": "sure", "title": "Yarın yeni haber var", "text": "%s. Bugünkü işlerini bitir, gece olunca yat." % Story.SAGA[at].title, "gift": Story.reward(at), "time": "yarın sabah"}
	var to: int = Story.SAGA[at].level if left else (Zirve.OPEN if Game.level() < Zirve.OPEN else Data.MAX_LEVEL)
	if Game.level() < to:
		var from := Game.xp_for(Story.SAGA[at - 1].level if left and at > 0 else 1)
		return {"id": "seviye", "icon": "yol", "title": "Seviye %d ol" % to, "text": "Araba al, topla, sat. Kazandığın her kuruş tecrübe olur.", "gift": Story.reward(at) if left else ("Zirve'nin hikâyesi" if to == Zirve.OPEN else "En yüksek rütbe"), "time": sales(Game.xp_for(to) - Game.s.xp), "bar": clampf(float(Game.s.xp - from) / maxf(1.0, Game.xp_for(to) - from), 0.0, 1.0)}
	if Zirve.live():
		var why := Zirve.block()
		return {"id": "zirve", "icon": "dag", "title": "Zirve: %s" % Zirve.STEPS[Zirve.step()].title, "text": why if why != "" else Zirve.STEPS[Zirve.step()].hint, "gift": "60 tecrübe, sonunda Zirve arazi arabası", "time": "%d gün" % Zirve.waiting() if Zirve.waiting() > 0 else "hava ve yola bağlı"}
	return {"id": "bitti", "icon": "kupa", "title": "Bütün görevler bitti", "text": "Zirvedesin usta. Artık keyfine bak.", "gift": "Şehrin en büyük ustası", "time": ""}

## Bugünün küçük işi, aynı biçimde; yoksa boş.
static func daily() -> Dictionary:
	var d := Gunluk.data()
	if d.kind == "":
		return {}
	var q := {"id": "gunluk", "icon": Gunluk.ICON[d.kind], "title": Gunluk.title(), "text": Gunluk.text(), "gift": "%s, %d tecrübe" % [Data.money(Gunluk.prize()), Gunluk.XP], "n": int(d.n), "need": int(d.need), "done": d.done, "time": {"sat": "yaklaşık 10 dakika", "tamir": "5-10 dakika", "incele": "yaklaşık 5 dakika", "kurye": "yaklaşık 5 dakika", "yardim": "yaklaşık 4 dakika", "bul": "3 gün vaktin var", "yaris": "akşam, yaklaşık 5 dakika"}[d.kind]}
	var at := Gunluk.stop()
	if not at.is_empty():
		q.merge({"pos": at.pos, "name": at.name})
	return q

## Yürüyerek değil arabayla: gerçek dakika.
static func trip(p: Vector3) -> String:
	return "arabayla %d dakika" % (1 + ceili(Game.far_of(at_me(), p) / 660.0))

static var me := Callable()
static func at_me() -> Vector3:
	return me.call() if me.is_valid() else Harita.home_pos()

## Eksik tecrübe kaç satış eder? Oyuncunun kendi hızına bakılır.
static func sales(xp: int) -> String:
	var per := clampf(float(Game.s.xp) / maxf(1.0, Game.s.sold), 45.0, 140.0) if Game.s.sold > 2 else 55.0
	return "yaklaşık %d araba satışı" % maxi(1, ceili(xp / per))
