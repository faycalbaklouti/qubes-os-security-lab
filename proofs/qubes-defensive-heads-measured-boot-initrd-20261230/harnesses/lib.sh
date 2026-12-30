## Helpers for the harnesses. Sourced inside sandbox.sh.
## A harness prints "PASS ..." lines for what is right and "FAIL ..." lines for
## what is wrong, and exits with the number of failures (0 = nothing wrong).

FAILS=0
pass() { echo "PASS $*"; }
fail() { echo "FAIL $*"; FAILS=$((FAILS + 1)); }
finish() { echo "result: $FAILS failure(s)"; [ "$FAILS" -eq 0 ]; exit; }
check() { # check LABEL CMD...: the command must succeed
	local label="$1"; shift
	if "$@"; then pass "$label"; else fail "$label"; fi
}

## The board configuration the scripts read as /tmp/config
write_config() { printf 'export %s\n' "$@" > /tmp/config; }

## A stub program in PATH that appends its argument list to $WORK/calls.log
stub_logging() {
	local name
	for name in "$@"; do
		printf '#!/bin/bash\necho "%s $*" >> "$WORK/calls.log"\nexit 0\n' "$name" > "$WORK/stubs/$name"
		chmod +x "$WORK/stubs/$name"
	done
}

## Hardware that the scripts would ask for: a smartcard PIN and the /boot device
override_hardware_functions() {
	cat >> /etc/functions.sh <<'EOF'
confirm_gpg_card() { :; }
assert_signable() { :; }
EOF
}

## A throwaway GPG key that the scripts use as the owner key
make_owner_key() {
	export GNUPGHOME="$WORK/gnupg"
	mkdir -m 700 "$GNUPGHOME"
	gpg --batch --quiet --generate-key >/dev/null 2>&1 <<'EOF'
%no-protection
Key-Type: EDDSA
Key-Curve: ed25519
Name-Real: Heads Test Owner
Name-Email: owner@example.invalid
Expire-Date: 0
%commit
EOF
	: > /tmp/secret/gpg_pin
}
