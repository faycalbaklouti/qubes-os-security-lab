#!/bin/sh
# Harness only (not a Qubes test): the three variants of the option-file block, run as an unprivileged user
# so that mode 000 makes a file unreadable. Prints what ssh-add would get and the exit status.
set -u
T=$(mktemp -d /tmp/rc-splitssh-sem.XXXXXX)
chmod 755 "$T"
mk() { : > "$T/id_missing"; : > "$T/id_ok"; echo '-c' > "$T/id_ok.ssh-add-option"; : > "$T/id_bad"; echo '-c' > "$T/id_bad.ssh-add-option"; chmod 000 "$T/id_bad.ssh-add-option"; : > "$T/id_dir"; mkdir "$T/id_dir.ssh-add-option"; }
mk; chown -R nobody "$T"
cat > "$T/main.sh" <<'EOF'
set -eu
key="$1"
opts=""
if [ -r "${key}.ssh-add-option" ]; then
    opts=$(cat -- "${key}.ssh-add-option")
fi
echo "ssh-add [$opts] $(basename "$key")"
EOF
cat > "$T/prhead.sh" <<'EOF'
set -eu
key="$1"
opts=$(cat -- "${key}.ssh-add-option" 2>/dev/null || true)
echo "ssh-add [$opts] $(basename "$key")"
EOF
cat > "$T/new.sh" <<'EOF'
set -eu
key="$1"
opts=""
if [ -e "${key}.ssh-add-option" ]; then
    opts=$(cat -- "${key}.ssh-add-option")
fi
echo "ssh-add [$opts] $(basename "$key")"
EOF
chmod 644 "$T"/*.sh
for shl in "dash" "bash --posix"; do
  for v in main prhead new; do
    for k in id_missing id_ok id_bad id_dir; do
      out=$(runuser -u nobody -- $shl "$T/$v.sh" "$T/$k" 2>&1); rc=$?
      printf '%-13s %-7s %-11s rc=%s  %s\n' "$shl" "$v" "$k" "$rc" "$(echo "$out" | sed "s|$T/||g" | tr '\n' ' ')"
    done
  done
done
chmod -R u+rwx "$T" 2>/dev/null; rm -rf "$T"
