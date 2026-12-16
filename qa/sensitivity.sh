#!/bin/bash
set -eu
testdir=$(mktemp -d)
trap 'rm -rf "$testdir"' EXIT
export XDG_DATA_HOME="$testdir" DEAD_AIR_TEST=1
for mode in control verify; do
 godot --headless --path game --script ../qa/sensitivity.gd -- "$mode"
done
