#!/bin/bash
# Ekran istemeyen bütün testler. Kullanım: bash tests/hepsi.sh   (JOBS=3: aynı anda kaç test)
# GitHub her değişiklikte bunu çalıştırır: .github/workflows/test.yml
cd "$(dirname "$0")/.." || exit 1
GODOT=${GODOT:-godot}
OUT=$(mktemp -d)
export GODOT OUT
one() {
	name=$1
	case $name in
		kurallar|mezat|dikkatli|orta|dikkatsiz|para) scene=tests; export PART=$name ;;
		*) scene=$name ;;
	esac
	start=$SECONDS
	timeout 600 "$GODOT" --headless --path . --fixed-fps 60 "res://tests/$scene.tscn" > "$OUT/$name.log" 2>&1 &
	pid=$!
	# Testin kendisi okunamıyorsa sahne sonsuza dek boş döner: bekleme.
	sleep 12
	grep -q "Failed to load script" "$OUT/$name.log" && kill $pid
	wait $pid
	code=$?
	# Kod hatası testi durdurmasa da hatadır.
	if [ $code -eq 0 ] && ! grep -qE "SCRIPT ERROR|Parse Error|HATA[ :]" "$OUT/$name.log"; then
		echo "✅ $name ($((SECONDS - start)) sn)"
	else
		echo "❌ $name (kod $code)"
		grep -nE "SCRIPT ERROR|Parse Error|HATA[ :]|BOZUK" -A2 "$OUT/$name.log" | head -40
		tail -5 "$OUT/$name.log"
		touch "$OUT/kirik"
	fi
}
export -f one
printf '%s\n' ${TESTS:-insan bina kapak garaj fizik takla dikkatli orta kurallar traffic sollama ambulans dikkatsiz mezat para kural fren mekan dogu yon yaya engel hava yayla zirve lunapark yer inis otobus dil} | xargs -P "${JOBS:-3}" -I{} bash -c 'one {}'
if [ -e "$OUT/kirik" ]; then
	echo "SONUÇ: bozulan bir şey var. Ayrıntı: $OUT"
	exit 1
fi
rm -rf "$OUT"
echo "SONUÇ: hepsi geçti"
