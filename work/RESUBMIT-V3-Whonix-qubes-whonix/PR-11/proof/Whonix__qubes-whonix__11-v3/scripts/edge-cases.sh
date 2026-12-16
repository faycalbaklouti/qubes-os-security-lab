#!/bin/bash
## Edge cases for replace-ips, run as root inside a throwaway Debian trixie
## container. Usage: edges.sh <path to replace-ips under test>
## Each case starts from a clean /home/user and a fresh root-owned victim
## file, runs the real script once (10 s timeout), then checks the result.
set -u
script="$1"
export PATH="/stub:$PATH"
mkdir -p /stub /usr/share/anon-ws-base-files
touch /usr/share/anon-ws-base-files/workstation
cat > /stub/qubesdb-read <<'EOF'
#!/bin/sh
case "$1" in
  /qubes-ip) echo 10.137.0.231 ;;
  /qubes-gateway) echo 10.137.0.25 ;;
  *) echo "Failed to read $1" >&2; exit 1 ;;
esac
EOF
chmod 755 /stub/qubesdb-read
id user >/dev/null 2>&1 || useradd -m -u 1000 user
id sysmaint >/dev/null 2>&1 || useradd -m -u 1001 sysmaint

pass=0; fail=0
victim_text='root-secret-header
default_ws = 10.152.152.11'

reset() {
  rm -rf /home/user/.xchat2 /home/user/.config /var/cache/qubes-whonix \
    /root/victim /etc/victimdir /home/sysmaint/victimdir /home/user/realdir
  printf '%s\n' "$victim_text" > /root/victim; chmod 600 /root/victim
  mkdir -p /home/user/.config; chown user:user /home/user/.config
}
as_user() { runuser -u user -- sh -c "$1"; }
run() {
  timeout 10 python3 -Bsu "$script" > /tmp/out.log 2>&1
  echo $?
}
check() {  ## check <name> <condition>
  if eval "$2"; then echo "PASS: $1"; pass=$((pass+1));
  else echo "FAIL: $1"; fail=$((fail+1)); fi
}
victim_unchanged='[ "$(cat /root/victim)" = "$victim_text" ]'

reset
as_user 'mkdir ~/.xchat2 && printf "default_ws = 10.152.152.11\n" > ~/.xchat2/xchat.conf'
rc=$(run)
check "regular user file is updated" \
  '[ $rc = 0 ] && grep -q "default_ws = 10.137.0.231" /home/user/.xchat2/xchat.conf && [ "$(stat -c %U /home/user/.xchat2/xchat.conf)" = user ]'

reset
as_user 'mkdir ~/.xchat2 && ln -s /root/victim ~/.xchat2/xchat.conf'
rc=$(run)
check "symlink to a root-owned file is not followed" "[ \$rc = 0 ] && $victim_unchanged"

reset
as_user 'mkdir ~/.config/hexchat && mkfifo ~/.config/hexchat/hexchat.conf'
rc=$(run)
check "FIFO does not block the script (rc=$rc)" '[ $rc = 0 ]'

reset
mkdir /etc/victimdir; cp -p /root/victim /etc/victimdir/xchat.conf
as_user 'ln -s /etc/victimdir ~/.xchat2'
rc=$(run)
check "symlinked parent directory to a root-owned file is refused" \
  '[ $rc = 0 ] && [ "$(cat /etc/victimdir/xchat.conf)" = "$victim_text" ]'

reset
mkdir /home/user/.xchat2; chown user:user /home/user/.xchat2
ln /root/victim /home/user/.xchat2/xchat.conf
rc=$(run)
check "hard link to a root-owned file is refused" "[ \$rc = 0 ] && $victim_unchanged"

reset
mkdir -m 755 /home/sysmaint/victimdir
printf '%s\n' "$victim_text" > /home/sysmaint/victimdir/xchat.conf
chown -R sysmaint:sysmaint /home/sysmaint/victimdir
chmod 666 /home/sysmaint/victimdir/xchat.conf
as_user 'ln -s /home/sysmaint/victimdir ~/.xchat2'
rc=$(run)
check "file of another account (sysmaint) via symlinked directory is refused" \
  '[ $rc = 0 ] && [ "$(cat /home/sysmaint/victimdir/xchat.conf)" = "$victim_text" ]'

reset
as_user 'mkdir ~/realdir && printf "default_ws = 10.152.152.11\n" > ~/realdir/xchat.conf && ln -s ~/realdir ~/.xchat2'
rc=$(run)
check "symlinked directory to the user's own file is still updated" \
  '[ $rc = 0 ] && grep -q "default_ws = 10.137.0.231" /home/user/realdir/xchat.conf'

reset
printf 'header \377\376\ndefault_ws = 10.152.152.11\n' > /root/victim8
chmod 600 /root/victim8; sum8=$(sha256sum < /root/victim8)
as_user 'mkdir ~/.xchat2 && ln -s /root/victim8 ~/.xchat2/xchat.conf'
rc=$(run)
check "symlink to a root-owned non-UTF-8 file leaves it intact" \
  '[ $rc = 0 ] && [ "$(sha256sum < /root/victim8)" = "$sum8" ]'
rm -f /root/victim8

reset
rc=$(run)
check "missing files are skipped and not created" \
  '[ $rc = 0 ] && grep -q "INFO: END" /tmp/out.log && [ ! -e /home/user/.xchat2/xchat.conf ] && [ ! -e /home/user/.config/hexchat/hexchat.conf ]'

if grep -q '^def open_config_file' "$script"; then
  reset
  as_user 'mkdir ~/.xchat2 ~/.config/hexchat && ln -s /root/victim ~/.xchat2/xchat.conf && mkfifo ~/.config/hexchat/hexchat.conf && printf x > ~/.config/ok.conf'
  ln /root/victim /home/user/.config/hard.conf
  fds=$(python3 - "$script" <<'PY'
import importlib.machinery, importlib.util, os, sys
loader = importlib.machinery.SourceFileLoader("replace_ips", sys.argv[1])
spec = importlib.util.spec_from_loader("replace_ips", loader)
mod = importlib.util.module_from_spec(spec)
loader.exec_module(mod)
before = len(os.listdir("/proc/self/fd"))
for path, mode in [("/home/user/.xchat2/xchat.conf", "r"),
                   ("/home/user/.config/hexchat/hexchat.conf", "r"),
                   ("/home/user/.config/hexchat/hexchat.conf", "w"),
                   ("/home/user/.config/hard.conf", "w")]:
    try:
        open(path, mode, encoding="utf-8", opener=mod.open_config_file)
        print("ACCEPTED", path)
    except OSError:
        pass
with open("/home/user/.config/ok.conf", "r", encoding="utf-8",
          opener=mod.open_config_file) as f:
    f.read()
print(before, len(os.listdir("/proc/self/fd")))
PY
)
  check "no descriptor left open after refusals and a success ($fds)" \
    '[ "$(echo "$fds" | wc -l)" = 1 ] && [ "$(echo $fds | cut -d" " -f1)" = "$(echo $fds | cut -d" " -f2)" ]'
  check "refused write leaves the hard-linked root file intact" "$victim_unchanged"
fi

echo "SUMMARY: $pass passed, $fail failed"
