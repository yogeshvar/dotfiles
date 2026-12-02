#!/bin/bash
# ensure-space.sh N [--focus] — AeroSpace workspaces are virtual and always
# exist, so this only focuses N when --focus is given. Kept so older callers
# (workspace-*.sh, muscle memory) keep working.
target="$1"
mode="$2"
if [ -z "$target" ]; then
  echo "usage: ensure-space.sh <workspace-number> [--focus]" >&2
  exit 1
fi
if [ "$mode" = "--focus" ]; then
  aerospace workspace "$target"
fi
