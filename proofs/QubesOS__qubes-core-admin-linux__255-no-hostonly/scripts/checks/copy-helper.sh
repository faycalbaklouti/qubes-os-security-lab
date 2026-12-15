#!/bin/bash
# The hostonly branch's helper call, run with dracut 103's own functions in a Fedora 41
# container: file present, file missing, and file unreadable (dracut run by a normal user).
# /etc/lvm/devices is 0700 and system.devices 0600, as the lvm2 package and LVM create them in dom0.
set -u
dnf -q -y install dracut util-linux >/dev/null 2>&1
rpm -q dracut
mkdir -p -m 0700 /etc/lvm/devices
printf 'VERSION=1.1.1\nIDTYPE=crypt_uuid IDNAME=CRYPT-LUKS2-0123456789abcdef0123456789abcdef-luks-01234567-89ab-cdef-0123-456789abcdef\n' > /etc/lvm/devices/system.devices
chmod 0600 /etc/lvm/devices/system.devices
useradd -m builder
cat > /usr/local/bin/try-copy <<'EOF'
#!/bin/bash
export dracutbasedir=/usr/lib/dracut
initdir=$(mktemp -d)
export initdir
mkdir -p "$initdir/lib/dracut"
hostonly=-h
. /usr/lib/dracut/dracut-init.sh > /dev/null 2>&1
inst_multiple -H -o "$1"
echo "exit status of inst_multiple -H -o $1: $?"
(cd "$initdir" && find . -type f | sort | while read -r f; do echo "$f$([ "$f" = ./lib/dracut/hostonly-files ] && echo ": $(cat "$f")")"; done)
EOF
chmod 0755 /usr/local/bin/try-copy
echo "== as root, the file exists"; try-copy /etc/lvm/devices/system.devices 2>&1
echo "== as root, the file doesn't exist"; try-copy /etc/lvm/devices/no-such-file 2>&1
echo "== as a normal user, who can't read /etc/lvm/devices"; runuser -u builder -- try-copy /etc/lvm/devices/system.devices 2>&1
stat -c '%a %U %n' /etc/lvm/devices /etc/lvm/devices/system.devices
rpm -q --qf '[%{FILEMODES:perms} %{FILENAMES}\n]' lvm2 2>/dev/null | grep -E '/etc/lvm/devices$' || dnf -q repoquery --qf '%{name}-%{version}' lvm2 2>/dev/null | head -1
echo "== not dom0's layout: the directory opened to everyone (chmod 0755), as a normal user"
chmod 0755 /etc/lvm/devices
runuser -u builder -- try-copy /etc/lvm/devices/system.devices 2>&1
chmod 0700 /etc/lvm/devices
echo COPY_HELPER_DONE
