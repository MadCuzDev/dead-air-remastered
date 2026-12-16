#!/bin/bash
for u in host peer; do
 timeout 90 godot --headless --path game --max-fps 120 --time-scale 1.6 --script ../qa/session.gd -- $u runbot >"$u.dual" 2>&1 &
 sleep 1.3
done
wait
tail -n 8 host.dual peer.dual
