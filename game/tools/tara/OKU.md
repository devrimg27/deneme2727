# Takılma taraması

Telefonda bir malzeme ilk kez çizilince ekran kartı onun programını hazırlar (Galaxy A14'te tanesi yaklaşık 170 ms takılma).
`dinle.c` oyunun hazırladığı her programı `GLD|sıra süre` diye yazar; `LAB|` satırlarından sonra gelen her GLD bir takılmadır.

    gcc -shared -fPIC -O1 -o /tmp/dinle.so tools/tara/dinle.c -ldl
    mkdir -p /tmp/gld /tmp/bos
    XDG_DATA_HOME=/tmp/bos LAB_RAM=3.7 LAB=1 LAB_HIZ=0.3 xvfb-run -a env GLD=/tmp/gld LD_PRELOAD=/tmp/dinle.so \
      godot --path . --audio-driver Dummy --rendering-driver opengl3 --resolution 480x220

`S=/tmp python3 tools/tara/kim.py <ilk> <son>` hangi malzemenin hangi hâli olduğunu söyler.
Çözüm yeri: `scripts/main.gd` içindeki `_isit` ve `_giydir`.
