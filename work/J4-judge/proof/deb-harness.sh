#!/bin/sh
# Harness (NOT a live Qubes test): Debian 13 container, no SELinux. Runs src/start-agent from main and from main + fix
# as root, with a stub qubesdb-read, and checks that the per-key options are applied in both.
export DEBIAN_FRONTEND=noninteractive
apt-get -qq update >/dev/null 2>&1; apt-get -qq install -y openssh-client socat procps >/dev/null 2>&1
. /etc/os-release; echo "$PRETTY_NAME, $(dpkg-query -W -f='${Package} ${Version}' openssh-client), sh -> $(readlink -f /bin/sh), SELinux: $( [ -d /sys/fs/selinux ] && cat /sys/fs/selinux/enforce 2>/dev/null || echo none)"
useradd -m user; printf '#!/bin/sh\necho user\n' > /usr/bin/qubesdb-read; chmod +x /usr/bin/qubesdb-read
runuser -u user -- sh -c 'mkdir -m 0700 -p ~/.ssh/identities.d/work && cd ~/.ssh/identities.d/work && ssh-keygen -q -t ed25519 -N "" -C confirm-each-use -f id_confirm && ssh-keygen -q -t ed25519 -N "" -C lifetime-5s -f id_life && ssh-keygen -q -t ed25519 -N "" -C no-options -f id_plain && echo "-c" > id_confirm.ssh-add-option && echo "-t 5" > id_life.ssh-add-option'
for v in main fix; do
  echo "### start-agent from $v"
  sh /lane/$v/src/start-agent work & sleep 3
  runuser -u user -- env SSH_AUTH_SOCK=/run/split-ssh/work.sock sh -c 'cd ~; echo hello > m; echo "after 3 s:"; ssh-add -l; for k in confirm plain; do rm -f m.sig; ssh-keygen -Y sign -f ~/.ssh/identities.d/work/id_$k.pub -n j4 m >/dev/null 2>&1; [ -s m.sig ] && echo "  id_$k: signed" || echo "  id_$k: refused"; done; sleep 5; echo "after 8 s:"; ssh-add -l'
  pkill -x ssh-agent; sleep 1
done
