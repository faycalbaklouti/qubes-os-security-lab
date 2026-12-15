#!/bin/bash
set -u
echo "== $(date -u +%FT%TZ) policy check for qubes-gui-daemon#195 in $(cat /etc/fedora-release), $(rpm -q selinux-policy-targeted selinux-policy-devel policycoreutils | tr '\n' ' ')"
dnf install -y -q setools-console >/dev/null 2>&1 && echo "setools: $(rpm -q setools-console)"
src=/w/src/qubes-gui-daemon
cd /w/sel
for ref in main pr-195 w2a/195; do
    d=/w/sel/${ref//\//_}
    rm -rf "$d"; mkdir -p "$d"
    git -C "$src" archive "origin/$ref" selinux | tar -x -C "$d"
    make -s -C "$d/selinux" -f /usr/share/selinux/devel/Makefile qubes-gui-daemon.pp > "$d/make.log" 2>&1 || { echo "build $ref FAILED"; cat "$d/make.log"; }
    /usr/libexec/selinux/hll/pp "$d/selinux/qubes-gui-daemon.pp" "$d/module.cil"
    echo "-- $ref $(git -C "$src" rev-parse --short "origin/$ref"): module.cil $(sha256sum "$d/module.cil" | cut -c1-16), $(wc -l < "$d/module.cil") lines"
done
echo "-- CIL diff PR head (pr-195) vs revision (w2a/195):"
diff /w/sel/pr-195/module.cil /w/sel/w2a_195/module.cil && echo "   identical"
echo "-- CIL diff main vs revision (w2a/195):"
diff /w/sel/main/module.cil /w/sel/w2a_195/module.cil | head -40
mkdir -p /w/sel/misc && cp /w/misc/qubes-misc.te /w/misc/qubes-misc.fc /w/sel/misc/
make -s -C /w/sel/misc -f /usr/share/selinux/devel/Makefile qubes-misc.pp > /w/sel/misc/make.log 2>&1 || { echo "qubes-misc build FAILED"; cat /w/sel/misc/make.log; }
pol() { ls /etc/selinux/targeted/policy/policy.* | tail -1; }
tt() { sesearch --type_trans -s xserver_t -t qubes_var_run_t "$(pol)" 2>&1 | grep -c qubes_gui_shmid_t; }
echo "== store without qubes-misc (as in dom0)"
for ref in main pr-195 w2a/195; do
    d=/w/sel/${ref//\//_}
    out=$(semodule -X 200 -i "$d/selinux/qubes-gui-daemon.pp" 2>&1); rc=$?
    echo "-- semodule -i $ref: exit $rc ${out:+| $(echo "$out" | tr '\n' ' ' | cut -c1-200)}"
    semodule -l | grep -q '^qubes-gui-daemon$' && { echo "   module in store: yes"; semodule -X 200 -r qubes-gui-daemon >/dev/null 2>&1; } || echo "   module in store: no"
done
echo "== store with qubes-misc (as in a qube or GUI domain)"
semodule -X 200 -i /w/sel/misc/qubes-misc.pp && echo "-- qubes-misc installed"
for ref in main pr-195 w2a/195; do
    d=/w/sel/${ref//\//_}
    out=$(semodule -X 200 -i "$d/selinux/qubes-gui-daemon.pp" 2>&1); rc=$?
    echo "-- semodule -i $ref: exit $rc ${out:+| $(echo "$out" | tr '\n' ' ' | cut -c1-200)}"
    echo "   module in store: $(semodule -l | grep -c '^qubes-gui-daemon$'), xserver_t -> qubes_gui_shmid_t type transitions in qubes_var_run_t: $(tt)"
    sesearch --type_trans -s xserver_t -t qubes_var_run_t "$(pol)" 2>&1 | grep qubes_gui_shmid_t | sed 's/^/     /'
    cp "$(pol)" "$d/policy.with-misc"
    semodule -X 200 -r qubes-gui-daemon >/dev/null 2>&1
done
echo "-- binary policy with qubes-misc: main vs revision: $(cmp -s /w/sel/main/policy.with-misc /w/sel/w2a_195/policy.with-misc && echo identical || echo differs); PR head vs revision: $(cmp -s /w/sel/pr-195/policy.with-misc /w/sel/w2a_195/policy.with-misc && echo identical || echo differs)"
