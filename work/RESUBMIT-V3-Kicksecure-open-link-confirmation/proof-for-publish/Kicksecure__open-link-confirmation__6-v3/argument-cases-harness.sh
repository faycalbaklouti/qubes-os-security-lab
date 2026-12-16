#!/bin/bash
## scratch harness: stand-in opener records the argv it receives
set -u
apt-get update -qq >/dev/null; apt-get install -y -qq --no-install-recommends python3 >/dev/null 2>&1
mkdir -p /usr/libexec/msgcollector
ln -sf /w/helper-scripts/usr/bin/sanitize-string /usr/bin/sanitize-string
export PYTHONPATH=/w/helper-scripts/usr/lib/python3/dist-packages
printf '#!/bin/sh\necho "DIALOG type=$1 title=$2" >> /tmp/dialog.log\n' > /usr/libexec/msgcollector/generic_gui_message.py
printf '#!/bin/sh\nprintf "%%s\\n" "$@" | tr "\\n" "|" > /tmp/opener.args; echo >> /tmp/opener.args\n' > /usr/libexec/msgcollector/br_add.py
cp /usr/libexec/msgcollector/generic_gui_message.py /dev/null
cat > /usr/local/bin/fake-browser <<'EOF'
#!/bin/sh
{ printf 'argc=%s' "$#"; for a in "$@"; do printf ' [%s]' "$a"; done; echo; } >> /tmp/opener.log
EOF
chmod +x /usr/libexec/msgcollector/*.py /usr/local/bin/fake-browser
mkdir -p /home/t && cd /home/t && touch -- -file.txt && touch plain.txt
for t in "$@"; do
  S=/w/$t/usr/libexec/open-link-confirmation/open-link-confirmation
  echo "=== $t"
  while IFS= read -r line; do
    rm -f /tmp/opener.log /tmp/dialog.log
    eval "set -- $line"
    HELPER_SCRIPTS_PATH=/w/helper-scripts PATH=/w/helper-scripts/usr/bin:$PATH open_in_tool_bin=fake-browser link_confirmation_for_links=0 link_confirmation_for_files=0 bash "$S" "$@" >/dev/null 2>&1; rc=$?
    printf '%-55s rc=%s opener: %s dialog: %s\n' "$line" "$rc" "$(cat /tmp/opener.log 2>/dev/null || echo NOT-CALLED)" "$(cat /tmp/dialog.log 2>/dev/null | tr '\n' ' ' || true)"
  done <<'CASES'
-CreateProfile olc_a
https://example.org/ -CreateProfile olc_b
--new-window https://example.org/
https://example.org/a https://example.org/b
https://example.org/
-file.txt
/home/t/-file.txt
plain.txt
CASES
done
