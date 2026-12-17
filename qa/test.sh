#!/bin/bash
set -eu
godot --headless --path game --script ../tests.gd
godot --headless --path game --script ../qa/compile.gd
godot --headless --path game --script ../qa/difficulty.gd
godot --headless --path game --script ../qa/weaver.gd
godot --headless --path game --script ../qa/coat.gd
godot --headless --path game --script ../qa/legs.gd
godot --headless --path game --script ../qa/footfalls.gd
godot --headless --path game --script ../qa/surfaces.gd
pids=()
for u in host alpha beta charlie; do
 timeout 30 godot --headless --path game --max-fps 60 --script ../qa/session.gd -- "$u" fourtest &
 pids+=($!)
 sleep .85
done
for p in "${pids[@]}"; do wait "$p"; done
timeout 25 godot --headless --path game --max-fps 60 --script ../qa/session.gd -- host late &
host_pid=$!
sleep 1
timeout 25 godot --headless --path game --max-fps 60 --script ../qa/session.gd -- peer late
wait "$host_pid"
