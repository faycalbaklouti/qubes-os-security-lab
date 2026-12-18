# Runs in the vault as root (Fedora): labels, the exec records of the audit watch, AVC denials this boot, and a
# probe: a Python script at the lib_t path run by systemd as root, then the same through runuser as the user.
command -v ausearch >/dev/null || { echo "no SELinux tools in this template"; exit 0; }
echo "getenforce: $(getenforce)"
echo "\$ ls -Z /usr/lib/split-ssh/* /usr/bin/runuser /usr/bin/python3 /usr/bin/ssh-add"
ls -Z /usr/lib/split-ssh/* /usr/bin/runuser /usr/bin/python3 /usr/bin/ssh-add
echo "\$ auditctl -l   (the exec watch installed at boot)"
auditctl -l
echo "\$ ausearch -k rvss: execve records of the watched files (comm, exe, subject domain), counted"
ausearch -k rvss 2>/dev/null | grep -E '^type=SYSCALL' | grep -oE '(comm|exe|subj)=[^ ]+' | paste -d' ' - - - | sort | uniq -c
echo "\$ ausearch -m avc -ts boot: AVC denials this boot: $(ausearch -m avc -ts boot 2>/dev/null | grep -c denied)"
ausearch -m avc -ts boot 2>/dev/null | grep denied | sed 's/^.*avc:/  avc:/; s/ pid=[0-9]*//; s/ ino=[0-9]*//' | sort | uniq -c
echo "\$ probe: /usr/lib/split-ssh/rvss-probe opens an option file and prints its own domain (output in the journal)"
cat > /usr/lib/split-ssh/rvss-probe <<'EOF'
#!/usr/bin/python3
import sys
print("domain:", open("/proc/self/attr/current").read().strip(), flush=True)
try:
    with open(sys.argv[1], "rb") as f:
        print("read ok:", f.read().split(), flush=True)
except OSError as e:
    print("read failed:", e.filename, e.strerror, flush=True)
EOF
chmod 755 /usr/lib/split-ssh/rvss-probe; restorecon /usr/lib/split-ssh/rvss-probe
ls -Z /usr/lib/split-ssh/rvss-probe
O=/home/user/.ssh/identities.d/work/id_life.ssh-add-option
echo "\$ systemd-run --wait --unit rvss-probe-root /usr/lib/split-ssh/rvss-probe $O   (as systemd starts a service: root)"
systemd-run --quiet --wait --unit rvss-probe-root /usr/lib/split-ssh/rvss-probe "$O"
journalctl -o cat -u rvss-probe-root --no-pager | grep -E '^(domain|read)' | sed 's/^/  /'
echo "\$ systemd-run --wait --unit rvss-probe-user runuser -u user -- /usr/lib/split-ssh/rvss-probe $O   (the way start-agent runs load-keys)"
systemd-run --quiet --wait --unit rvss-probe-user runuser -u user -- /usr/lib/split-ssh/rvss-probe "$O"
journalctl -o cat -u rvss-probe-user --no-pager | grep -E '^(domain|read)' | sed 's/^/  /'
sleep 1
echo "AVC denials of the probe:"
ausearch -m avc -ts recent -c rvss-probe 2>/dev/null | grep denied | sed 's/^.*avc:/  avc:/; s/ pid=[0-9]*//; s/ ino=[0-9]*//'
rm -f /usr/lib/split-ssh/rvss-probe
