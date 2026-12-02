#!/bin/bash
# new-space.sh — focus the first empty AeroSpace workspace (1-9), so the
# workspace launchers never land on a workspace that already has windows.
for n in 1 2 3 4 5 6 7 8 9; do
  if [ -z "$(aerospace list-windows --workspace "$n" 2>/dev/null)" ]; then
    exec aerospace workspace "$n"
  fi
done
echo "new-space.sh: workspaces 1-9 are all in use" >&2
exit 1
