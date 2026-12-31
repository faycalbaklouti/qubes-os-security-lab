#!/bin/bash
## Stand-in for the msgcollector dialog: records the title and the kind of
## buttons and answers Yes.
printf '%s|%s\n' "$2" "${5:-}" >> "$LOG_DIR/dialogs"
[ "${5:-}" != yesno ] || printf '%s\n' 16384
