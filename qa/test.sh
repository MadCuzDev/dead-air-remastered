#!/bin/bash
set -eu
godot --headless --path game --script ../tests.gd
pids=()
for u in host alpha beta charlie; do
 timeout 30 godot --headless --path game --max-fps 60 --script ../qa/session.gd -- "$u" fourtest &
 pids+=($!)
 sleep .85
done
for p in "${pids[@]}"; do wait "$p"; done
