#!/bin/bash
# Runs on the omo machine. Gives each lane user on the lab host only its own omo key
# (mode 0600). Keys travel on standard input, never on a command line.
# Needs QSR_HOST (user@host) and QSR_SSH_KEY.
set -euo pipefail
: "${QSR_HOST:?set QSR_HOST to user@labhost}" "${QSR_SSH_KEY:?set QSR_SSH_KEY to the SSH key path}"
AUTH=${QSR_AUTH:-$HOME/.omo/agent/auth.json}
put() {
  python3 - "$AUTH" "$2" "$3" <<'PY' |
import json
import sys

auth, variable, provider = sys.argv[1:4]
with open(auth, encoding="utf-8") as fh:
    print(f"{variable}={json.load(fh)[provider]['key']}")
PY
    ssh -i "$QSR_SSH_KEY" -o BatchMode=yes "$QSR_HOST" "sudo -u $1 sh -c 'umask 077; cat > /home/$1/.config/qsr/gateway.env'"
  echo "$1: $2 written"
}
put qsr-claude ANTHROPIC_API_KEY anthropic
put qsr-gemini GEMINI_API_KEY google
