#!/bin/sh
# Runs the three difficulties side by side and prints the merged report.
# Set GODOT to the console binary if godot is not on PATH.
G="${GODOT:-godot}"
cd "$(dirname "$0")/.." && mkdir -p build
for d in 0 1 2; do "$G" --headless --path . -s tests/balance.gd -- --detail --only=$d > build/balance-$d.tmp 2>&1 & done
wait
for d in 0 1 2; do grep -v "^Godot\|^$" build/balance-$d.tmp; rm build/balance-$d.tmp; done
