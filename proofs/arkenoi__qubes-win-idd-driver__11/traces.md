<details><summary>Before (main 6fc67415): run log, bare-metal Qubes OS 4.3.2 dom0</summary>

```text
=== variant=base date=2026-12-12T09:22:19Z
b35989723993b18248be75f1a48f93637ae6a4bcf7400ea2e4dab4acba2b845a  /root/e2e/L7/ark/ark-base/10-win-idd-all.policy
3bb67cbe6df0a7108675a088125ac3af4cbc4400e6295b77349edb4c213aa384  /root/e2e/L7/ark/ark-base/12-install-policy-tagged.sh
3c3d50c278b1699938aeb06db7a5fb5938f498eaa261894fac4e2c3eb25c3c1c  /root/e2e/L7/ark/ark-base/15-install-window-screenshot-service.sh
qubes-core-dom0-4.3.53-1.fc41.noarch
qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64
xen-hypervisor-4.19.6-7.fc41.x86_64
6.18.64-1.qubes.fc41.x86_64

##### A. dom0/12-install-policy-tagged.sh (base)
/root/e2e/L7/ark/ark-base/12-install-policy-tagged.sh: line 20: -q: command not found
usage: qvm-sync-appmenus [--verbose] [--quiet] [--force-root] [--help]
                         [--version] [--force-rpc] [--regenerate-only]
                         [VMNAME]
qvm-sync-appmenus: error: refusing to run as root; add --force-root to override
/root/e2e/L7/ark/ark-base/12-install-policy-tagged.sh: line 20: vm: No such file or directory
/root/e2e/L7/ark/ark-base/12-install-policy-tagged.sh: line 20: anaconda-ks.cfg: command not found
Installed /etc/qubes/policy.d/29-win-idd-testbed.policy

Verify from e2e-l7-mgmt:  qvm-ls --tags | grep win-idd-testbed
--- A1: mgmt tags an unrelated qube (e2e-l7-victim) with win-idd-testbed
0rc=0

victim tags now: audiovm-dom0 created-by-dom0 guivm-dom0 win-idd-testbed 
--- A2: mgmt runs a shell in e2e-l7-victim through qubes.VMShell
shell in e2e-l7-victim as user
rc=0
--- A3: mgmt sets an arbitrary other tag (qwt-bench) on e2e-l7-victim
0rc=0

victim tags now: audiovm-dom0 created-by-dom0 guivm-dom0 qwt-bench win-idd-testbed 
--- A4 (regression): mgmt admits a qube it created (e2e-l7-child, tag created-by-e2e-l7-mgmt)
0rc=0

child tags now: audiovm-dom0 created-by-dom0 created-by-e2e-l7-mgmt guivm-dom0 win-idd-testbed 
shell in e2e-l7-child as user
rc=0
--- A5 (regression): mgmt removes the testbed tag from the child again
0rc=0

child tags now: audiovm-dom0 created-by-dom0 created-by-e2e-l7-mgmt guivm-dom0 

##### B. mgmt/10-win-idd-all.policy (base), installed as 30-e2e-l7-win-idd-all.policy with win-idd-mgmt -> e2e-l7-mgmt
--- B1: mgmt tags e2e-l7-victim with win-idd-testbed
0rc=0

victim tags now: audiovm-dom0 created-by-dom0 guivm-dom0 win-idd-testbed 
--- B2: mgmt sets another tag (qwt-bench) on e2e-l7-victim
0rc=0

victim tags now: audiovm-dom0 created-by-dom0 guivm-dom0 qwt-bench win-idd-testbed 
--- B3 (regression): mgmt admits its own child
0rc=0

child tags now: audiovm-dom0 created-by-dom0 created-by-e2e-l7-mgmt guivm-dom0 win-idd-testbed 

##### C. dom0/15-install-window-screenshot-service.sh (base), CALLER=win-idd-mgmt -> e2e-l7-mgmt
53c53
< CALLER=win-idd-mgmt
---
> CALLER=e2e-l7-mgmt
xwininfo: xwininfo-1.1.5-9.fc41.x86_64 (installed by this run: 1)
=== self-test ===
SKIPPED: no running qube carries the win-idd-testbed tag.
  Start one and re-run:  sudo /root/e2e/L7/ark/out-base/15.sh
  UNTESTED — do not record this install as verified.
--- C1: e2e-l7-shot is halted; mgmt asks for its windows
rc=0
drwx------ user/user         0 2026-12-12 09:22 ./
-rw------- user/user     16164 2026-12-12 09:22 ./win-0.png
-rw------- user/user       146 2026-12-12 09:22 ./manifest.txt
# target=e2e-l7-shot  rule  window-id  frame-id  title
win-0.png	title-fallback(no _QUBES_VMNAME)	0x4000003	0x9b2800	dom0 notes about e2e-l7-shot
total 28
drwx------ 2 user user  4096 Dec 12 09:22 .
drwxr-xr-x 3 root root  4096 Dec 12 09:22 ..
-rw------- 1 user user   146 Dec 12 09:22 manifest.txt
-rw------- 1 user user 16164 Dec 12 09:22 win-0.png
--- C2 (regression): start e2e-l7-shot with a real window, ask again
rc=0
drwx------ user/user         0 2026-12-12 09:23 ./
-rw------- user/user     11869 2026-12-12 09:23 ./win-0.png
-rw------- user/user       119 2026-12-12 09:23 ./manifest.txt
# target=e2e-l7-shot  rule  window-id  frame-id  title
win-0.png	_QUBES_VMNAME	0x5c00190	0x9b309d	e2e-l7-shot terminal
total 24
drwx------ 2 user user  4096 Dec 12 09:23 .
drwxr-xr-x 4 root root  4096 Dec 12 09:23 ..
-rw------- 1 user user   119 Dec 12 09:23 manifest.txt
-rw------- 1 user user 11869 Dec 12 09:23 win-0.png
=== done; policy files left: 0 rpc: 0
```
</details>

<details><summary>After (this branch 66b6a872): run log, same system</summary>

```text
=== variant=pr date=2026-12-12T09:27:35Z
4034476dc885e48834c24bfd60c1ed7eb1404868e3ac78f4c925ec30669e265b  /root/e2e/L7/ark/ark-pr/10-win-idd-all.policy
2b1165edf65bcddbee728be4c35ed33552496a1ea74d2236ebc43ea400b7234e  /root/e2e/L7/ark/ark-pr/12-install-policy-tagged.sh
23134ae7ed922aefdfd52454616fa97f92f6e325bedb46f97fd16b845ff2ba9f  /root/e2e/L7/ark/ark-pr/15-install-window-screenshot-service.sh
qubes-core-dom0-4.3.53-1.fc41.noarch
qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64
xen-hypervisor-4.19.6-7.fc41.x86_64
6.18.64-1.qubes.fc41.x86_64

##### A. dom0/12-install-policy-tagged.sh (pr)
/root/e2e/L7/ark/ark-pr/12-install-policy-tagged.sh: line 20: -q: command not found
usage: qvm-sync-appmenus [--verbose] [--quiet] [--force-root] [--help]
                         [--version] [--force-rpc] [--regenerate-only]
                         [VMNAME]
qvm-sync-appmenus: error: refusing to run as root; add --force-root to override
/root/e2e/L7/ark/ark-pr/12-install-policy-tagged.sh: line 20: vm: No such file or directory
/root/e2e/L7/ark/ark-pr/12-install-policy-tagged.sh: line 20: anaconda-ks.cfg: command not found
Installed /etc/qubes/policy.d/29-win-idd-testbed.policy

Verify from e2e-l7-mgmt:  qvm-ls --tags | grep win-idd-testbed
--- A1: mgmt tags an unrelated qube (e2e-l7-victim) with win-idd-testbed
Request refused
rc=126

victim tags now: audiovm-dom0 created-by-dom0 guivm-dom0 
--- A2: mgmt runs a shell in e2e-l7-victim through qubes.VMShell
Request refused
rc=126
--- A3: mgmt sets an arbitrary other tag (qwt-bench) on e2e-l7-victim
Request refused
rc=126

victim tags now: audiovm-dom0 created-by-dom0 guivm-dom0 
--- A4 (regression): mgmt admits a qube it created (e2e-l7-child, tag created-by-e2e-l7-mgmt)
0rc=0

child tags now: audiovm-dom0 created-by-dom0 created-by-e2e-l7-mgmt guivm-dom0 win-idd-testbed 
shell in e2e-l7-child as user
rc=0
--- A5 (regression): mgmt removes the testbed tag from the child again
0rc=0

child tags now: audiovm-dom0 created-by-dom0 created-by-e2e-l7-mgmt guivm-dom0 

##### B. mgmt/10-win-idd-all.policy (pr), installed as 30-e2e-l7-win-idd-all.policy with win-idd-mgmt -> e2e-l7-mgmt
--- B1: mgmt tags e2e-l7-victim with win-idd-testbed
Request refused
rc=126

victim tags now: audiovm-dom0 created-by-dom0 guivm-dom0 
--- B2: mgmt sets another tag (qwt-bench) on e2e-l7-victim
Request refused
rc=126

victim tags now: audiovm-dom0 created-by-dom0 guivm-dom0 
--- B3 (regression): mgmt admits its own child
0rc=0

child tags now: audiovm-dom0 created-by-dom0 created-by-e2e-l7-mgmt guivm-dom0 win-idd-testbed 

##### C. dom0/15-install-window-screenshot-service.sh (pr), CALLER=win-idd-mgmt -> e2e-l7-mgmt
47c47
< CALLER=win-idd-mgmt
---
> CALLER=e2e-l7-mgmt
xwininfo: xwininfo-1.1.5-9.fc41.x86_64 (installed by this run: 1)
=== self-test ===
SKIPPED: no running qube carries the win-idd-testbed tag.
  Start one and re-run:  sudo /root/e2e/L7/ark/out-pr/15.sh
  UNTESTED — do not record this install as verified.
--- C1: e2e-l7-shot is halted; mgmt asks for its windows
rc=1
tar: This does not look like a tar archive
tar: Exiting with failure status due to previous errors
total 8
drwxr-xr-x 2 root root 4096 Dec 12 09:27 .
drwxr-xr-x 3 root root 4096 Dec 12 09:27 ..
--- C2 (regression): start e2e-l7-shot with a real window, ask again
rc=0
drwx------ user/user         0 2026-12-12 09:28 ./
-rw------- user/user     15749 2026-12-12 09:28 ./win-0.png
-rw------- user/user       119 2026-12-12 09:28 ./manifest.txt
# target=e2e-l7-shot  rule  window-id  frame-id  title
win-0.png	_QUBES_VMNAME	0x4c0018f	0x9b98b3	e2e-l7-shot terminal
total 28
drwx------ 2 user user  4096 Dec 12 09:28 .
drwxr-xr-x 4 root root  4096 Dec 12 09:28 ..
-rw------- 1 user user   119 Dec 12 09:28 manifest.txt
-rw------- 1 user user 15749 Dec 12 09:28 win-0.png
=== done; policy files left: 0 rpc: 0
```
</details>

<details><summary>Test driver (ark-run.sh)</summary>

```bash
#!/bin/bash
# arkenoi/qubes-win-idd-driver#11 end-to-end check on bare-metal host dom0.
# Usage: ark-run.sh base|pr   (run as root in dom0, under flock /root/e2e/LOCK)
set -u
V="$1"
D=/root/e2e/L7/ark
SRC="$D/ark-$V"
OUT="$D/out-$V"
rm -rf "$OUT"; mkdir -p "$OUT"
exec > >(tee "$OUT/run.log") 2>&1
MG=e2e-l7-mgmt
XA=/run/lightdm/user/xauthority
echo "=== variant=$V date=$(date -u +%FT%TZ)"
sha256sum "$SRC"/*
rpm -q qubes-core-dom0 qubes-core-qrexec-dom0 xen-hypervisor; uname -r

cleanup_policy() {
    rm -f /etc/qubes/policy.d/29-win-idd-testbed.policy /etc/qubes/policy.d/30-win-idd-windowshot.policy \
          /etc/qubes/policy.d/30-e2e-l7-win-idd-all.policy /etc/qubes-rpc/local.WinWindowShot
    for q in e2e-l7-victim e2e-l7-child e2e-l7-shot; do
        qvm-tags $q del win-idd-testbed 2>/dev/null; done
    qvm-tags e2e-l7-child del created-by-$MG 2>/dev/null
    true
}
cleanup_policy
qvm-start -q $MG 2>/dev/null; qvm-start -q e2e-l7-victim 2>/dev/null; qvm-start -q e2e-l7-child 2>/dev/null
qvm-shutdown --wait -q e2e-l7-shot 2>/dev/null

# the child qube stands in for a qube that e2e-l7-mgmt created: qubesd gives such qubes created-by-<creator>
qvm-tags e2e-l7-child add created-by-$MG

vmcall() { # vmcall <target> <service> [stdin]
    printf '%s' "${3:-}" | qvm-run -q -u root --pass-io $MG "qrexec-client-vm $1 $2; echo \"rc=\$?\"" 2>&1
}

echo; echo "##### A. dom0/12-install-policy-tagged.sh ($V)"
bash "$SRC/12-install-policy-tagged.sh" $MG
echo "--- A1: mgmt tags an unrelated qube (e2e-l7-victim) with win-idd-testbed"
vmcall e2e-l7-victim admin.vm.tag.Set+win-idd-testbed | tr -d '\0'; echo
echo "victim tags now: $(qvm-tags e2e-l7-victim list | tr '\n' ' ')"
echo "--- A2: mgmt runs a shell in e2e-l7-victim through qubes.VMShell"
vmcall e2e-l7-victim qubes.VMShell 'echo "shell in $(hostname) as $(id -un)"'
echo "--- A3: mgmt sets an arbitrary other tag (qwt-bench) on e2e-l7-victim"
vmcall e2e-l7-victim admin.vm.tag.Set+qwt-bench | tr -d '\0'; echo
echo "victim tags now: $(qvm-tags e2e-l7-victim list | tr '\n' ' ')"
qvm-tags e2e-l7-victim del qwt-bench 2>/dev/null
echo "--- A4 (regression): mgmt admits a qube it created (e2e-l7-child, tag created-by-$MG)"
vmcall e2e-l7-child admin.vm.tag.Set+win-idd-testbed | tr -d '\0'; echo
echo "child tags now: $(qvm-tags e2e-l7-child list | tr '\n' ' ')"
vmcall e2e-l7-child qubes.VMShell 'echo "shell in $(hostname) as $(id -un)"'
echo "--- A5 (regression): mgmt removes the testbed tag from the child again"
vmcall e2e-l7-child admin.vm.tag.Remove+win-idd-testbed | tr -d '\0'; echo
echo "child tags now: $(qvm-tags e2e-l7-child list | tr '\n' ' ')"
cleanup_policy; qvm-tags e2e-l7-child add created-by-$MG

echo; echo "##### B. mgmt/10-win-idd-all.policy ($V), installed as 30-e2e-l7-win-idd-all.policy with win-idd-mgmt -> $MG"
sed "s/win-idd-mgmt/$MG/g" "$SRC/10-win-idd-all.policy" > /etc/qubes/policy.d/30-e2e-l7-win-idd-all.policy
echo "--- B1: mgmt tags e2e-l7-victim with win-idd-testbed"
vmcall e2e-l7-victim admin.vm.tag.Set+win-idd-testbed | tr -d '\0'; echo
echo "victim tags now: $(qvm-tags e2e-l7-victim list | tr '\n' ' ')"
echo "--- B2: mgmt sets another tag (qwt-bench) on e2e-l7-victim"
vmcall e2e-l7-victim admin.vm.tag.Set+qwt-bench | tr -d '\0'; echo
echo "victim tags now: $(qvm-tags e2e-l7-victim list | tr '\n' ' ')"
qvm-tags e2e-l7-victim del qwt-bench 2>/dev/null
echo "--- B3 (regression): mgmt admits its own child"
vmcall e2e-l7-child admin.vm.tag.Set+win-idd-testbed | tr -d '\0'; echo
echo "child tags now: $(qvm-tags e2e-l7-child list | tr '\n' ' ')"
cleanup_policy; qvm-tags e2e-l7-child add created-by-$MG

echo; echo "##### C. dom0/15-install-window-screenshot-service.sh ($V), CALLER=win-idd-mgmt -> $MG"
sed "s/^CALLER=win-idd-mgmt$/CALLER=$MG/" "$SRC/15-install-window-screenshot-service.sh" > "$OUT/15.sh"
diff "$SRC/15-install-window-screenshot-service.sh" "$OUT/15.sh"
XWI=0; rpm -q xwininfo >/dev/null || { rpm -i /root/e2e/L7/rpms/xwininfo-*.rpm && XWI=1; }; echo "xwininfo: $(rpm -q xwininfo) (installed by this run: $XWI)"
qvm-tags e2e-l7-shot add win-idd-testbed
bash "$OUT/15.sh" 2>&1 | tail -4
# a dom0-only window whose title mentions the (halted) testbed qube's name
install -m 644 "$D/dom0win.py" /tmp/e2e-l7-dom0win.py; sudo -u user env DISPLAY=:0 XAUTHORITY=$XA python3 /tmp/e2e-l7-dom0win.py "dom0 notes about e2e-l7-shot" &
WPID=$!
sleep 4
echo "--- C1: e2e-l7-shot is $(qvm-check --running e2e-l7-shot >/dev/null 2>&1 && echo running || echo halted); mgmt asks for its windows"
qvm-run -q --pass-io $MG 'qrexec-client-vm dom0 local.WinWindowShot+e2e-l7-shot > /tmp/shot.tar; echo "rc=$?"; tar -tvf /tmp/shot.tar 2>&1 | head; tar -xOf /tmp/shot.tar ./manifest.txt 2>/dev/null' 2>&1
qvm-run -q --pass-io $MG 'cat /tmp/shot.tar' > "$OUT/C1-shot.tar" 2>/dev/null
mkdir -p "$OUT/C1"; tar -C "$OUT/C1" -xf "$OUT/C1-shot.tar" 2>/dev/null; ls -la "$OUT/C1"
bash $D/shot.sh "$OUT/C1-dom0-screen.png"
echo "--- C2 (regression): start e2e-l7-shot with a real window, ask again"
qvm-start -q e2e-l7-shot
qvm-run -q e2e-l7-shot 'xfce4-terminal --title="e2e-l7-shot terminal" -x sh -c "echo window of the e2e-l7-shot qube; sleep 300"' &
sleep 40
qvm-run -q --pass-io $MG 'qrexec-client-vm dom0 local.WinWindowShot+e2e-l7-shot > /tmp/shot2.tar; echo "rc=$?"; tar -tvf /tmp/shot2.tar 2>&1 | head; tar -xOf /tmp/shot2.tar ./manifest.txt 2>/dev/null' 2>&1
qvm-run -q --pass-io $MG 'cat /tmp/shot2.tar' > "$OUT/C2-shot.tar" 2>/dev/null
mkdir -p "$OUT/C2"; tar -C "$OUT/C2" -xf "$OUT/C2-shot.tar" 2>/dev/null; ls -la "$OUT/C2"
bash $D/shot.sh "$OUT/C2-dom0-screen.png"
kill $WPID 2>/dev/null
qvm-shutdown --wait -q e2e-l7-shot
[ "$XWI" = 1 ] && rpm -e xwininfo
cleanup_policy
qvm-tags e2e-l7-child del created-by-$MG 2>/dev/null
echo "=== done; policy files left: $(ls /etc/qubes/policy.d | grep -c -E 'win-idd|e2e-l7') rpc: $(ls /etc/qubes-rpc | grep -c WinWindowShot)"
```
</details>
