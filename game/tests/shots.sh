#!/bin/sh
# Kullanım: SHOTS=/klasör sh tests/shots.sh
cd "$(dirname "$0")/.." && exec timeout ${T:-70} xvfb-run -a -s "-screen 0 1100x2000x24" godot --path . --audio-driver Dummy --rendering-driver opengl3 --fixed-fps 60 --resolution ${RES:-540x1100} res://tests/shots.tscn
