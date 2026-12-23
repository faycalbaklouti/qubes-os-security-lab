#!/bin/bash
set -u
SVC="<lanes>/qubeswave/trees/r44/qubes-app-linux-split-gpg/qubes.GpgImportKey.service"
echo "=== [Lead 9] r44 script verbatim ==="
cat "$SVC"
echo "r43 split-gpg dir exists: $(test -d <lanes>/qubeswave/trees/r43/qubes-app-linux-split-gpg && echo YES || echo NO)"
TMP=$(mktemp -d /tmp/lead09-XXXXXX)
trap 'gpgconf --homedir "$TMP/vault" --kill gpg-agent 2>/dev/null || true; gpgconf --homedir "$TMP/atk" --kill gpg-agent 2>/dev/null || true; rm -rf "$TMP"' EXIT
mkdir -p "$TMP/atk" "$TMP/vault"
chmod 700 "$TMP/atk" "$TMP/vault"

GNUPGHOME="$TMP/atk" gpg2 --batch --passphrase "testpass123" --pinentry-mode loopback --quick-generate-key "SPOOFED VAULT PROMPT: Enter Vault Master Password <<redacted-email>>" default default never >/dev/null 2>&1
GNUPGHOME="$TMP/atk" gpg2 --batch --passphrase "testpass123" --pinentry-mode loopback --export-secret-keys --armor "<redacted-email>" > "$TMP/protected_sec.asc" 2>/dev/null

GNUPGHOME="$TMP/atk" gpg2 --batch --passphrase "" --pinentry-mode loopback --quick-generate-key "Unprotected Attacker Key <<redacted-email>>" default default never >/dev/null 2>&1
GNUPGHOME="$TMP/atk" gpg2 --batch --passphrase "" --pinentry-mode loopback --export-secret-keys --armor "<redacted-email>" > "$TMP/unprotected_sec.asc" 2>/dev/null

GNUPGHOME="$TMP/atk" gpg2 --batch --passphrase "" --pinentry-mode loopback --quick-generate-key "Benign Colleague <<redacted-email>>" default default never >/dev/null 2>&1
GNUPGHOME="$TMP/atk" gpg2 --batch --export --armor "<redacted-email>" > "$TMP/benign_pub.asc" 2>/dev/null

cat > "$TMP/fake-pinentry.py" <<'PY'
#!/usr/bin/python3
import sys, os
logf = open(os.environ.get("PINENTRY_LOG", "/tmp/pinentry.log"), "a")
logf.write("PINENTRY_INVOKED\n")
logf.flush()
sys.stdout.write("OK ready\n")
sys.stdout.flush()
for line in sys.stdin:
    line = line.rstrip("\r\n")
    logf.write(f"ASSUAN_CMD: {line}\n")
    logf.flush()
    if line == "GETPIN":
        sys.stdout.write("ERR 83886179 Operation cancelled\n")
    elif line == "BYE":
        sys.stdout.write("OK closing\n")
        sys.stdout.flush()
        break
    else:
        sys.stdout.write("OK\n")
    sys.stdout.flush()
logf.close()
PY
chmod +x "$TMP/fake-pinentry.py"
cat > "$TMP/pinentry-wrapper.sh" <<EOF
#!/bin/sh
export PINENTRY_LOG="$TMP/pinentry.log"
exec "$TMP/fake-pinentry.py" "\$@"
EOF
chmod +x "$TMP/pinentry-wrapper.sh"
printf "pinentry-program %s\n" "$TMP/pinentry-wrapper.sh" > "$TMP/vault/gpg-agent.conf"
GNUPGHOME="$TMP/vault" gpgconf --launch gpg-agent

echo "=== [9A] Unmodified qubes.GpgImportKey.service with passphrase-protected secret key ==="
: > "$TMP/pinentry.log"
GNUPGHOME="$TMP/vault" sh "$SVC" < "$TMP/protected_sec.asc" 2>&1
echo "rc=$?"
echo "--- pinentry.log ---"
cat "$TMP/pinentry.log"

echo "=== [9B] Control: hardened gpg2 --no-tty --batch --pinentry-mode=cancel --disable-dirmngr --photo-viewer=/bin/true --import ==="
: > "$TMP/pinentry.log"
GNUPGHOME="$TMP/vault" /usr/bin/gpg2 --no-tty --batch --pinentry-mode=cancel --disable-dirmngr --photo-viewer=/bin/true --import < "$TMP/protected_sec.asc" 2>&1
echo "rc=$?"
echo "--- pinentry.log (expected empty) ---"
cat "$TMP/pinentry.log"; echo "(bytes=$(wc -c < "$TMP/pinentry.log"))"

echo "=== [9C] Unmodified qubes.GpgImportKey.service with bundled benign pubkey + unprotected secret key ==="
cat "$TMP/benign_pub.asc" "$TMP/unprotected_sec.asc" | GNUPGHOME="$TMP/vault" sh "$SVC" 2>&1
echo "rc=$?"
echo "--- VaultVM secret keys after qubes.GpgImportKey ---"
GNUPGHOME="$TMP/vault" gpg2 --list-secret-keys --with-colons 2>&1 | grep -E "^(sec|uid):"
