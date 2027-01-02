"""Paketi kayıpsız küçültür: Godot doku dosyalarını APK'ya sıkıştırmadan koyar; burada sıkıştırılır, hizalanır ve yeniden imzalanır.
GODOT_ANDROID_KEYSTORE_RELEASE_PATH/USER/PASSWORD ortamdan okunur.  python -I tools/apk_kucult.py oyun.apk"""
import os, subprocess, sys, zipfile, zlib
apk = sys.argv[1]; tmp = apk + ".tmp"; E = os.environ; before = os.path.getsize(apk)
if not all(E.get("GODOT_ANDROID_KEYSTORE_RELEASE_" + k) for k in ("PATH", "USER", "PASSWORD")): raise SystemExit("imza bilgisi yok")
def gain(z, i):
	d = z.read(i)
	return len(zlib.compress(d, 6)) < len(d) * .93
with zipfile.ZipFile(apk) as z, zipfile.ZipFile(tmp, "w") as o:
	for i in z.infolist():
		if i.filename.startswith("META-INF/") and i.filename.rsplit(".", 1)[-1] in ("SF", "RSA", "MF", "EC", "DSA"): continue
		n = zipfile.ZipInfo(i.filename, i.date_time); n.external_attr = i.external_attr
		n.compress_type = i.compress_type
		# Ses akıtılarak okunur, sahneler zaten sıkıştırılmıştır: yalnız dokular.
		if i.compress_type == zipfile.ZIP_STORED and i.filename.endswith((".ctex", ".ctexarray")) and gain(z, i): n.compress_type = zipfile.ZIP_DEFLATED
		o.writestr(n, z.read(i), compresslevel=9)
subprocess.check_call(["zipalign", "-f", "-p", "4", tmp, apk]); os.remove(tmp)
subprocess.check_call(["apksigner", "sign", "--ks", E["GODOT_ANDROID_KEYSTORE_RELEASE_PATH"], "--ks-key-alias", E["GODOT_ANDROID_KEYSTORE_RELEASE_USER"], "--ks-pass", "env:GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD", apk], stderr=subprocess.DEVNULL)
print("paket %d MB -> %d MB" % (before // 1000000, os.path.getsize(apk) // 1000000))
