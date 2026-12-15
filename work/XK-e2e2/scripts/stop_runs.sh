#!/bin/bash
R=/srv/qubes-lab/runs/completion-20261212
for name in "$@"; do
  for p in $(pgrep -f "^/bin/bash scripts/[a-z_]*.sh $name "); do [ "$p" != "$$" ] && kill "$p"; done
  [ -f "$R/XK-e2e/vm/runs/$name/serial.log" ] && cp "$R/XK-e2e/vm/runs/$name/serial.log" "$R/XK-e2e2/stopped-$name-serial.log"
  "$R/XK-e2e/scripts/vm_ctl.sh" stop "$name"
done
