#!/bin/bash
# E1: what does dom0's dnf5 install if the files in /var/lib/qubes/updates/rpm are replaced
# (by a second qubes.ReceiveUpdates call from the UpdateVM) while dnf waits at "Is this ok [y/N]"?
. /work/common.sh
rpm -q rpm dnf5 libdnf5 createrepo_c librepo
V1=$(mkpkg victim 1.0 1); V2=$(mkpkg victim 2.0 1); V05=$(mkpkg victim 0.5 1); EV=$(mkpkg other 9.0 1)
rpm -i $V1
U=/var/lib/qubes/updates
run_case() { # $1 = case name, $2 = file to swap in, $3 = regenerate repodata? (yes/no)
  echo "=================== CASE $1 ==================="
  rm -rf $U/rpm $U/repodata /var/cache/libdnf5/*; mkdir -p $U/rpm
  rpm -q victim >/dev/null 2>&1 && rpm -e victim; rpm -q other >/dev/null 2>&1 && rpm -e other; rpm -i $V1
  cp $V2 $U/rpm/victim-2.0-1.noarch.rpm
  createrepo_c -q $U
  echo "[before] installed: $(rpm -q victim)  file sha256: $(sha256sum < $U/rpm/victim-2.0-1.noarch.rpm | cut -c1-16)"
  rm -f /tmp/in; mkfifo /tmp/in
  ( dnf upgrade < /tmp/in > /tmp/dnf.out 2>&1; echo "dnf exit code: $?" >> /tmp/dnf.out ) &
  exec 7>/tmp/in
  for i in $(seq 100); do grep -q "Is this ok" /tmp/dnf.out 2>/dev/null && break; sleep 0.2; done
  echo "--- dnf output up to the prompt ---"; cat /tmp/dnf.out; echo
  echo "--- [swap] while dnf waits: replace the file content with $(rpm -qp --qf '%{NEVRA}' $2) (validly signed), repodata regenerated: $3 ---"
  cp $2 $U/rpm/.tmp.rpm; mv $U/rpm/.tmp.rpm $U/rpm/victim-2.0-1.noarch.rpm
  [ "$3" = yes ] && { rm -rf $U/repodata; createrepo_c -q $U; }
  echo y >&7; exec 7>&-
  wait
  echo "--- dnf output after answering y ---"; sed -n '/Is this ok/,$p' /tmp/dnf.out
  echo "[after] installed: $(rpm -q victim other 2>&1 | tr '\n' ' ')  /usr/share/victim/version: $(cat /usr/share/victim/version 2>&1)"
}
run_case "A: no swap (control)" $V2 no
run_case "B: swap to older signed build victim-0.5, old repodata" $V05 no
run_case "C: swap to older signed build victim-0.5, repodata regenerated" $V05 yes
run_case "D: swap to a different signed package other-9.0, old repodata" $EV no
echo "=================== where dnf5 reads packages from ==================="
ls -la /var/cache/libdnf5/*/packages 2>&1 | head
