# Functional test plan: six Qubes OS behaviours (items EXP-U36-01 to EXP-U36-06)

This plan stands on its own. For each item it says what to set up, which dom0 commands to run and in which order, what to record, and how to read the result. Every command is in a script file (Appendix A); the item sections say which script runs when. Run the plan as written. Where a step can't be done, record why and continue with the next one.

Ground rules for the whole run:

- Every qube you create is a throwaway qube whose name starts with `e2e-u36v-`. Section 5 removes them all.
- Change no shipped file and no package. The only system changes are those a step names: one test policy file in item 06, qubesd restarts where a step asks for them, and the package update of the private R4.4 lab in section 1.3.
- Nothing from this run is posted anywhere. Results go to your lane directory (section 6).
- In the logs, `(rc=N)` is the exit status of a dom0 command and `guest_rc=N` the exit status inside a qube.
- Everything the run needs is in this plan and its kit. The only outside file is the lab password row named in section 1.3, item 7.

## 1. Environments

### 1.1 Which item runs where

| Item | What it checks | A: Qubes OS 4.3.2, bare metal | B: Qubes OS R4.4 development build, private nested lab |
|---|---|---|---|
| EXP-U36-01 | tags and policy decisions of a running qube after its template is changed | presence check P-A | full run |
| EXP-U36-02 | new disposables of a running disposable template whose template change is pending | presence check P-A | full run |
| EXP-U36-03 | power state reported by qubesd after a shutdown that takes about as long as `shutdown_timeout` | full run | full run |
| EXP-U36-04 | `vm-config.*` feature values of 3,071 bytes and more | full run | full run |
| EXP-U36-05 | system information for a named disposable; `qubes.NotifyUpdates` input sizes | full run | full run |
| EXP-U36-06 | the `qubes.Log` receiver with two sending qubes | presence check P-A | full run |

Items 01, 02 and 06 use functions of the R4.4 development build. In R4.4, the template of a running qube can be changed, and the change waits in `active_template` until the qube shuts down. R4.4 templates also ship the `qubes.Log` service. On 4.3.2 the presence check P-A records whether these functions exist. If they don't, the result for that item on A is "not applicable on this build", which says nothing about B.

### 1.2 Environment A: Qubes OS 4.3.2 on bare metal (bare-metal host 2 preferred, bare-metal host second)

From lab host, `ssh bare-metal host 2 '<command>'` gives a root shell in dom0, and `scp` copies files (the same for `bare-metal host`). The dom0 hostname is `bare-metal host 2` on bare-metal host 2 and `dom0` on bare-metal host.

State at 00:41 UTC on 17 December 2026, from a read-only inventory (V.sh records it again at the start of the run):

| | bare-metal host 2 | bare-metal host |
|---|---|---|
| Release | Qubes release 4.3.2 (R4.3) | Qubes release 4.3.2 (R4.3) |
| dom0 kernel | 6.18.66-2.qubes.fc41 | 6.18.64-1.qubes.fc41 |
| Xen | xen-hypervisor-4.19.6-7.fc41 | xen-hypervisor-4.19.6-7.fc41 |
| qubes-core-dom0 | 4.3.53-1.fc41 | 4.3.53-1.fc41 |
| qubes-core-qrexec-dom0 | 4.3.15-1.fc41 | 4.3.15-1.fc41 |
| python3-qubesadmin, qubes-core-admin-client | 4.3.36-1.fc41 | 4.3.36-1.fc41 |
| Whonix and Kicksecure add-ons | 4.3.7-1, 4.3.2-1 | 4.3.7-1, 4.3.2-1 |
| KSM in dom0 | off (`run` = 0) | off (`run` = 0) |
| Templates | fedora-44-xfce, archlinux, gentoo-minimal | fedora-44-xfce, debian-13-xfce |
| netvm, clock qube, update qube | none set | none set |
| Free Xen memory | about 15.9 GB | about 15.5 GB |

Neither host has a Whonix template, `sys-whonix` or networking for qubes.

Package freshness. dom0 on these hosts can't download updates, because no update qube is set. Record the installed versions with V.sh, and compare them with the public repository from lab host:

```bash
for r in current current-testing security-testing; do
    echo "r4.3 $r: $(curl -s https://yum.qubes-os.org/r4.3/$r/host/fc41/rpm/ | grep -o 'qubes-core-dom0-4\.3\.[0-9]*-[0-9]*\.fc41\.noarch\.rpm' | sort -uV | tail -1)"
done
```

At 01:20 UTC on 17 December this listed 4.3.53 in `current`, 4.3.55 in `current-testing` and no qubes-core-dom0 build in `security-testing`.

Rules for these shared hosts (other lanes use them at the same time):

1. Before you start, look at both hosts: `ssh bare-metal host 2 'xl list | wc -l; xl info | grep free_memory; fuser -v /root/e2e/LOCK /root/e2e/LOCK.display; tail -5 /root/e2e/SWAP.log'`, and the same for bare-metal host. Use the host with the shorter lock queue, bare-metal host 2 when they are equal.
2. Create, start, stop and remove only your own `e2e-u36v-*` qubes. Don't touch other qubes, system qubes or global prefs. Don't reboot the host or touch the `user` login, lightdm or dom0 networking.
3. `/root/e2e/LOCK` is needed for every dom0-wide change: a dom0 package install or swap, a restart of qubesd or qrexec-policy-daemon, global prefs, and policy that affects other lanes' qubes. Hold it only around that step (the function `locked` in lib.sh does this), and append a start line and an end line to `/root/e2e/SWAP.log` with the UTC time, the lane name EXP-U36-VER-GPT2, what changed and the version. A package change is reverted before the lock is released, and `rpm -V` must then show only the baseline lines that V.sh recorded. This plan changes no package on A. Its only locked step on A is a qubesd restart in item 03, and only if a trial leaves the state reported by qubesd different from Xen.
4. Never restart qubesd while another lane's qube is being created, cloned or started, or while a device-mapper device is suspended. `locked` waits until `busy` prints nothing, for at most 15 minutes, and otherwise skips the step.
5. qrexec policy file names must be lowercase: one file with an uppercase letter breaks every policy check on the host. This plan adds no policy file on A.
6. Give throwaway qubes 400-1500 MB, and keep them running only while their step runs.
7. Keep logs under `/root/e2e/EXP-U36-VER-GPT2/` on the host and copy them to your lane directory when done.
8. `/root/e2e/LOCK.display` gives exclusive use of the dom0 screen. Nothing on A needs the screen.

### 1.3 Environment B: a private nested lab with the Qubes OS R4.4 development build on lab host

The R4.4 development build ("Qubes release 4.4.1 (Rdevel)") exists as a read-only base image on lab host, `/srv/e2e/base/base-r44dev-20261214.qcow2` (28,890,103,808 bytes, sha256 `bba5bd4beff5cdb84ec065417e5159522a4083bb9e9114b6d6421305249eff1b`). You boot your own overlay of it, so nothing in B is shared with other lanes. The image has the templates fedora-44-xfce, debian-13-xfce, whonix-gateway-18 and whonix-workstation-18, and among its qubes sys-net, sys-firewall, sys-usb, sys-whonix, anon-whonix, personal, work, vault, default-dvm and default-mgmt-dvm.

Reachability. At 00:50 UTC on 17 December, lab host, lab host and lab host didn't answer SSH from lab host (connection timed out). Check first with `timeout 60 ssh -o BatchMode=yes lab host hostname`. If lab host still doesn't answer, write `not run: R4.4 lab host unreachable` for every B part, finish the A parts, and say so in your STATUS. Don't install R4.4 packages in the 4.3.2 dom0 of bare-metal host 2 or bare-metal host instead: that would change qubesd for every lane on that host.

Boot and access (on lab host as `ubuntu`; the lab is named `u36v`):

1. Capacity: `sh /srv/e2e/scripts/lab-capacity.sh 16` must print `CAPACITY OK`. On `CAPACITY WAIT`, check again every 10 minutes from a monitor and do the A parts meanwhile.
2. Overlay: `L=u36v; mkdir -p /srv/e2e/$L/vm && qemu-img create -f qcow2 -b /srv/e2e/base/base-r44dev-20261214.qcow2 -F qcow2 /srv/e2e/$L/vm/$L.qcow2`
3. Boot. The script unlocks the disk by itself and waits for dom0's console, for up to 40 minutes: `cd /srv/e2e/u36v && nohup env LAB_SMP=8 LAB_MEM=16384 BOOT_TIMEOUT=2400 /srv/e2e/scripts/boot-lab-r44dev.sh u36v > /srv/e2e/u36v/boot.log 2>&1 &`. When it has exited, check `/srv/e2e/scripts/dom0-exec-locked.sh u36v 'hostname; cat /proc/sys/kernel/random/boot_id' 60`. If the console shows a login prompt, run `python3 /srv/e2e/scripts/r44dev/hvc1-login.py u36v` first.
4. SSH access for this overlay, once:

   ```bash
   L=u36v
   D=/srv/e2e/$L/vm/mux; mkdir -p $D; chmod 700 $D
   ssh-keygen -q -t ed25519 -N "" -C "$(hostname)-$L-mux" -f $D/id_ed25519
   sed -e "s|/srv/e2e/u34/|/srv/e2e/$L/|g" -e "s|proxy.sh u34|proxy.sh $L|" /srv/e2e/scripts/r44dev/ssh_config.u34 > $D/ssh_config
   cp /srv/e2e/scripts/r44dev/known_hosts $D/known_hosts
   /srv/e2e/scripts/dom0-exec-locked.sh $L "echo '$(cat $D/id_ed25519.pub)' >> /root/.ssh/authorized_keys" 60
   systemctl --user start dom0-mux@$L
   ssh -F $D/ssh_config dom0 'cat /proc/sys/kernel/random/boot_id; qvm-ls'
   ```

   From then on, run dom0 commands on lab host with `ssh -F /srv/e2e/u36v/vm/mux/ssh_config dom0 '<command>'`; `scp` takes the same `-F`.
5. Update to the current development packages (everything for R4.4 is in `current-testing`), then run V.sh:

   ```bash
   S="ssh -F /srv/e2e/u36v/vm/mux/ssh_config dom0"
   $S 'qubes-dom0-update -y --enablerepo=qubes-dom0-current-testing < /dev/null'
   $S "qvm-run -p -u root fedora-44-xfce 'dnf -y upgrade'; qvm-run -p -u root debian-13-xfce 'apt-get update && apt-get -y upgrade'; qvm-shutdown --wait fedora-44-xfce debian-13-xfce"
   ```

   Leave the Whonix templates as they are and record their versions. If an update fails, record the error and continue with the installed versions.
6. KSM: QEMU runs the lab with `mem-merge=on` and KSM is on at lab host; dom0 inside the lab has none. Right after the boot and again before you stop the lab, record lab host's identity on lab host: `echo "L0 host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) ksm_run=$(cat /sys/kernel/mm/ksm/run) $(pgrep -af 'qemu-system.*qubes-u36v' | grep -o 'mem-merge=[a-z]*') date=$(date -u +%FT%TZ)" >> /srv/e2e/u36v/L0.txt`. dom0's boot_id is in the `hdr` line of every B log.
7. The dom0 screen (only step A3 of item 01 needs it): `python3 /srv/e2e/scripts/r44dev/ui.py u36v shot /srv/e2e/u36v/<name>.png` saves a full-screen capture, and `ui.py u36v type '<text>\n'`, `ui.py u36v click X Y` and `ui.py u36v key <keys>` send input. If the screen shows the login greeter, type the dom0 `user` password of this lab image (lab only; it is in the "Passwords" row of `/srv/qubes-lab/runs/completion-20261212/EXP-U34/LAB.md` on aws).
8. Nobody else uses this dom0: no LOCK and no SWAP.log lines are needed in B, and qubesd may be restarted.

Installed code compared with the upstream branches. After V.sh, compute the same file hashes from the audited clones on aws (read only, fetched every 6 hours) and record which files match. The command below uses `origin/main`, for B; for A, set `B=origin/release4.3` at its start:

```bash
ssh aws 'B=origin/main; cd /srv/qubes-lab/repos/qubes-core-admin && git log -1 --format="qubes-core-admin $B %h %cd" $B && for f in qubes/vm/appvm.py qubes/vm/dispvm.py qubes/vm/qubesvm.py qubes/__init__.py qubes/events.py qubes/features.py qubes/ext/vm_config.py qubes/api/internal.py qubes/api/misc.py qubes/app.py; do echo "$(git show $B:$f | sha256sum | cut -c1-64)  $f"; done; cd ../qubes-core-admin-addon-whonix && echo "$(git show $B:qubeswhonix/__init__.py | sha256sum | cut -c1-64)  addon-whonix $(git log -1 --format=%h $B)"; cd ../qubes-core-admin-addon-kicksecure && echo "$(git show $B:qubeskicksecure/__init__.py | sha256sum | cut -c1-64)  addon-kicksecure $(git log -1 --format=%h $B)"; cd ../qubes-core-agent-linux && git log -1 --format="qubes-core-agent-linux $B %h %cd" $B'
```

### 1.4 What every log records

- First the `hdr` line: host, dom0 boot_id, UTC time, dom0 KSM state, release and core package versions. For B, `/srv/e2e/u36v/L0.txt` on lab host adds lab host's boot_id, KSM state and the `mem-merge` setting (section 1.3, item 6); copy it with the B logs.
- Every command with its output and exit status (the functions `run`, `g` and `gcall` in lib.sh print them).
- Log names: `<step>-<A|B>-<host>.log`, for example `04-A-bare-metal host 2.log` or `01-B1-B-u36v.log`.
- Versions: V.sh at the start of each environment (dom0 packages, changelog head, `rpm -V` baseline, sha256 of the installed qubesd files, qubes, global prefs, policy files). Versions inside qubes come from `ident` and, in item 06, from the receiving qube.

## 2. Helper files

All scripts are in Appendix A. The same files are in `/srv/qubes-lab/runs/completion-20261212/EXP-U36-PLAN/kit/` on aws with a `SHA256SUMS` file. Copy the kit to lab host (`scp -r aws:/srv/qubes-lab/runs/completion-20261212/EXP-U36-PLAN/kit /srv/lanes/EXP-U36-VER-GPT2/`), check it (`cd /srv/lanes/EXP-U36-VER-GPT2/kit && sha256sum -c SHA256SUMS`), and put `bin/` and `steps/` under `/root/e2e/EXP-U36-VER-GPT2/` in each dom0:

- A: `ssh bare-metal host 2 mkdir -p /root/e2e/EXP-U36-VER-GPT2 && scp -r kit/bin kit/steps bare-metal host 2:/root/e2e/EXP-U36-VER-GPT2/`
- B: `scp -r kit lab host:/srv/e2e/u36v/kit`, then on lab host `ssh -F /srv/e2e/u36v/vm/mux/ssh_config dom0 mkdir -p /root/e2e/EXP-U36-VER-GPT2 && scp -F /srv/e2e/u36v/vm/mux/ssh_config -r /srv/e2e/u36v/kit/bin /srv/e2e/u36v/kit/steps dom0:/root/e2e/EXP-U36-VER-GPT2/`

Run each step script in dom0 in the background, with its log next to it, and wait for its last line `# END ...` (a monitor that greps the log on the host is enough). `steps/03.sh` takes the environment as its argument (`bash steps/03.sh A` or `bash steps/03.sh B`):

- A: `ssh bare-metal host 2 'cd /root/e2e/EXP-U36-VER-GPT2 && nohup bash steps/04.sh > 04-A-bare-metal host 2.log 2>&1 < /dev/null &'`
- B: `ssh lab host "ssh -F /srv/e2e/u36v/vm/mux/ssh_config dom0 'cd /root/e2e/EXP-U36-VER-GPT2 && nohup bash steps/01-B1.sh > 01-B1-B-u36v.log 2>&1 < /dev/null &'"`

| File | Runs in | What it does |
|---|---|---|
| `bin/lib.sh` | dom0 | shell functions, sourced by every step script: `hdr` (log header), `run` (command with exit status), `st` (state of a qube: power state, xid, template, active_template, default_dispvm, netvm, template_for_dispvms, shutdown_timeout, tags, features), `g` and `gcall` (a command or a qrexec call inside a qube), `ident` (what a running qube runs: OS ID, `/etc/whonix_version`, `/qubes-base-template`, its boot_id, agent version, root volume source), `up` and `down`, `jpol` and `jqd` (policy daemon and qubesd journal since a time), `dispvms`, `matrix01` and `calls01` (item 01), `push` (copy a helper into a qube), `busy`, `quiet_check`, `quiet_wait` and `locked` (shared-host checks and the lock), `qubesd_restart` |
| `bin/pol.py` | dom0 | prints the qrexec policy decision (allow, ask or deny, with the rule's file and line) for each SOURCE TARGET SERVICE triple, using the live system information |
| `bin/sysinfo.py` | dom0 | prints the system information entry that the policy daemon uses for each named qube (type, default_dispvm, template_for_dispvms, tags) |
| `bin/xmlcheck.py` | dom0 | lists every qube whose entry in `/var/lib/qubes/qubes.xml` stores an `active_template` property, with the class of the qube it names |
| `bin/xmlfix.py` | dom0, B only | runs only while qubesd is stopped or failed: backs up `qubes.xml`, then removes a stored `active_template` that names a TemplateVM from DispVM entries |
| `bin/con.py` | dom0, B only | logs in as root on a qube's console (`xl console`), keeps the session for N seconds and saves everything the console shows |
| `bin/gen06.py`, `bin/slow06.py` | sending qubes | line generators for item 06, and a writer that sends one line every N seconds |
| `bin/count06.sh`, `bin/jcount06.sh`, `bin/strace06.sh` | receiving qube | line counts in the log file, line counts in the journal, `write()` calls for one line |
| `steps/*.sh` | dom0 | one file per step, named in the item sections |

Checked before delivery, without a Qubes host: `bash -n` on every shell file; `pol.py` against qrexec `release4.3` and `main` with the shipped policy files and synthetic system information; `xmlcheck.py` and `xmlfix.py` against a synthetic `qubes.xml`; `con.py` against a stand-in console; `lib.sh` functions with stand-in `qvm-*` commands; `gen06.py`, `slow06.py`, `count06.sh` and `jcount06.sh` on synthetic data. None of them has run on a Qubes host yet.

## 3. Order of the run

A (bare-metal host 2, or bare-metal host):

1. `steps/V.sh`
2. `steps/P-A.sh`
3. `steps/04.sh`
4. `steps/05.sh`
5. `steps/03.sh A`
6. `steps/cleanup.sh`

B (lab `u36v`):

1. Boot, access and update (section 1.3), then `steps/V.sh`
2. Item 01: `steps/01-B1.sh`, step A3 (`steps/01-B-prompt1.sh`, screenshot, `steps/01-B-prompt2.sh`), then `steps/01-B2.sh`
3. Item 02: `steps/02-B-path1.sh`, `steps/02-B-recover.sh` if qubesd isn't active, `steps/02-B-path2.sh`, `steps/02-B-recover.sh` if needed, `steps/02-B-clean.sh`
4. `steps/03.sh B`
5. `steps/04.sh`
6. `steps/05.sh`
7. Item 06: `steps/06-B1.sh` to `steps/06-B5.sh`
8. `steps/cleanup.sh`, then stop the lab (section 5)

Expect about 1.5 hours for A and 4 to 5 hours for B, boot and update included.

## 4. Items

### 4.1 EXP-U36-01: tags and policy decisions of a running qube after its template is changed

Behaviour to check. The Whonix and Kicksecure add-ons give a qube the tags `anon-vm` and `sdwdate-gui-client` according to its template, and several qrexec policy rules select qubes by these tags. On the R4.4 development build, `qvm-prefs <qube> template <new>` on a running qube leaves the qube on its current template until it shuts down: `active_template` names the template it runs, `template` the new one. The question is whether, right after the first template change of a running qube, the tags and the policy decisions follow the template the qube runs (`active_template`) or the newly set template. A second question is what they show after a qubesd restart, a second change, a change back, the shutdown and the next start.

Where: B, full run. A: presence check P-A only.

Preconditions (B; `01-B1.sh` creates them):

| Qube | Class and template | Used for |
|---|---|---|
| `e2e-u36v-ws` | AppVM on whonix-workstation-18 (the add-on sets its netvm) | case A |
| `e2e-u36v-fed` | AppVM on fedora-44-xfce, no netvm | case B |
| `e2e-u36v-peer` | AppVM on fedora-44-xfce, no netvm | target of the OpenURL, OpenInVM and StartApp decisions |
| `e2e-u36v-ks` | AppVM on fedora-44-xfce, no netvm | case K |
| `e2e-u36v-kstpl` | clone of debian-13-xfce with the feature `kicksecure` = 1 | case K, only when no template has `kicksecure` = 1; the log names the template used |
| `e2e-u36v-wsdvm` | AppVM on whonix-workstation-18, `template_for_dispvms` True | template of the named disposable |
| `e2e-u36v-fdvm` | AppVM on fedora-44-xfce, `template_for_dispvms` True, no netvm | new template of the named disposable |
| `e2e-u36v-wsnd` | named DispVM on `e2e-u36v-wsdvm` | case N |

`sys-whonix` must run (`01-B1.sh` starts it), and so must the clock qube (`qubes-prefs clockvm`, normally sys-net, which starts at boot).

`matrix01 <qube>` prints pol.py decisions for `qubes.GetDate` to `@default`; `qubes.OpenURL`, `qubes.OpenInVM` and `qubes.StartApp` to `e2e-u36v-peer`; `qubes.OpenURL` to `@dispvm`; and `sdwdate-gui.ConnectCheck`, `sdwdate-gui.Connect` and `whonix.NewStatus` to `sys-whonix`. `calls01 <qube>` makes the `qubes.GetDate` call and the three `sys-whonix` calls from inside the qube with `qrexec-client-vm`, and prints their output and `guest_rc`. Outside step A3, OpenURL, OpenInVM and StartApp are only evaluated, never called, so no confirmation dialog is left open.

Steps (B):

1. `steps/01-B1.sh` (Appendix A): the preconditions above, then for `e2e-u36v-ws` step A1 (running on whonix-workstation-18: `st`, `ident`, `matrix01`, `calls01`, `jpol`) and step A2 (first change, to fedora-44-xfce, with the same records). It leaves `e2e-u36v-ws` running with the change pending.
2. Step A3, the confirmation dialog. It is optional and needs a logged-in dom0 desktop session.
   1. In dom0, `loginctl list-sessions --no-legend` must list a session of `user` on seat0, and `pgrep -af qrexec-policy-agent` a running agent. If not, take a screenshot (section 1.3, item 7), log in at the greeter, and check again.
   2. Run `steps/01-B-prompt1.sh`. It starts a `qubes.OpenURL` call from `e2e-u36v-ws` to `e2e-u36v-peer` in the background and waits up to 40 seconds for a window named "Operation execution".
   3. If the window is there, take a full-screen capture on lab host with `python3 /srv/e2e/scripts/r44dev/ui.py u36v shot /srv/e2e/u36v/01-A3-dialog.png`, copy it to lab host and look at it. Record the source, operation and target that the dialog shows.
   4. Run `steps/01-B-prompt2.sh`. It focuses the dialog, waits 2 seconds (the dialog ignores input in its first second), presses Escape, falls back to `wmctrl -c`, waits for the call to end, and records the call's output and the policy daemon journal. If the dialog is still open, click its Cancel button with `ui.py u36v click X Y` (the coordinates from the screenshot) and run `steps/01-B-prompt2.sh` again. Never press OK and never allow the call.
   5. If no dialog appeared, or no desktop session could be started, record "A3 not checked" and the reason.
3. `steps/01-B2.sh`:
   - case A, continued: A4 qubesd restart while the change is pending; A5 second change (to debian-13-xfce); A6 change back to whonix-workstation-18; A7 first change again (to fedora-44-xfce); A8 shutdown; A9 next start; A10 template set back while halted;
   - case B (`e2e-u36v-fed`): B1 running on fedora-44-xfce; B2 first change, to whonix-workstation-18, plus the `sys-whonix` journal lines that name `e2e-u36v-fed`; B3 change back while running; B4 shutdown;
   - case K (`e2e-u36v-ks`): K1 running on fedora-44-xfce; K2 first change, to the template with `kicksecure` = 1; K3 shutdown and K4 start on it; K5 first change back to fedora-44-xfce while running; K6 shutdown;
   - case N (`e2e-u36v-wsnd`): N1 running on `e2e-u36v-wsdvm`; N2 first change, to `e2e-u36v-fdvm`; N3 shutdown.

Record, for every step: the `STATE` block (power state, xid, template, active_template with its `D` or `-` marker, tags, features including `gui-events-max-delay`), the `ident` output, the `POLICY` lines, every call's output and `guest_rc`, the policy daemon lines from `jpol`, the `sys-whonix` journal lines of case B, the qubesd restart lines of A4, and the screenshot and call output of A3.

Decision rule. Judge each case at its first-change step, comparing it with the step before: A2 and A7 for case A, B2 for case B, K2 and K5 for case K, N2 for case N.

- Present (the tags follow the newly set template): at the first-change step `active_template` still names the template the qube runs, `ident` shows the same system, boot_id and root volume source as the step before, and the tags have changed to those of the new template. At least one `POLICY` line or call result changed with them, for example `qubes.GetDate` refused before and answered after, or `sdwdate-gui.ConnectCheck` refused before and answered after.
- Absent (the tags follow the running template): the tags, `POLICY` lines and call results at the first-change step are the same as at the step before. They change only after the shutdown (A8 and A9, B4, K3 and K4, N3), once the new template is in use.
- Partly present: the tags change but no decision and no call result changes, or only some of the cases A, B, K and N show the change. Say which.
- Inconclusive: the template change was refused, `active_template` doesn't name the running template, or the qube restarted between the two steps (its boot_id changed). Repeat the case once; if it happens again, report it as inconclusive.

Report also, without a verdict: the tags and decisions after the qubesd restart (A4), after the second change (A5), after the change back (A6), after the shutdown and at the next start (A8, A9); whether `gui-events-max-delay` is set after B2, B3 and B4; whether the confirmation dialog appeared in A3 while the change was pending, and what the call returned after the dialog was closed. For every call that the policy allowed, say whether the service in the target actually answered (a date, a `y` or a connection in the output), or whether the call ended with a non-zero `guest_rc` such as 127.

On A: "not applicable on this build" if P-A shows no `active_template` property and the template change of the running qube `e2e-u36v-g1` is refused (non-zero exit status, template unchanged). If P-A shows the change accepted, report that, and "not run: no Whonix template on this host".

Cleanup: `steps/cleanup.sh` at the end of B removes every `e2e-u36v-*` qube. `sys-whonix` may keep running, because the lab is removed afterwards.

### 4.2 EXP-U36-02: new disposables of a running disposable template whose template change is pending

Behaviour to check. A disposable template is an AppVM with `template_for_dispvms` True. On the R4.4 development build its template can be changed while it runs, and the change waits until it shuts down. The question is what happens while such a change is pending in two cases. In path 1, dom0 asks for a new disposable of it with `qvm-run --dispvm`. In path 2, a qube uses `@dispvm`, a waiting preloaded disposable of it serves the call, and qubesd creates a replacement in the background. For each path: does the new disposable start, what does qubesd store for it in `/var/lib/qubes/qubes.xml`, and does qubesd start again after a restart?

Where: B only, because each path ends with a qubesd restart that may leave qubesd stopped until the recovery step, which is acceptable only in the private lab. A: presence check P-A.

Preconditions (the scripts create them): `e2e-u36v-dvm1` (path 1) and `e2e-u36v-dvm2` (path 2), AppVMs on fedora-44-xfce with `template_for_dispvms` True and no netvm; `e2e-u36v-src` (path 2), an AppVM on fedora-44-xfce whose `default_dispvm` is `e2e-u36v-dvm2`; the feature `preload-dispvm-max` = 1 on `e2e-u36v-dvm2`, so that one preloaded disposable waits. The new template in both paths is debian-13-xfce.

Steps (B):

1. `steps/02-B-path1.sh`: P1-0 baseline (`xmlcheck.py`, and a qubesd restart that must end active); P1-1 start `e2e-u36v-dvm1` and change its template to debian-13-xfce; P1-2 `qvm-run -p --no-gui --dispvm=e2e-u36v-dvm1 'grep -E ^ID= /etc/os-release'`, the new disposables and their state, and the qubesd journal lines; P1-3 `xmlcheck.py`; P1-4 qubesd restart.
2. If P1-4 doesn't end with qubesd active, run `steps/02-B-recover.sh`. It backs up `qubes.xml`, removes a stored `active_template` that names a TemplateVM from DispVM entries, and starts qubesd. Record both `xmlcheck.py` outputs.
3. `steps/02-B-path2.sh`: removes what path 1 left, then P2-0 (a preloaded disposable waits), P2-1 (start `e2e-u36v-dvm2`, change its template), P2-2 (`e2e-u36v-src` calls `qrexec-client-vm @dispvm qubes.VMShell` with `grep -E ^ID= /etc/os-release` as input, and the script watches for the replacement disposable for up to 2.5 minutes), P2-3 `xmlcheck.py`, P2-4 qubesd restart.
4. If P2-4 doesn't end with qubesd active, run `steps/02-B-recover.sh` again.
5. `steps/02-B-clean.sh`.

Record: the `STATE` lines of both disposable templates and of every new disposable, the output and exit status of `qvm-run` and of the `@dispvm` call, the policy daemon lines of that call, the qubesd journal lines, every `xmlcheck.py` output, every `QUBESD_AFTER_RESTART` line with its journal lines, and the recovery output.

Decision rule, separately for path 1 and path 2. `xmlcheck.py` also lists `e2e-u36v-dvm1` and `e2e-u36v-dvm2` themselves while their change is pending (an AppVM storing `active_template`); the rule looks only at DispVM entries.

- Present: the new disposable (path 1) or the replacement (path 2) is stored in `qubes.xml` with an `active_template` whose class is TemplateVM, and the qubesd restart after it ends with qubesd not active (failed, restart limit reached) until `02-B-recover.sh` removes that property.
- Absent: the new disposable starts and answers (path 1: the command prints the system's `ID=` line with exit status 0; path 2: a replacement preloaded disposable appears and reaches `preload-dispvm-completed` = 1), `xmlcheck.py` lists no DispVM that stores a TemplateVM, and the restart ends active.
- Partly present: the creation or start fails but nothing is stored and qubesd restarts, or the property is stored but qubesd still restarts. Say which.
- Inconclusive: the P1-0 baseline restart didn't end active, or no preloaded disposable was waiting at P2-0.

Report also which system the path 1 disposable booted (its `ID=` line), if it booted, and what the `@dispvm` call in path 2 returned.

On A: "not applicable on this build" if P-A shows the template change of the running disposable template `e2e-u36v-g2` refused.

Cleanup: `steps/02-B-clean.sh` removes the disposables of both disposable templates, the three qubes and the preload feature, then restarts qubesd (it must end active).

### 4.3 EXP-U36-03: power state reported by qubesd after a shutdown that takes about as long as `shutdown_timeout`

Behaviour to check. `qvm-shutdown --wait` waits for up to the qube's `shutdown_timeout`. When the qube's own shutdown takes about that long, does `qvm-ls` (the state qubesd reports) show Halted once Xen has no domain and libvirt reports the domain shut off? And do `qvm-start`, `qvm-shutdown` and `qvm-kill` work on the qube afterwards?

Where: A (real hardware with KSM off) and B.

Preconditions: `e2e-u36v-slow`, an AppVM on fedora-44-xfce with no netvm and maxmem 1000, created by the script. To set how long its shutdown takes, each trial starts a runtime systemd unit in the qube (under `/run`, so it is gone after the shutdown) whose stop command sleeps for the hold time.

Steps: `steps/03.sh A` on A and `steps/03.sh B` on B. The script runs:

1. 03-0, baseline: 10 shutdowns without a hold, at the default `shutdown_timeout`.
2. 03-1, calibration: one shutdown with a 5-second hold. Its duration is C.
3. 03-2, sweep: `shutdown_timeout` 20 seconds and holds from (20 - (C - 5)) - 2.0 to (20 - (C - 5)) + 0.5 seconds in 9 steps. The sweep stops after two trials with a differing state.

Each trial prints a `TRIAL` line: the hold, `shutdown_timeout`, how long the `qvm-shutdown` call took, whether the Xen domain is gone, libvirt's state, and qubesd's state 5 and 35 seconds after the domain is gone. When qubesd's state isn't Halted after 35 seconds although the domain is gone, the script records `xl list`, tries `qvm-start`, `qvm-shutdown` and `qvm-kill` with the state after each, records the qubesd journal lines, and restarts qubesd (on A inside `locked`, with SWAP.log lines), then records the state after the restart.

Record: every `TRIAL` line, the full `qvm-shutdown` output of every trial (messages about timeouts and retries included), the records of trials with a differing state, the restart records and the `SUMMARY` line.

Decision rule:

- Present: in at least one trial the Xen domain is gone and libvirt reports it shut off, but `qvm-ls` shows a state other than Halted after 5 seconds and still after 35 seconds, and `qvm-start` is refused. Report what `qvm-shutdown`, `qvm-kill` and the qubesd restart changed.
- Absent: in every trial `qvm-ls` shows Halted once the domain is gone, including the trials in which `qvm-shutdown` reports a timeout.
- Partly present: the state differs after 5 seconds but is Halted after 35 seconds, or only some of `qvm-start`, `qvm-shutdown` and `qvm-kill` are refused.

Report the baseline count (trials without a hold) separately. Give no rate for normal use from the sweep, because its holds are set on purpose. Name the environment's KSM state next to every timing (A: off; B: on at the L0 host).

If on A the locked restart was skipped because the host stayed busy, the qube keeps its state and can't be removed. Report it, and clear it later with `ssh bare-metal host 2 '. /root/e2e/EXP-U36-VER-GPT2/bin/lib.sh; locked "qubesd restart to clear the reported state of e2e-u36v-slow" qubesd_restart late-clear'`, then run `steps/cleanup.sh`.

Cleanup: the script removes `e2e-u36v-slow` at the end.

### 4.4 EXP-U36-04: `vm-config.*` feature values of 3,071 bytes and more

Behaviour to check. Features named `vm-config.<name>` are copied into the qube's QubesDB as `/vm-config/<name>`, when the qube starts and, for a running qube, when the feature is set. The question covers four cases:

- values of 3,071, 3,072 and 4,096 bytes set on a running qube;
- a 4,096-byte value set on a halted qube that is then started;
- the state a failed start leaves in `qvm-ls`, `xl list` and libvirt, and whether `qvm-kill` clears it;
- two controls: a halted qube with a 3,071-byte value, and a start that fails for another reason.

Where: A and B.

Preconditions: four fresh qubes, created by the script, one per case: `e2e-u36v-cfga` (running qube), `e2e-u36v-cfgb` (halted qube, 4,096 bytes), `e2e-u36v-cfgc` (control A: 3,071 bytes set while halted), `e2e-u36v-cfgd` (control B: `qrexec_timeout` 1, so the start fails while dom0 waits for the qube's agent). All are AppVMs on fedora-44-xfce with no netvm and maxmem 1000.

Steps: `steps/04.sh` (04-1 to 04-5).

Record: for every value, the exit status and message of `qvm-features`, the length qubesd returns for the feature, the length the qube reads from QubesDB, and the qubesd journal lines. For 04-2, 04-3 and 04-5: the output and exit status of `qvm-start`, the `STATE` block, the `xl list` line with its state flags, libvirt's `domstate`, the qubesd journal lines (including any "Task exception was never retrieved" or "Cancelling domain startup" lines), the exit status of `qvm-kill` and the state after it, and whether `xl destroy` was needed.

Decision rule:

- Values on a running qube. Present: for 3,072 or 4,096 bytes `qvm-features` fails without a validation message (for example "Got empty response from qubesd", with an error trace in the qubesd journal) while qubesd still returns the value. Absent: such values are refused with a clear message and not stored, or they are stored and the qube reads them. The 3,071-byte value must be stored and readable; otherwise this part is inconclusive.
- A halted qube with a 4,096-byte value. Present: `qvm-features` succeeds and the next `qvm-start` fails. Absent: the start succeeds (and the qube reads the value), or the value is refused when set.
- The state after that failed start. Present: 120 seconds after the failed start the qube is in a state other than Halted and `xl list` still lists its domain (for example paused), while control B ends Halted with no domain. Absent: it ends like control B. Report whether `qvm-kill` cleared it.
- Control A must start and read 3,071 bytes, and control B must fail to start. If a control behaves otherwise, mark the parts that depend on it inconclusive.

Cleanup: the script removes each qube after its case; `steps/cleanup.sh` catches any left behind.

### 4.5 EXP-U36-05: system information for a named disposable; `qubes.NotifyUpdates` input sizes

Behaviour to check, part 1. The qrexec policy daemon reads qube information such as tags and `default_dispvm` through qubesd's system information call; `sysinfo.py` prints the same data. A named disposable's `default_dispvm` defaults to its template, which is a disposable template. When the template of a halted named disposable changes, does the system information show the same `default_dispvm` as `qvm-prefs`, and when does it catch up? And when the named disposable starts and makes a `@dispvm` call, which disposable template does the new disposable come from?

Behaviour to check, part 2. A qube sends a number to dom0 with `qubes.NotifyUpdates`, which the shipped policy allows to dom0. How does qubesd handle inputs of 1, 4,300, 4,301 and 4,500 ASCII digits, and of one non-ASCII digit?

Where: A and B.

Preconditions (the scripts create them): `e2e-u36v-dvma` and `e2e-u36v-dvmc`, disposable templates on fedora-44-xfce with no netvm, each with a feature `vm-config.e2e-origin` that names it, so that a disposable can tell which one it came from; `e2e-u36v-ndisp`, a named DispVM, at first on `e2e-u36v-dvma`; `e2e-u36v-tpl`, a clone of fedora-44-xfce (made by P-A on A, or by `05.sh`), and `e2e-u36v-upd`, an AppVM on it, so that the feature `updates-available` changes only on the throwaway clone.

Steps: `steps/05.sh`.

- Part 1: C0 after creation; C1 after `qvm-prefs e2e-u36v-ndisp template e2e-u36v-dvmc` while halted; C2 after a tag is added to and removed from `e2e-u36v-dvma`; C3 after changing back to `e2e-u36v-dvma` while halted; C4 after starting the named disposable; 05-5 the `@dispvm` call. At every Cn the script prints `template` and `default_dispvm` from `qvm-prefs`, `default_dispvm` from `sysinfo.py`, and the pol.py decisions for `qubes.OpenURL` and `qubes.VMShell` from `e2e-u36v-ndisp` to `@dispvm`, which show the target the policy resolves. In 05-5, `e2e-u36v-ndisp` calls `qrexec-client-vm @dispvm qubes.VMShell` with `qubesdb-read /name; qubesdb-read /vm-config/e2e-origin` as input. That prints the new disposable's name and the disposable template it came from; the policy daemon lines of the call are recorded too.
- Part 2: inputs sent from `e2e-u36v-upd`: `1`; 4,300, 4,301 and 4,500 digits (a 1 followed by zeros); and the two bytes `d9 a3` (one non-ASCII digit). Before each input the script unsets `updates-available` on `e2e-u36v-tpl`. After each it records `guest_rc`, the qubesd journal lines, whether qubesd is active, and `updates-available` on `e2e-u36v-tpl`. It also records `int_max_str_digits` of dom0's Python and qubesd's service environment.

Record: everything listed above.

Decision rule, part 1:

- Present: at C1, and again at C3, `default_dispvm` from `sysinfo.py` differs from `qvm-prefs`, and the `POLICY` target names the previous disposable template. They agree again only after the unrelated tag change (C2) or the start (C4).
- Absent: `sysinfo.py` and the `POLICY` target agree with `qvm-prefs` at C1 and at C3.
- Partly present: they differ at only one of C1 and C3, or `sysinfo.py` differs while the `POLICY` target doesn't.
- Report separately which disposable template the disposable of the 05-5 call came from (`e2e-origin` and the policy daemon line), and whether it equals `qvm-prefs default_dispvm` at the time of the call.

Decision rule, part 2:

- Present: 4,300 digits is handled (exit status 0 and `updates-available` set on `e2e-u36v-tpl`), while 4,301 and 4,500 digits fail with an unhandled error in the qubesd journal (for example a `ValueError` about the limit for integer string conversion) and a non-zero `guest_rc`. qubesd stays active.
- Absent: every digit input is handled, or the long inputs are refused with a handled error (no traceback and no "unhandled" in the journal).
- Report the outcome of the non-ASCII digit, and whether qubesd stayed active throughout.

Cleanup: the script removes `e2e-u36v-ndisp`, `e2e-u36v-upd`, `e2e-u36v-dvma` and `e2e-u36v-dvmc`; `steps/cleanup.sh` removes `e2e-u36v-tpl`.

### 4.6 EXP-U36-06: the `qubes.Log` receiver with two sending qubes

Behaviour to check. On the R4.4 development build the `qubes.Log` service runs `/usr/lib/qubes/vm-log` in the receiving qube. It reads lines from the calling qube and replies `OK` once before the first line and once after each line. It writes each line to the back end that the receiving qube's feature `vm-config.log-backend` selects: the journal (no feature, or `syslog`), or a file (`file://<path>`, one `<sender> <priority> <line>` per line). A leading `<N>` sets the priority. The shipped policy has no `qubes.Log` rule, so the test adds one for two sending qubes. The questions:

- (a) with the file back end and both senders sending at once, does every line stay whole, starting with one sender's name and holding one record?
- (b) with the file back end on a full filesystem, what do the senders receive, and what is stored in the file or the journal?
- (c) with the journal back end, while one sender sends 200,000 lines, do all 150 lines of a second, slower sender reach the journal? How many reach it when the second sender sends alone, and how many with journald rate limiting switched off in the receiving qube?
- (d) does a priority-0 line show up on a root login on the receiving qube's console?
- (e) where does a relative `file://` path write?

Where: B only. A: presence check P-A (the service in the 4.3.2 template).

Preconditions (`06-B1.sh` creates them): `e2e-u36v-logvm`, the receiver, an AppVM on fedora-44-xfce with netvm sys-firewall (needed only to install strace in step 06-1b); `e2e-u36v-snd1` and `e2e-u36v-snd2`, the senders, AppVMs on fedora-44-xfce with no netvm; and the test policy file `/etc/qubes/policy.d/29-e2e-u36v.policy` with exactly these two lines (lowercase file name, naming only these qubes), removed again by `06-B5.sh`:

```text
qubes.Log * e2e-u36v-snd1 e2e-u36v-logvm allow
qubes.Log * e2e-u36v-snd2 e2e-u36v-logvm allow
```

Steps (B):

1. `steps/06-B1.sh`: versions in the receiver; the decision under the shipped policy and one call under it; the test policy and its decisions. Then (a): 3 runs in which `e2e-u36v-snd1` sends 3,000 lines of 3,950 bytes and `e2e-u36v-snd2` sends 300 short numbered lines at the same time, with the `OK` counts and the `count06.sh` output of each run. Then 06-1b: the `write()` calls for one line (`strace06.sh`).
2. `steps/06-B2.sh`: (b) a 64 KiB tmpfs in the receiver, filled until 0 bytes are free; 2 lines from `e2e-u36v-snd1` and 1 from `e2e-u36v-snd2`; the file's size and content and the journal lines with the test strings; then a control line after freeing the space.
3. `steps/06-B3.sh`: (c) `e2e-u36v-snd1` sends 200,000 lines as fast as it can, and 4 seconds later `e2e-u36v-snd2` starts sending 150 numbered lines, one every 0.05 seconds. The script records the `OK` counts, the `jcount06.sh` output (lines per sender in the journal, the missing `e2e-u36v-snd2` numbers, journald's "Suppressed" lines, the unit fields of one entry per sender) and the cgroups of the `vm-log` processes during the run. It then repeats this with `e2e-u36v-snd2` alone, and then the pair again with a journald drop-in in the receiver's `/run` (`RateLimitIntervalSec=0`, `RateLimitBurst=0`), which it removes afterwards.
4. `steps/06-B4.sh`: (d) who is logged in on the receiver; `con.py` logs in as root on its console (`hvc0`) for 60 seconds; `e2e-u36v-snd1` sends `<0>e2e-u36v priority 0 test line`; the script records the console capture, the dom0 console log of the receiver (`/var/log/xen/console/guest-e2e-u36v-logvm.log`) and the receiver's journal at priority emerg.
5. `steps/06-B5.sh`: (e) `vm-config.log-backend` = `file://relative.log`, one line from `e2e-u36v-snd1`, and where `relative.log` appeared. Then it removes the policy file, checks that the decision is back to the shipped one, and removes the three qubes.

Record: everything the scripts print. In particular: per run in (a), the `OK` counts per sender, the line counts per prefix, the records inside the other sender's lines and the examples; in (b), the `OK` lines, `guest_rc`, file size and content and the journal lines; in (c), the counts per sender, the missing numbers, the "Suppressed" lines, the unit fields and the cgroups; in (d), the capture, the number of "Broadcast message" lines, the console log tail and the emerg journal lines; in (e), the path that was written.

Decision rules:

- (a) Present: in at least one run, an `e2e-u36v-snd2` record appears inside an `e2e-u36v-snd1` line, or a line starts with neither sender's name, while each sender received one `OK` per line plus one. Absent: in all 3 runs every line starts with a sender's name and all 300 `e2e-u36v-snd2` records are whole lines. Report the counts of each run.
- (b) Present: both senders received `OK` for every line (`guest_rc` 0) while the file stayed empty and the journal holds none of the test lines. Absent: a sender received an error or fewer `OK` lines, or the lines were stored in the file or the journal. The control line after freeing the space must be stored in the file; otherwise (b) is inconclusive.
- (c) Present: with the default journald settings fewer than 150 `e2e-u36v-snd2` lines are in the journal although `e2e-u36v-snd2` received 151 `OK` lines, while `e2e-u36v-snd2` alone gets all 150 stored. Then: if all 150 are stored with rate limiting off, report that the missing lines depend on journald's rate limiting; if lines are still missing, report that they don't. Absent: all 150 `e2e-u36v-snd2` lines are stored in the paired run with the default settings. Report the "Suppressed" lines and the unit fields of both senders either way.
- (d) Present: while `who` lists root on `hvc0`, the console capture or the dom0 console log shows the priority-0 line as a broadcast (for example "Broadcast message from systemd-journald"). Absent: root was logged in on `hvc0` and no broadcast appeared. Not checked: no console login could be made (`who` has no `hvc0` entry); say so.
- (e) Report the absolute path of the file that received the line, or that no file did.

On A: "not applicable on this build" if P-A shows neither `/etc/qubes-rpc/qubes.Log` nor `/usr/lib/qubes/vm-log` in the template.

Cleanup: `steps/06-B5.sh` removes the policy file and the three qubes; the journald drop-in and the tmpfs go with the receiver.

## 5. Cleanup of the environments

- A: run `steps/cleanup.sh`. Its output must show no `e2e-u36v-*` qube, no `e2e-u36v` policy file, the same `rpm -V` lines as the V.sh baseline and qubesd active. No lock may be held at the end. Copy the logs to lab host with `scp -r bare-metal host 2:/root/e2e/EXP-U36-VER-GPT2 /srv/lanes/EXP-U36-VER-GPT2/logs/A-bare-metal host 2` and leave the copy on the host in place.
- B: run `steps/cleanup.sh`, then copy the logs and screenshots: on lab host `scp -F /srv/e2e/u36v/vm/mux/ssh_config -r dom0:/root/e2e/EXP-U36-VER-GPT2 /srv/e2e/u36v/dom0-logs`, then on lab host `mkdir -p /srv/lanes/EXP-U36-VER-GPT2/logs/B-u36v && scp -r lab host:/srv/e2e/u36v/dom0-logs 'lab host:/srv/e2e/u36v/*.png' lab host:/srv/e2e/u36v/L0.txt /srv/lanes/EXP-U36-VER-GPT2/logs/B-u36v/`. Stop the lab: in dom0 `qvm-shutdown --all --wait; systemctl poweroff`; on lab host `systemctl --user stop dom0-mux@u36v`; wait until `pgrep -af 'qemu-system.*qubes-u36v'` prints nothing; `rm -rf /srv/e2e/u36v`. Check that `/srv/e2e/base/base-r44dev-20261214.qcow2` still has 28,890,103,808 bytes, mode 0444 and its old modification time.

## 6. Results

Write into your lane directory on aws (for example `/srv/qubes-lab/runs/completion-20261212/EXP-U36-VER-GPT2/`):

- `logs/`: every log and screenshot of the run (`scp -r /srv/lanes/EXP-U36-VER-GPT2/logs aws:<lane dir>/` from lab host).
- `RESULTS.md`: one table row per item, part and environment, with the columns: Item, Part, Environment (host, release, qubes-core-dom0 version, KSM state), Result, Observations that decided it (log file and line). Use one of these results: present, absent, partly present (say which part), not applicable on this build, not run (say why), inconclusive (say why).
- `results.json`: the same as a list of objects with the keys `item`, `part`, `environment`, `host`, `boot_id`, `ksm`, `versions`, `result`, `observations`, `logs`.
- Every deviation from this plan (a step skipped or changed, a command that failed, a script you had to fix) next to the result it affects. If you fix a script, keep the original and the fixed copy in `logs/`.

## Appendix A: the kit files

Each file below is byte for byte the same as `kit/<path>` next to this plan (see `kit/SHA256SUMS`). To create a file from this appendix instead, copy the block between the fences exactly.

### `bin/lib.sh`

```bash
L=/root/e2e/EXP-U36-VER-GPT2
H=$L/bin
mkdir -p "$L"

hdr() {
    echo "# $1"
    echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ) dom0_ksm_run=$(cat /sys/kernel/mm/ksm/run 2>/dev/null || echo absent)"
    head -1 /etc/qubes-release
    rpm -q qubes-core-dom0 qubes-core-qrexec-dom0 python3-qubesadmin qubes-core-admin-addon-whonix qubes-core-admin-addon-kicksecure 2>&1 | tr '\n' ' '
    echo
}

run() {
    echo "\$ $*"
    "$@" 2>&1
    local rc=$?
    echo "(rc=$rc)"
    return $rc
}

mark() {
    date +%s
}

st() {
    echo "STATE [$2] $1 power=$(qvm-ls --raw-data --fields STATE "$1" 2>&1) xid=$(xl domid "$1" 2>/dev/null || echo none)"
    qvm-prefs "$1" 2>&1 | grep -E '^(template|active_template|default_dispvm|netvm|template_for_dispvms|shutdown_timeout) ' | sed 's/^/    prefs: /'
    echo "    tags: $(qvm-tags "$1" list 2>&1 | grep -v '^created-by-' | tr '\n' ' ')"
    echo "    features: $(qvm-features "$1" 2>&1 | tr -s ' ' | tr '\n' ';')"
}

g() {
    echo "[$1 as $2]\$ $3"
    qvm-run -p --no-gui --no-autostart -u "$2" "$1" "$3" 2>&1
    echo "(rc=$?)"
}

gcall() {
    g "$1" user "printf '%s' '${5-}' | timeout $4 qrexec-client-vm $2 $3; echo guest_rc=\$?"
}

ident() {
    g "$1" root "cat /etc/whonix_version 2>/dev/null; grep -E '^(ID|VERSION_ID)=' /etc/os-release | tr '\n' ' '; echo; qubesdb-read /qubes-base-template; cat /proc/sys/kernel/random/boot_id; rpm -q qubes-core-agent 2>/dev/null || dpkg-query -W qubes-core-agent 2>/dev/null"
    run qvm-volume info "$1:root" source
}

push() {
    qvm-run -p --no-gui --no-autostart -u user "$1" "cat > /tmp/$2" < "$H/$2"
    echo "copied $2 to $1:/tmp/$2 (rc=$?)"
}

up() {
    run qvm-start "$1"
    local i
    for i in $(seq 1 60); do
        if qvm-run -p --no-gui --no-autostart "$1" true >/dev/null 2>&1; then
            echo "UP $1 xid=$(xl domid "$1")"
            return 0
        fi
        sleep 5
    done
    echo "NOT UP $1 after 300 s"
    return 1
}

down() {
    run qvm-shutdown --wait --timeout 180 "$1"
}

jpol() {
    journalctl -u qubes-qrexec-policy-daemon --since "@$1" --no-pager -o short-iso 2>&1 | grep -E -- "${2:-.}" | tail -40
}

jqd() {
    journalctl -u qubesd --since "@$1" --no-pager -o short-iso 2>&1 | grep -E -- "${2:-.}" | tail -60
}

dispvms() {
    qvm-ls --raw-data --fields NAME,CLASS,STATE,TEMPLATE | awk -F'|' '$2 == "DispVM"'
}

matrix01() {
    python3 "$H/pol.py" \
        "$1" @default qubes.GetDate \
        "$1" e2e-u36v-peer qubes.OpenURL \
        "$1" e2e-u36v-peer qubes.OpenInVM \
        "$1" e2e-u36v-peer qubes.StartApp \
        "$1" @dispvm qubes.OpenURL \
        "$1" sys-whonix sdwdate-gui.ConnectCheck \
        "$1" sys-whonix sdwdate-gui.Connect \
        "$1" sys-whonix whonix.NewStatus
}

calls01() {
    gcall "$1" @default qubes.GetDate 30
    gcall "$1" sys-whonix sdwdate-gui.ConnectCheck 20
    gcall "$1" sys-whonix sdwdate-gui.Connect 8
    gcall "$1" sys-whonix whonix.NewStatus 8
}

busy() {
    pgrep -af 'qvm-(create|clone|start|template|backup|remove)|qubes-dom0-update' | grep -v pgrep
    dmsetup info -c -o name,attr | awk '$2 ~ /s/'
}

quiet_check() {
    echo "QUIET_CHECK $(date -u +%FT%TZ)"
    echo "  other management commands and suspended device-mapper devices:"
    busy | sed 's/^/    /'
    echo "  /root/e2e/LOCK holders:"
    fuser -v /root/e2e/LOCK 2>&1 | tail -n +2 | sed 's/^/    /'
}

quiet_wait() {
    local i
    for i in $(seq 1 90); do
        [ -z "$(busy)" ] && return 0
        sleep 10
    done
    return 1
}

locked() {
    local what=$1
    shift
    if ! quiet_wait; then
        echo "LOCKED_STEP_SKIPPED [$what]: other management work kept running for 15 min"
        quiet_check
        return 1
    fi
    (
        flock 9
        echo "$(date -u +%FT%TZ) EXP-U36-VER-GPT2 START: $what (boot_id $(cat /proc/sys/kernel/random/boot_id), KSM run=$(cat /sys/kernel/mm/ksm/run 2>/dev/null || echo absent))" >> /root/e2e/SWAP.log
        quiet_check
        "$@"
        quiet_check
        echo "$(date -u +%FT%TZ) EXP-U36-VER-GPT2 END: $what" >> /root/e2e/SWAP.log
    ) 9>/root/e2e/LOCK
}

qubesd_restart() {
    local t i s
    t=$(mark)
    run systemctl restart qubesd
    for i in $(seq 1 90); do
        s=$(systemctl is-active qubesd)
        if [ "$s" = active ] || [ "$s" = failed ]; then
            break
        fi
        sleep 2
    done
    echo "QUBESD_AFTER_RESTART [$1]: $(systemctl is-active qubesd); $(systemctl show -p NRestarts -p Result -p ActiveState qubesd | tr '\n' ' ')"
    jqd "$t" 'QubesPropertyValueError|template for disposable|Failed with result|Start request repeated|Started|Traceback|Error'
}
```

### `bin/pol.py`

```python
#!/usr/bin/python3
import sys

from qrexec.exc import AccessDenied
from qrexec.policy.parser import FilePolicy, Request
from qrexec.utils import get_system_info


def decide(policy, system_info, source, target, service_arg):
    service, _, argument = service_arg.partition("+")
    try:
        request = Request(
            service, "+" + argument, source, target, system_info=system_info
        )
        rule = policy.find_matching_rule(request)
    except AccessDenied as err:
        return f"deny ({err})"
    where = f"{rule.filepath}:{rule.lineno}"
    try:
        resolution = policy.evaluate(request)
    except AccessDenied:
        return f"deny [{where}]"
    kind = type(resolution).__name__.replace("Resolution", "").lower()
    if kind == "ask":
        targets = list(resolution.targets_for_ask)
        return (
            f"ask ({len(targets)} targets offered, {target} offered: "
            f"{target in targets}, default: {resolution.default_target}) [{where}]"
        )
    return f"{kind} target={resolution.target} [{where}]"


def main():
    args = sys.argv[1:]
    if not args or len(args) % 3:
        sys.exit("usage: pol.py SOURCE TARGET SERVICE[+ARG] [SOURCE TARGET SERVICE[+ARG] ...]")
    policy = FilePolicy()
    system_info = get_system_info()
    for i in range(0, len(args), 3):
        source, target, service_arg = args[i : i + 3]
        print(
            f"POLICY {service_arg} {source} -> {target}: "
            f"{decide(policy, system_info, source, target, service_arg)}"
        )


if __name__ == "__main__":
    main()
```

### `bin/sysinfo.py`

```python
#!/usr/bin/python3
import sys

from qrexec.utils import get_system_info


def main():
    domains = get_system_info()["domains"]
    for name in sys.argv[1:]:
        entry = domains.get(name)
        if entry is None:
            print(f"SYSINFO {name}: not listed")
            continue
        print(
            f"SYSINFO {name}: type={entry.get('type')} "
            f"default_dispvm={entry.get('default_dispvm')} "
            f"template_for_dispvms={entry.get('template_for_dispvms')} "
            f"tags={sorted(entry.get('tags', []))}"
        )


if __name__ == "__main__":
    main()
```

### `bin/xmlcheck.py`

```python
#!/usr/bin/python3
import sys

from lxml import etree


def main():
    path = sys.argv[1] if len(sys.argv) > 1 else "/var/lib/qubes/qubes.xml"
    root = etree.parse(path).getroot()
    classes = {
        d.findtext("properties/property[@name='name']"): d.get("class")
        for d in root.iter("domain")
    }
    found = 0
    for domain in root.iter("domain"):
        stored = domain.find("properties/property[@name='active_template']")
        if stored is None:
            continue
        found += 1
        name = domain.findtext("properties/property[@name='name']")
        print(
            f"XML {path}: {domain.get('class')} {name} stores "
            f"active_template={stored.text} "
            f"(class of {stored.text}: {classes.get(stored.text)})"
        )
    if not found:
        print(f"XML {path}: no qube stores an active_template property")


if __name__ == "__main__":
    main()
```

### `bin/xmlfix.py`

```python
#!/usr/bin/python3
import shutil
import subprocess
import sys
import time

from lxml import etree

PATH = "/var/lib/qubes/qubes.xml"
BACKUP_DIR = "/root/e2e/EXP-U36-VER-GPT2"


def main():
    state = subprocess.run(
        ["systemctl", "is-active", "qubesd"], capture_output=True, text=True
    ).stdout.strip()
    if state not in ("failed", "inactive"):
        sys.exit(f"qubesd is {state}; run this only while qubesd is failed or stopped")
    backup = f"{BACKUP_DIR}/qubes.xml.before-fix-{int(time.time())}"
    shutil.copy2(PATH, backup)
    tree = etree.parse(PATH)
    root = tree.getroot()
    classes = {
        d.findtext("properties/property[@name='name']"): d.get("class")
        for d in root.iter("domain")
    }
    fixed = []
    for domain in root.iter("domain"):
        if domain.get("class") != "DispVM":
            continue
        stored = domain.find("properties/property[@name='active_template']")
        if stored is not None and classes.get(stored.text) == "TemplateVM":
            fixed.append(domain.findtext("properties/property[@name='name']"))
            stored.getparent().remove(stored)
    tree.write(PATH, encoding="utf-8", xml_declaration=True)
    print(f"backup={backup}; removed the stored active_template from: {fixed}")


if __name__ == "__main__":
    main()
```

### `bin/con.py`

```python
#!/usr/bin/python3
import os
import pty
import select
import signal
import sys
import time


def main():
    if len(sys.argv) != 4:
        sys.exit("usage: con.py QUBE SECONDS OUTFILE")
    qube, seconds, outfile = sys.argv[1], float(sys.argv[2]), sys.argv[3]
    pid, fd = pty.fork()
    if pid == 0:
        os.execvp("xl", ["xl", "console", qube])
    captured = bytearray()

    def read_for(duration):
        end = time.time() + duration
        while time.time() < end:
            ready, _, _ = select.select([fd], [], [], 0.5)
            if not ready:
                continue
            try:
                data = os.read(fd, 4096)
            except OSError:
                return False
            if not data:
                return False
            captured.extend(data)
        return True

    def wait_for(token, duration):
        end = time.time() + duration
        while time.time() < end:
            if token in captured:
                return True
            if not read_for(0.5):
                break
        return token in captured

    os.write(fd, b"\r")
    if wait_for(b"login:", 30):
        os.write(fd, b"root\r")
        wait_for(b"# ", 30)
    os.write(fd, b"who\r")
    read_for(seconds)
    os.write(fd, b"exit\r")
    read_for(3)
    os.kill(pid, signal.SIGTERM)
    os.waitpid(pid, 0)
    with open(outfile, "wb") as out:
        out.write(captured)
    print(f"CONSOLE {qube}: saved {len(captured)} bytes to {outfile}")


if __name__ == "__main__":
    main()
```

### `bin/gen06.py`

```python
import sys

LINES = {
    "long": (3000, lambda i: "S1-%05d " % i + "A" * 3940 + "\n"),
    "short": (300, lambda i: "S2-SEQ-%04d-END\n" % i),
    "bulk": (200000, lambda i: "S1-BULK-%06d\n" % i),
    "slow": (150, lambda i: "S2-SLOW-%04d\n" % i),
}

if len(sys.argv) != 2 or sys.argv[1] not in LINES:
    sys.exit("usage: gen06.py long|short|bulk|slow")
count, line = LINES[sys.argv[1]]
for i in range(count):
    sys.stdout.write(line(i))
```

### `bin/slow06.py`

```python
import sys
import time

if len(sys.argv) != 3:
    sys.exit("usage: slow06.py FILE SECONDS_BETWEEN_LINES")
with open(sys.argv[1]) as lines:
    for line in lines:
        sys.stdout.write(line)
        sys.stdout.flush()
        time.sleep(float(sys.argv[2]))
```

### `bin/count06.sh`

```bash
f=$1
s1=$2
s2=$3
echo "lines: $(wc -l < "$f")"
echo "starting with '$s1 <': $(grep -c "^$s1 <" "$f")"
echo "starting with '$s2 <': $(grep -c "^$s2 <" "$f")"
echo "starting with neither: $(grep -v -c -E "^($s1|$s2) <" "$f")"
echo "S2 records anywhere: $(grep -o 'S2-SEQ-[0-9]*-END' "$f" | wc -l)"
echo "S2 records inside a $s1 line: $(grep "^$s1 <" "$f" | grep -c "$s2 <6> S2-SEQ")"
echo "examples:"
grep "^$s1 <" "$f" | grep -o -E ".{30}$s2 <6> S2-SEQ-[0-9]+-END" | head -3
```

### `bin/jcount06.sh`

```bash
s=$1
s1=$2
s2=$3
echo "S1 lines in the journal: $(journalctl --since "@$s" -o cat SYSLOG_IDENTIFIER="qubes.Log($s1)" | grep -c S1-BULK)"
echo "S2 lines in the journal: $(journalctl --since "@$s" -o cat SYSLOG_IDENTIFIER="qubes.Log($s2)" | grep -c S2-SLOW)"
journalctl --since "@$s" -o cat SYSLOG_IDENTIFIER="qubes.Log($s2)" | grep -o 'S2-SLOW-[0-9]*' | sed 's/S2-SLOW-//' | sort > /tmp/got06.txt
echo "missing S2 sequence numbers: $(seq -f '%04g' 0 149 | sort | comm -23 - /tmp/got06.txt | tr '\n' ' ' | head -c 800)"
echo "journald lines about suppressed messages:"
journalctl --since "@$s" --no-pager -o short-iso | grep -E 'Suppressed [0-9]+ messages' | tail -5
echo "unit fields of one entry per sender:"
journalctl --since "@$s" -o verbose SYSLOG_IDENTIFIER="qubes.Log($s1)" -n 1 | grep -E '_SYSTEMD_(UNIT|SLICE|USER_UNIT|SESSION)=|_UID='
journalctl --since "@$s" -o verbose SYSLOG_IDENTIFIER="qubes.Log($s2)" -n 1 | grep -E '_SYSTEMD_(UNIT|SLICE|USER_UNIT|SESSION)=|_UID=' || echo "(no entry from $s2 to inspect)"
```

### `bin/strace06.sh`

```bash
f=$1
src=$2
python3 -c 'print("A" * 3950)' > /tmp/line.txt
QREXEC_REMOTE_DOMAIN=$src strace -f -e trace=write -o /tmp/st.txt /usr/lib/qubes/vm-log < /tmp/line.txt > /dev/null
grep -E 'write\([0-9]+,' /tmp/st.txt | grep -v -E 'write\(1,' > /tmp/st-log.txt
echo "write() calls to the log file for one 3,950-byte line: $(wc -l < /tmp/st-log.txt)"
echo "sizes (count, bytes):"
grep -o -E '= [0-9]+$' /tmp/st-log.txt | sort | uniq -c | sort -rn | head -5
: > "$f"
```

### `steps/V.sh`

```bash
. /root/e2e/EXP-U36-VER-GPT2/bin/lib.sh
hdr "V: versions and baseline of this dom0"
cat /etc/qubes-release
uname -r
xl info | grep -E '^(xen_major|xen_minor|xen_extra|xen_changeset|free_memory|total_memory)'
rpm -q qubes-core-dom0 qubes-core-dom0-linux qubes-core-qrexec-dom0 qubes-core-qrexec python3-qubesadmin qubes-core-admin-client qubes-core-admin-addon-whonix qubes-core-admin-addon-kicksecure qubes-db-dom0 qubes-gui-daemon xen-hypervisor python3 2>&1
rpm -qa 'libvirt-daemon*' | sort
rpm -q --changelog qubes-core-dom0 | head -8
echo "--- rpm -V baseline (the same lines must come back at the end of the run)"
rpm -V qubes-core-dom0 qubes-core-admin-addon-whonix qubes-core-admin-addon-kicksecure qubes-core-qrexec-dom0
echo "(rpm -V rc=$?)"
echo "--- sha256 of installed files"
P=$(python3 -c 'import os, qubes; print(os.path.dirname(qubes.__file__))')
for f in vm/appvm.py vm/dispvm.py vm/qubesvm.py __init__.py events.py features.py ext/vm_config.py api/internal.py api/misc.py app.py; do
    sha256sum "$P/$f"
done
for m in qubeswhonix qubeskicksecure; do
    python3 -c "import $m; print($m.__file__)" 2>/dev/null | xargs -r sha256sum
done
echo "--- qubes"
qvm-ls --raw-data --fields NAME,CLASS,STATE,TEMPLATE,NETVM
for p in clockvm default_netvm updatevm default_dispvm default_template; do
    echo "qubes-prefs $p: $(qubes-prefs $p 2>&1)"
done
echo "--- policy files"
ls -la /etc/qubes/policy.d/
echo "--- qubesd"
systemctl is-active qubesd
systemctl show -p ActiveEnterTimestamp -p NRestarts -p Environment qubesd
echo "--- shared-host state"
quiet_check
tail -5 /root/e2e/SWAP.log 2>/dev/null
echo "# END V"
```

### `steps/P-A.sh`

```bash
. /root/e2e/EXP-U36-VER-GPT2/bin/lib.sh
hdr "P-A: presence checks for items 01, 02 and 06 on this build"
echo "== P1: template clone used here and by item 05"
qvm-check -q e2e-u36v-tpl 2>/dev/null || run qvm-clone fedora-44-xfce e2e-u36v-tpl
echo "== P2: two throwaway qubes, the second one a disposable template"
run qvm-create --class AppVM --template fedora-44-xfce --label gray --property netvm= --property maxmem=1500 e2e-u36v-g1
run qvm-create --class AppVM --template fedora-44-xfce --label gray --property netvm= --property maxmem=1500 --property template_for_dispvms=True e2e-u36v-g2
echo "active_template lines in 'qvm-prefs e2e-u36v-g1': $(qvm-prefs e2e-u36v-g1 | grep -c '^active_template ')"
up e2e-u36v-g1
up e2e-u36v-g2
echo "== P3: template change while each qube runs"
run qvm-prefs e2e-u36v-g1 template e2e-u36v-tpl
run qvm-prefs e2e-u36v-g2 template e2e-u36v-tpl
st e2e-u36v-g1 P3
st e2e-u36v-g2 P3
echo "== P4: the qubes.Log service in the template"
g e2e-u36v-g1 root 'ls -la /etc/qubes-rpc/qubes.Log /usr/lib/qubes/vm-log; rpm -q qubes-core-agent'
echo "== P5: templates that carry Whonix or Kicksecure features"
for t in $(qvm-ls --raw-data --fields NAME,CLASS | awk -F'|' '$2 == "TemplateVM" {print $1}'); do
    echo "template $t: whonix-ws=$(qvm-features "$t" whonix-ws 2>/dev/null) whonix-gw=$(qvm-features "$t" whonix-gw 2>/dev/null) kicksecure=$(qvm-features "$t" kicksecure 2>/dev/null)"
done
echo "== P6: remove the two qubes (e2e-u36v-tpl stays for item 05)"
down e2e-u36v-g1
down e2e-u36v-g2
run qvm-remove -f e2e-u36v-g1 e2e-u36v-g2
echo "# END P-A"
```

### `steps/01-B1.sh`

```bash
. /root/e2e/EXP-U36-VER-GPT2/bin/lib.sh
hdr "01-B1: tags of a running qube after its template is changed (setup and first change)"
echo "== 01-0: preconditions"
qvm-ls --raw-data --fields NAME,CLASS,STATE,TEMPLATE,NETVM | grep -E 'whonix|fedora-44-xfce|debian-13-xfce|sys-|kicksecure'
c=$(qubes-prefs clockvm)
echo "clockvm=$c state=$(qvm-ls --raw-data --fields STATE "$c" 2>&1)"
grep -n -E 'GetDate|OpenURL|OpenInVM|StartApp|sdwdate|whonix' /etc/qubes/policy.d/*.policy
up sys-whonix
KS=""
for t in $(qvm-ls --raw-data --fields NAME,CLASS | awk -F'|' '$2 == "TemplateVM" {print $1}'); do
    if [ "$(qvm-features "$t" kicksecure 2>/dev/null)" = 1 ]; then
        KS=$t
    fi
done
if [ -z "$KS" ]; then
    run qvm-clone debian-13-xfce e2e-u36v-kstpl
    run qvm-features e2e-u36v-kstpl kicksecure 1
    KS=e2e-u36v-kstpl
fi
echo "template used for case K: $KS"
run qvm-create --class AppVM --template whonix-workstation-18 --label purple e2e-u36v-ws
run qvm-create --class AppVM --template fedora-44-xfce --label green --property netvm= --property maxmem=1500 e2e-u36v-fed
run qvm-create --class AppVM --template fedora-44-xfce --label blue --property netvm= --property maxmem=1500 e2e-u36v-peer
run qvm-create --class AppVM --template fedora-44-xfce --label orange --property netvm= --property maxmem=1500 e2e-u36v-ks
run qvm-create --class AppVM --template whonix-workstation-18 --label purple --property template_for_dispvms=True e2e-u36v-wsdvm
run qvm-create --class AppVM --template fedora-44-xfce --label red --property netvm= --property maxmem=1500 --property template_for_dispvms=True e2e-u36v-fdvm
run qvm-create --class DispVM --template e2e-u36v-wsdvm --label purple e2e-u36v-wsnd
for q in e2e-u36v-ws e2e-u36v-fed e2e-u36v-peer e2e-u36v-ks e2e-u36v-wsdvm e2e-u36v-fdvm e2e-u36v-wsnd; do
    st $q 01-0-created
done
Q=e2e-u36v-ws
echo "== 01-A1: $Q running on its original template"
up $Q
st $Q A1
ident $Q
t=$(mark)
matrix01 $Q
calls01 $Q
jpol $t $Q
echo "== 01-A2: first template change while it runs: whonix-workstation-18 -> fedora-44-xfce"
run qvm-prefs $Q template fedora-44-xfce
st $Q A2
ident $Q
t=$(mark)
matrix01 $Q
calls01 $Q
jpol $t $Q
echo "# END 01-B1 (leave $Q running; next: 01-B-prompt1.sh, or 01-B2.sh if the dialog check is skipped)"
```

### `steps/01-B-prompt1.sh`

```bash
. /root/e2e/EXP-U36-VER-GPT2/bin/lib.sh
hdr "01-A3 part 1: confirmation dialog for a call from the qube while the change is pending"
Q=e2e-u36v-ws
loginctl list-sessions --no-legend
pgrep -af qrexec-policy-agent | cut -c1-160
st $Q A3
mark > $L/01-A3.t
rm -f $L/01-A3-call.out
setsid bash -c "qvm-run -p --no-gui --no-autostart -u user $Q 'printf %s https://example.org/e2e-u36v | timeout 150 qrexec-client-vm e2e-u36v-peer qubes.OpenURL; echo guest_rc=\$?' > $L/01-A3-call.out 2>&1" < /dev/null > /dev/null 2>&1 &
w=""
for i in $(seq 1 20); do
    w=$(sudo -u user env DISPLAY=:0 xdotool search --onlyvisible --name 'Operation execution' 2>/dev/null | head -1)
    [ -n "$w" ] && break
    sleep 2
done
echo "DIALOG window id: ${w:-none}"
if [ -n "$w" ]; then
    sudo -u user env DISPLAY=:0 xdotool getwindowname "$w"
fi
echo "# END 01-A3 part 1 (take the screenshot now, then run 01-B-prompt2.sh)"
```

### `steps/01-B-prompt2.sh`

```bash
. /root/e2e/EXP-U36-VER-GPT2/bin/lib.sh
hdr "01-A3 part 2: close the dialog without allowing, then record the call result"
Q=e2e-u36v-ws
X="sudo -u user env DISPLAY=:0"
w=$($X xdotool search --onlyvisible --name 'Operation execution' 2>/dev/null | head -1)
echo "DIALOG window id before closing: ${w:-none}"
if [ -n "$w" ]; then
    $X xdotool windowactivate --sync "$w"
    sleep 2
    $X xdotool key Escape
    sleep 3
fi
left=$($X xdotool search --onlyvisible --name 'Operation execution' 2>/dev/null | wc -l)
echo "DIALOG windows left after Escape: $left"
if [ "$left" != 0 ] && command -v wmctrl > /dev/null; then
    $X wmctrl -c 'Operation execution'
    sleep 3
    echo "DIALOG windows left after wmctrl -c: $($X xdotool search --onlyvisible --name 'Operation execution' 2>/dev/null | wc -l)"
fi
for i in $(seq 1 80); do
    grep -q guest_rc= $L/01-A3-call.out 2>/dev/null && break
    sleep 2
done
echo "CALL output:"
cat $L/01-A3-call.out
jpol "$(cat $L/01-A3.t)" "$Q"
st $Q A3-after
echo "# END 01-A3 part 2"
```

### `steps/01-B2.sh`

```bash
. /root/e2e/EXP-U36-VER-GPT2/bin/lib.sh
hdr "01-B2: later steps of case A, then cases B, K and N"
KS=e2e-u36v-kstpl
if ! qvm-check -q $KS 2>/dev/null; then
    KS=$(for t in $(qvm-ls --raw-data --fields NAME,CLASS | awk -F'|' '$2 == "TemplateVM" {print $1}'); do
        [ "$(qvm-features "$t" kicksecure 2>/dev/null)" = 1 ] && echo "$t"
    done | head -1)
fi
echo "template used for case K: $KS"
Q=e2e-u36v-ws
echo "== 01-A4: qubesd restart while the change is pending"
qubesd_restart A4
st $Q A4
t=$(mark)
matrix01 $Q
calls01 $Q
jpol $t $Q
echo "== 01-A5: second change while it runs: -> debian-13-xfce"
run qvm-prefs $Q template debian-13-xfce
st $Q A5
matrix01 $Q
echo "== 01-A6: change back to the template it runs: -> whonix-workstation-18"
run qvm-prefs $Q template whonix-workstation-18
st $Q A6
matrix01 $Q
echo "== 01-A7: first change again: -> fedora-44-xfce"
run qvm-prefs $Q template fedora-44-xfce
st $Q A7
t=$(mark)
matrix01 $Q
calls01 $Q
jpol $t $Q
echo "== 01-A8: shutdown"
down $Q
st $Q A8
run qvm-volume info $Q:root source
echo "== 01-A9: next start"
up $Q
st $Q A9
ident $Q
t=$(mark)
matrix01 $Q
calls01 $Q
jpol $t $Q
echo "== 01-A10: restore the original template while halted"
down $Q
run qvm-prefs $Q template whonix-workstation-18
st $Q A10

Q=e2e-u36v-fed
echo "== 01-B1: $Q running on fedora-44-xfce"
up $Q
st $Q B1
ident $Q
t=$(mark)
matrix01 $Q
calls01 $Q
jpol $t $Q
echo "== 01-B2: first template change while it runs: fedora-44-xfce -> whonix-workstation-18"
run qvm-prefs $Q template whonix-workstation-18
st $Q B2
ident $Q
t=$(mark)
matrix01 $Q
calls01 $Q
jpol $t $Q
g sys-whonix root "journalctl --no-pager -o short-iso --since -10min | grep -E '$Q' | tail -20"
echo "== 01-B3: change back while it runs: -> fedora-44-xfce"
run qvm-prefs $Q template fedora-44-xfce
st $Q B3
matrix01 $Q
echo "== 01-B4: shutdown"
down $Q
st $Q B4

Q=e2e-u36v-ks
kpol() {
    python3 "$H/pol.py" $Q sys-whonix sdwdate-gui.ConnectCheck $Q sys-whonix sdwdate-gui.Connect
    gcall $Q sys-whonix sdwdate-gui.ConnectCheck 20
}
echo "== 01-K1: $Q running on fedora-44-xfce"
up $Q
st $Q K1
ident $Q
kpol
echo "== 01-K2: first change while it runs: -> $KS"
run qvm-prefs $Q template "$KS"
st $Q K2
ident $Q
kpol
echo "== 01-K3: shutdown, then start on $KS"
down $Q
st $Q K3
up $Q
st $Q K4
ident $Q
kpol
echo "== 01-K5: first change while it runs: -> fedora-44-xfce"
run qvm-prefs $Q template fedora-44-xfce
st $Q K5
ident $Q
kpol
echo "== 01-K6: shutdown"
down $Q
st $Q K6

Q=e2e-u36v-wsnd
echo "== 01-N1: named disposable $Q running on e2e-u36v-wsdvm"
up $Q
st $Q N1
ident $Q
t=$(mark)
matrix01 $Q
calls01 $Q
jpol $t $Q
echo "== 01-N2: first change while it runs: -> e2e-u36v-fdvm"
run qvm-prefs $Q template e2e-u36v-fdvm
st $Q N2
ident $Q
t=$(mark)
matrix01 $Q
calls01 $Q
jpol $t $Q
echo "== 01-N3: shutdown"
down $Q
st $Q N3
echo "# END 01-B2"
```

### `steps/02-B-path1.sh`

```bash
. /root/e2e/EXP-U36-VER-GPT2/bin/lib.sh
hdr "02-B path 1: dom0 asks for a disposable of a running disposable template with a pending template change"
D=e2e-u36v-dvm1
echo "== P1-0: baseline"
run qvm-create --class AppVM --template fedora-44-xfce --label red --property netvm= --property maxmem=1500 --property template_for_dispvms=True $D
python3 $H/xmlcheck.py
qubesd_restart P1-0-baseline
echo "== P1-1: start $D and change its template while it runs"
up $D
run qvm-prefs $D template debian-13-xfce
st $D P1-1
dispvms | cut -d'|' -f1 | sort > $L/02-p1-before.txt
echo "== P1-2: ask for a new disposable of $D"
t=$(mark)
run timeout 420 qvm-run -p --no-gui --dispvm=$D 'grep -E ^ID= /etc/os-release'
sleep 10
dispvms | cut -d'|' -f1 | sort > $L/02-p1-after.txt
echo "new disposables: $(comm -13 $L/02-p1-before.txt $L/02-p1-after.txt | tr '\n' ' ')"
for d in $(comm -13 $L/02-p1-before.txt $L/02-p1-after.txt); do
    st $d P1-2-new
done
jqd $t 'AttributeError|Traceback|Start failed|template_for_dispvms|get_feat_preload|disp[0-9]'
echo "== P1-3: what qubesd stored"
python3 $H/xmlcheck.py
echo "== P1-4: qubesd restart"
qubesd_restart P1-4
echo "# END 02-B path 1 (if qubesd is not active now, run 02-B-recover.sh before anything else)"
```

### `steps/02-B-recover.sh`

```bash
. /root/e2e/EXP-U36-VER-GPT2/bin/lib.sh
hdr "02-B recovery: remove the stored property that keeps qubesd from starting"
echo "qubesd before: $(systemctl is-active qubesd)"
python3 $H/xmlcheck.py
python3 $H/xmlfix.py
run systemctl reset-failed qubesd
run systemctl start qubesd
echo "qubesd after: $(systemctl is-active qubesd)"
python3 $H/xmlcheck.py
echo "# END 02-B recovery"
```

### `steps/02-B-path2.sh`

```bash
. /root/e2e/EXP-U36-VER-GPT2/bin/lib.sh
hdr "02-B path 2: a waiting preloaded disposable is used while its disposable template runs with a pending template change"
echo "== P2-pre: remove what path 1 left"
for d in $(dispvms | awk -F'|' '$4 == "e2e-u36v-dvm1" {print $1}'); do
    run qvm-kill $d
    run qvm-remove -f $d
done
if qvm-check -q e2e-u36v-dvm1 2>/dev/null; then
    down e2e-u36v-dvm1
    st e2e-u36v-dvm1 P2-pre
    run qvm-remove -f e2e-u36v-dvm1
fi
python3 $H/xmlcheck.py
echo "qubesd: $(systemctl is-active qubesd)"
D=e2e-u36v-dvm2
S=e2e-u36v-src
echo "== P2-0: disposable template with one preloaded disposable"
run qvm-create --class AppVM --template fedora-44-xfce --label red --property netvm= --property maxmem=1500 --property template_for_dispvms=True $D
run qvm-create --class AppVM --template fedora-44-xfce --label green --property netvm= --property maxmem=1500 $S
run qvm-prefs $S default_dispvm $D
run qvm-features $D preload-dispvm-max 1
pre=""
for i in $(seq 1 60); do
    for d in $(dispvms | awk -F'|' -v t=$D '$4 == t {print $1}'); do
        if [ "$(qvm-features $d preload-dispvm-completed 2>/dev/null)" = 1 ]; then
            pre=$d
        fi
    done
    [ -n "$pre" ] && break
    sleep 10
done
echo "waiting preloaded disposable: ${pre:-none after 10 min}"
dispvms
echo "== P2-1: start $D and change its template while it runs"
up $D
run qvm-prefs $D template debian-13-xfce
st $D P2-1
up $S
dispvms | cut -d'|' -f1 | sort > $L/02-p2-before.txt
echo "== P2-2: $S uses its @dispvm"
t=$(mark)
g $S user "printf 'grep -E ^ID= /etc/os-release\n' | timeout 180 qrexec-client-vm @dispvm qubes.VMShell; echo guest_rc=\$?"
for i in $(seq 1 12); do
    sleep 10
    dispvms | cut -d'|' -f1 | sort > $L/02-p2-after.txt
    [ -n "$(comm -13 $L/02-p2-before.txt $L/02-p2-after.txt)" ] && break
done
sleep 30
dispvms | cut -d'|' -f1 | sort > $L/02-p2-after.txt
echo "new disposables: $(comm -13 $L/02-p2-before.txt $L/02-p2-after.txt | tr '\n' ' ')"
for d in $(comm -13 $L/02-p2-before.txt $L/02-p2-after.txt); do
    st $d P2-2-new
done
jpol $t $S
jqd $t 'AttributeError|Traceback|Start failed|template_for_dispvms|get_feat_preload|preload|disp[0-9]'
echo "== P2-3: what qubesd stored"
python3 $H/xmlcheck.py
echo "== P2-4: qubesd restart"
qubesd_restart P2-4
echo "# END 02-B path 2 (if qubesd is not active now, run 02-B-recover.sh, then 02-B-clean.sh)"
```

### `steps/02-B-clean.sh`

```bash
. /root/e2e/EXP-U36-VER-GPT2/bin/lib.sh
hdr "02-B cleanup"
run qvm-features --unset e2e-u36v-dvm2 preload-dispvm-max
for d in $(dispvms | awk -F'|' '$4 == "e2e-u36v-dvm1" || $4 == "e2e-u36v-dvm2" {print $1}'); do
    run qvm-kill $d
    run qvm-remove -f $d
done
for q in e2e-u36v-src e2e-u36v-dvm2 e2e-u36v-dvm1; do
    if qvm-check -q $q 2>/dev/null; then
        down $q
        run qvm-remove -f $q
    fi
done
python3 $H/xmlcheck.py
qubesd_restart 02-final
dispvms
echo "# END 02-B cleanup"
```

### `steps/03.sh`

```bash
. /root/e2e/EXP-U36-VER-GPT2/bin/lib.sh
ENVIRONMENT=${1:?usage: 03.sh A|B}
hdr "03-$ENVIRONMENT: reported power state after a shutdown that ends near shutdown_timeout"
Q=e2e-u36v-slow
T=20
STUCK=0
LAST=0

arm() {
    g $Q root "mkdir -p /run/systemd/system && printf '%s\n' '[Unit]' 'Description=e2e-u36v hold at stop' '[Service]' 'Type=oneshot' 'RemainAfterExit=yes' 'ExecStart=/bin/true' 'ExecStop=/bin/sleep $1' 'TimeoutStopSec=300' > /run/systemd/system/e2e-u36v-hold.service && systemctl daemon-reload && systemctl start e2e-u36v-hold.service && systemctl is-active e2e-u36v-hold.service"
}

clear_state() {
    if [ "$ENVIRONMENT" = B ]; then
        qubesd_restart "$1"
    else
        locked "qubesd restart to clear the reported state of $Q" qubesd_restart "$1"
    fi
}

trial() {
    local hold=$1 t0 t1 tj dg s5 s35 lv i
    up $Q || return 1
    if [ "$hold" != 0 ]; then
        arm "$hold"
    fi
    tj=$(mark)
    t0=$(date +%s.%N)
    run qvm-shutdown --wait $Q
    t1=$(date +%s.%N)
    LAST=$(python3 -c "print(round($t1 - $t0, 2))")
    dg=no
    for i in $(seq 1 90); do
        if ! xl domid $Q > /dev/null 2>&1; then
            dg=yes
            break
        fi
        sleep 1
    done
    sleep 5
    s5=$(qvm-ls --raw-data --fields STATE $Q)
    lv=$(virsh -c xen:/// domstate $Q 2>&1 | head -1)
    sleep 30
    s35=$(qvm-ls --raw-data --fields STATE $Q)
    echo "TRIAL hold=$hold shutdown_timeout=$(qvm-prefs $Q shutdown_timeout) shutdown_call=${LAST}s xen_domain_gone=$dg libvirt=$lv state_after_5s=$s5 state_after_35s=$s35"
    if [ "$dg" = yes ] && [ "$s35" != Halted ]; then
        STUCK=$((STUCK + 1))
        echo "== state differs from Xen and libvirt after trial hold=$hold"
        run xl list
        run qvm-start $Q
        st $Q after-start-attempt
        run qvm-shutdown $Q
        st $Q after-shutdown-attempt
        run qvm-kill $Q
        st $Q after-kill-attempt
        jqd $tj "$Q|imeout|invalid domain|Halted|Shutdown|Killing"
        clear_state "trial-$hold"
        st $Q after-qubesd-restart
    elif [ "$dg" = no ]; then
        run qvm-kill $Q
    fi
}

run qvm-create --class AppVM --template fedora-44-xfce --label gray --property netvm= --property maxmem=1000 $Q
echo "== 03-0: baseline, 10 shutdowns without a hold at the default shutdown_timeout"
for n in $(seq 1 10); do
    trial 0
done
BASE=$STUCK
echo "BASELINE trials with a differing state: $BASE of 10"
STUCK=0
echo "== 03-1: calibration, 5 s hold at the default shutdown_timeout"
trial 5
C=$LAST
echo "CALIBRATION a shutdown with a 5 s hold took ${C}s"
run qvm-prefs $Q shutdown_timeout $T
HOLDS=$(python3 -c "b = $T - ($C - 5); print(' '.join(str(round(b + k, 2)) for k in (-2.0, -1.5, -1.0, -0.75, -0.5, -0.25, 0.0, 0.25, 0.5)))")
echo "== 03-2: sweep with shutdown_timeout $T s, holds: $HOLDS"
for h in $HOLDS; do
    trial "$h"
    if [ "$STUCK" -ge 2 ]; then
        break
    fi
    if [ "$(qvm-ls --raw-data --fields STATE $Q)" != Halted ]; then
        echo "the qube is not Halted after this trial; the sweep stops here"
        break
    fi
done
echo "SUMMARY 03-$ENVIRONMENT: baseline_differing=$BASE/10 calibration=${C}s shutdown_timeout=${T}s sweep_differing=$STUCK"
echo "== 03-3: cleanup"
if xl domid $Q > /dev/null 2>&1; then
    run qvm-kill $Q
fi
run qvm-remove -f $Q
echo "# END 03-$ENVIRONMENT"
```

### `steps/04.sh`

```bash
. /root/e2e/EXP-U36-VER-GPT2/bin/lib.sh
hdr "04: vm-config feature values of 3,071 bytes and more"

setval() {
    local q=$1 name=$2 n=$3 v
    v=$(head -c "$n" /dev/zero | tr '\0' a)
    echo "\$ qvm-features $q vm-config.$name <value of $n bytes>"
    qvm-features "$q" "vm-config.$name" "$v" 2>&1
    echo "(rc=$?)"
    echo "stored by qubesd: $(qvm-features "$q" "vm-config.$name" 2>/dev/null | tr -d '\n' | wc -c) bytes"
}

settle() {
    local i
    for i in $(seq 1 24); do
        [ "$(qvm-ls --raw-data --fields STATE "$1")" = Halted ] && return 0
        sleep 5
    done
    return 1
}

new() {
    run qvm-create --class AppVM --template fedora-44-xfce --label gray --property netvm= --property maxmem=1000 "$1"
}

echo "== 04-1: running qube, values of 3071, 3072 and 4096 bytes"
Q=e2e-u36v-cfga
new $Q
up $Q
for n in 3071 3072 4096; do
    t=$(mark)
    setval $Q v$n $n
    g $Q root "printf 'in the qube QubesDB: '; qubesdb-read /vm-config/v$n 2>&1 | tr -d '\n' | wc -c"
    jqd $t 'qubesdb|rror|nhandled|Traceback|vm-config'
done
down $Q
run qvm-remove -f $Q

echo "== 04-2: halted qube, a 4096-byte value, then qvm-start"
Q=e2e-u36v-cfgb
new $Q
setval $Q big 4096
t=$(mark)
run timeout 400 qvm-start $Q
settle $Q
st $Q 04-2-after-start
run bash -c "xl list | grep -E '^Name|$Q'"
run virsh -c xen:/// domstate $Q
jqd $t "$Q|qubesdb|Task exception|kill|Cancelling|Traceback|rror"
echo "== 04-3: qvm-kill"
run qvm-kill $Q
settle $Q
st $Q 04-3-after-kill
run bash -c "xl list | grep -E '^Name|$Q'"
if xl domid $Q > /dev/null 2>&1; then
    run xl destroy $Q
    settle $Q
    st $Q 04-3-after-xl-destroy
fi
run qvm-remove -f $Q

echo "== 04-4: control A, 3071 bytes set while halted, then qvm-start"
Q=e2e-u36v-cfgc
new $Q
setval $Q ok 3071
up $Q
g $Q root "printf 'in the qube QubesDB: '; qubesdb-read /vm-config/ok | tr -d '\n' | wc -c"
down $Q
run qvm-remove -f $Q

echo "== 04-5: control B, a start that fails for another reason (qrexec_timeout 1)"
Q=e2e-u36v-cfgd
new $Q
run qvm-prefs $Q qrexec_timeout 1
t=$(mark)
run timeout 400 qvm-start $Q
settle $Q
st $Q 04-5-after-start
run bash -c "xl list | grep -E '^Name|$Q'"
jqd $t "$Q|Task exception|kill|Cancelling|Traceback|rror"
if xl domid $Q > /dev/null 2>&1; then
    run qvm-kill $Q
    settle $Q
fi
run qvm-remove -f $Q
echo "# END 04"
```

### `steps/05.sh`

```bash
. /root/e2e/EXP-U36-VER-GPT2/bin/lib.sh
hdr "05: system information for a named disposable, and qubes.NotifyUpdates input sizes"
N=e2e-u36v-ndisp

show05() {
    echo "-- $1"
    echo "qvm-prefs: template=$(qvm-prefs $N template) default_dispvm=$(qvm-prefs $N default_dispvm)"
    python3 "$H/sysinfo.py" $N
    python3 "$H/pol.py" $N @dispvm qubes.OpenURL $N @dispvm qubes.VMShell
}

echo "== 05-1: two disposable templates and a named disposable"
for d in e2e-u36v-dvma e2e-u36v-dvmc; do
    run qvm-create --class AppVM --template fedora-44-xfce --label red --property netvm= --property maxmem=1500 --property template_for_dispvms=True $d
    run qvm-features $d vm-config.e2e-origin "${d#e2e-u36v-}"
done
run qvm-create --class DispVM --template e2e-u36v-dvma --label red $N
show05 C0-created-on-dvma
echo "== 05-2: change the template of the halted named disposable"
run qvm-prefs $N template e2e-u36v-dvmc
show05 C1-after-change-to-dvmc
echo "== 05-3: an unrelated tag change on another qube"
run qvm-tags e2e-u36v-dvma add e2e-u36v-probe
run qvm-tags e2e-u36v-dvma del e2e-u36v-probe
show05 C2-after-unrelated-tag-change
echo "== 05-4: change back while halted, then start"
run qvm-prefs $N template e2e-u36v-dvma
show05 C3-after-change-back-to-dvma
up $N
show05 C4-after-start
echo "== 05-5: a @dispvm call from the named disposable"
t=$(mark)
g $N user "printf 'qubesdb-read /name; qubesdb-read /vm-config/e2e-origin\n' | timeout 300 qrexec-client-vm @dispvm qubes.VMShell; echo guest_rc=\$?"
jpol $t $N
down $N
run qvm-remove -f $N

echo "== 05-6: qubes.NotifyUpdates inputs sent from a qube"
qvm-check -q e2e-u36v-tpl 2>/dev/null || run qvm-clone fedora-44-xfce e2e-u36v-tpl
U=e2e-u36v-upd
run qvm-create --class AppVM --template e2e-u36v-tpl --label gray --property netvm= --property maxmem=1000 $U
systemctl show qubesd -p Environment
python3 -c 'import sys; print("dom0 python", sys.version.split()[0], "int_max_str_digits", sys.get_int_max_str_digits())'
up $U

notify() {
    local label=$1 cmd=$2 t
    qvm-features --unset e2e-u36v-tpl updates-available 2> /dev/null
    t=$(mark)
    echo "-- input: $label"
    g $U user "$cmd | timeout 30 qrexec-client-vm dom0 qubes.NotifyUpdates; echo guest_rc=\$?"
    jqd $t 'NotifyUpdates|ValueError|Exceeds|nhandled|Traceback|ProtocolError'
    echo "qubesd: $(systemctl is-active qubesd); e2e-u36v-tpl updates-available: $(qvm-features e2e-u36v-tpl updates-available 2> /dev/null || echo unset)"
}

notify "1" "printf 1"
for n in 4300 4301 4500; do
    notify "$n ASCII digits" "python3 -c \"import sys; sys.stdout.write('1' + '0' * ($n - 1))\""
done
notify "one non-ASCII digit (U+0663, UTF-8 bytes d9 a3)" "printf '\\331\\243'"
down $U
run qvm-remove -f $U
echo "== 05-7: cleanup"
run qvm-remove -f e2e-u36v-dvma e2e-u36v-dvmc
echo "# END 05 (e2e-u36v-tpl is removed by cleanup.sh)"
```

### `steps/06-B1.sh`

```bash
. /root/e2e/EXP-U36-VER-GPT2/bin/lib.sh
hdr "06-1: qubes.Log receiver with two senders, file back end"
R=e2e-u36v-logvm
S1=e2e-u36v-snd1
S2=e2e-u36v-snd2
P=/etc/qubes/policy.d/29-e2e-u36v.policy
F=/home/user/e2e-u36v.log
echo "== 06-0: qubes and the shipped policy"
run qvm-create --class AppVM --template fedora-44-xfce --label orange --property netvm=sys-firewall --property maxmem=1500 $R
run qvm-create --class AppVM --template fedora-44-xfce --label orange --property netvm= --property maxmem=1500 $S1
run qvm-create --class AppVM --template fedora-44-xfce --label orange --property netvm= --property maxmem=1500 $S2
up $R
up $S1
up $S2
g $R root 'rpm -q qubes-core-agent qubes-utils-libs systemd glibc; sha256sum /usr/lib/qubes/vm-log; ls -la /etc/qubes-rpc/qubes.Log'
grep -rn 'qubes.Log' /etc/qubes/policy.d/ || echo "no qubes.Log line in /etc/qubes/policy.d"
python3 $H/pol.py $S1 $R qubes.Log
gcall $S1 $R qubes.Log 20 'shipped policy probe'
echo "== 06-0b: test policy for the two senders"
printf '%s\n' "qubes.Log * $S1 $R allow" "qubes.Log * $S2 $R allow" > $P
run cat $P
python3 $H/pol.py $S1 $R qubes.Log $S2 $R qubes.Log
echo "== 06-1: file back end, both senders at the same time, 3 runs"
push $S1 gen06.py
push $S2 gen06.py
push $R count06.sh
g $S1 user 'python3 /tmp/gen06.py long > /tmp/s1.txt; wc -l /tmp/s1.txt'
g $S2 user 'python3 /tmp/gen06.py short > /tmp/s2.txt; wc -l /tmp/s2.txt'
run qvm-features $R vm-config.log-backend file://$F
for r in 1 2 3; do
    g $R user ": > $F"
    qvm-run -p --no-gui --no-autostart -u user $S1 "qrexec-client-vm $R qubes.Log < /tmp/s1.txt | grep -c OK" > $L/06-1-run$r-s1.out 2>&1 &
    p1=$!
    sleep 1
    qvm-run -p --no-gui --no-autostart -u user $S2 "qrexec-client-vm $R qubes.Log < /tmp/s2.txt | grep -c OK" > $L/06-1-run$r-s2.out 2>&1 &
    p2=$!
    wait $p1 $p2
    echo "RUN $r OK replies: $S1=$(cat $L/06-1-run$r-s1.out) for 3000 lines, $S2=$(cat $L/06-1-run$r-s2.out) for 300 lines"
    g $R user "bash /tmp/count06.sh $F $S1 $S2"
done
echo "== 06-1b: write() calls for one 3,950-byte line (needs strace in the receiver)"
g $R root 'dnf -y -q install strace > /dev/null 2>&1; rpm -q strace'
push $R strace06.sh
g $R user "bash /tmp/strace06.sh $F $S1"
echo "# END 06-B1"
```

### `steps/06-B2.sh`

```bash
. /root/e2e/EXP-U36-VER-GPT2/bin/lib.sh
hdr "06-2: file back end on a full filesystem"
R=e2e-u36v-logvm
S1=e2e-u36v-snd1
S2=e2e-u36v-snd2
M=/mnt/e2e-u36v-full
g $R root "mkdir -p $M && mount -t tmpfs -o size=64k,mode=1777 tmpfs $M && df -B1 $M | tail -1"
g $R user "touch $M/e2e-u36v.log; dd if=/dev/zero of=$M/fill bs=4k 2>&1 | tail -1; df -B1 $M | tail -1; ls -la $M"
run qvm-features $R vm-config.log-backend file://$M/e2e-u36v.log
g $R root 'date +%s > /tmp/t62; cat /tmp/t62'
g $S1 user "printf 'full fs line 1 from snd1\nfull fs line 2 from snd1\n' | timeout 30 qrexec-client-vm $R qubes.Log; echo guest_rc=\$?"
g $S2 user "printf 'full fs line 1 from snd2\n' | timeout 30 qrexec-client-vm $R qubes.Log; echo guest_rc=\$?"
g $R root "ls -la $M/e2e-u36v.log; cat $M/e2e-u36v.log; journalctl --no-pager -o short-iso --since @\$(cat /tmp/t62) | grep -E 'qubes.Log|full fs line' | tail -10"
echo "== 06-2b: control after freeing space"
g $R user "rm -f $M/fill; df -B1 $M | tail -1"
g $S1 user "printf 'line after freeing space\n' | timeout 30 qrexec-client-vm $R qubes.Log; echo guest_rc=\$?"
g $R root "ls -la $M/e2e-u36v.log; cat $M/e2e-u36v.log"
g $R root "umount $M"
echo "# END 06-B2"
```

### `steps/06-B3.sh`

```bash
. /root/e2e/EXP-U36-VER-GPT2/bin/lib.sh
hdr "06-3: journal back end, one sender sends many lines while a second sender sends 150"
R=e2e-u36v-logvm
S1=e2e-u36v-snd1
S2=e2e-u36v-snd2
push $S1 gen06.py
push $S2 gen06.py
push $S2 slow06.py
push $R jcount06.sh
run qvm-features --unset $R vm-config.log-backend
g $S1 user 'python3 /tmp/gen06.py bulk > /tmp/bulk.txt; wc -l /tmp/bulk.txt'
g $S2 user 'python3 /tmp/gen06.py slow > /tmp/slow.txt; wc -l /tmp/slow.txt'
g $R root 'systemd-analyze cat-config systemd/journald.conf | grep -v "^#" | grep -E "RateLimit|ForwardToWall|MaxLevelWall|Storage|SystemMaxUse" || echo "journald.conf: no settings outside comments"'

both() {
    local label=$1 s p1 p2
    s=$(qvm-run -p --no-gui --no-autostart -u root $R 'date +%s')
    echo "-- $label (receiver clock $s)"
    qvm-run -p --no-gui --no-autostart -u user $S1 "qrexec-client-vm $R qubes.Log < /tmp/bulk.txt | grep -c OK" > $L/06-3-$label-s1.out 2>&1 &
    p1=$!
    sleep 4
    g $R root 'for p in $(pgrep -f /usr/lib/qubes/vm-log); do echo "vm-log pid $p: $(cat /proc/$p/cgroup)"; done'
    qvm-run -p --no-gui --no-autostart -u user $S2 "python3 /tmp/slow06.py /tmp/slow.txt 0.05 | qrexec-client-vm $R qubes.Log | grep -c OK" > $L/06-3-$label-s2.out 2>&1 &
    p2=$!
    wait $p1 $p2
    echo "OK replies: $S1=$(cat $L/06-3-$label-s1.out) for 200000 lines, $S2=$(cat $L/06-3-$label-s2.out) for 150 lines"
    sleep 5
    g $R root "bash /tmp/jcount06.sh $s $S1 $S2"
}

both default-journald
echo "== 06-3b: the second sender alone"
s=$(qvm-run -p --no-gui --no-autostart -u root $R 'date +%s')
echo "OK replies: $S2=$(qvm-run -p --no-gui --no-autostart -u user $S2 "python3 /tmp/slow06.py /tmp/slow.txt 0.05 | qrexec-client-vm $R qubes.Log | grep -c OK") for 150 lines"
sleep 5
g $R root "bash /tmp/jcount06.sh $s $S1 $S2"
echo "== 06-3c: journald rate limiting switched off in the receiver"
g $R root 'mkdir -p /run/systemd/journald.conf.d && printf "[Journal]\nRateLimitIntervalSec=0\nRateLimitBurst=0\n" > /run/systemd/journald.conf.d/e2e-u36v.conf && systemctl restart systemd-journald && systemd-analyze cat-config systemd/journald.conf | grep -E "^RateLimit"'
both rate-limit-off
g $R root 'rm -f /run/systemd/journald.conf.d/e2e-u36v.conf && systemctl restart systemd-journald && echo "journald drop-in removed"'
echo "# END 06-B3"
```

### `steps/06-B4.sh`

```bash
. /root/e2e/EXP-U36-VER-GPT2/bin/lib.sh
hdr "06-4: a priority-0 line while root is logged in on the receiver's console"
R=e2e-u36v-logvm
S1=e2e-u36v-snd1
g $R root 'who; echo "who rc=$?"; systemctl is-active serial-getty@hvc0.service'
python3 $H/con.py $R 60 $L/06-4-console.txt > $L/06-4-con.out 2>&1 &
c=$!
sleep 20
g $R root 'who'
g $S1 user "printf '<0>e2e-u36v priority 0 test line\n' | timeout 30 qrexec-client-vm $R qubes.Log; echo guest_rc=\$?"
wait $c
cat $L/06-4-con.out
echo "console capture, carriage returns removed:"
tr -d '\r' < $L/06-4-console.txt | tail -40
echo "'Broadcast message' lines in the capture: $(grep -a -c 'Broadcast message' $L/06-4-console.txt)"
echo "dom0 console log of the receiver:"
tail -30 /var/log/xen/console/guest-$R.log
g $R root 'journalctl --no-pager -o short-iso -p emerg --since -5min | tail -5'
echo "# END 06-B4"
```

### `steps/06-B5.sh`

```bash
. /root/e2e/EXP-U36-VER-GPT2/bin/lib.sh
hdr "06-5: a relative file:// path, then cleanup of item 06"
R=e2e-u36v-logvm
S1=e2e-u36v-snd1
S2=e2e-u36v-snd2
run qvm-features $R vm-config.log-backend file://relative.log
g $S1 user "printf 'relative path test line\n' | timeout 30 qrexec-client-vm $R qubes.Log; echo guest_rc=\$?"
g $R root 'ls -la /home/user/relative.log /relative.log 2>&1; tail -3 /home/user/relative.log 2>/dev/null; find / -xdev -name relative.log 2>/dev/null | head'
echo "== 06-6: cleanup"
run rm -f /etc/qubes/policy.d/29-e2e-u36v.policy
python3 $H/pol.py $S1 $R qubes.Log
for q in $S1 $S2 $R; do
    down $q
done
run qvm-remove -f $S1 $S2 $R
echo "# END 06-B5"
```

### `steps/cleanup.sh`

```bash
. /root/e2e/EXP-U36-VER-GPT2/bin/lib.sh
hdr "cleanup: every e2e-u36v qube, disposables made from them, the test policy file"
for d in $(dispvms | awk -F'|' '$4 ~ /^e2e-u36v-/ {print $1}'); do
    run qvm-kill $d
    run qvm-remove -f $d
done
for pass in 1 2 3; do
    for q in $(qvm-ls --raw-list | grep '^e2e-u36v-'); do
        if [ "$(qvm-ls --raw-data --fields STATE $q)" != Halted ]; then
            qvm-kill $q > /dev/null 2>&1
        fi
        qvm-remove -f $q > /dev/null 2>&1 && echo "removed $q (pass $pass)"
    done
done
echo "e2e-u36v qubes left: $(qvm-ls --raw-list | grep '^e2e-u36v-' | tr '\n' ' ')"
rm -f /etc/qubes/policy.d/29-e2e-u36v.policy
ls /etc/qubes/policy.d/ | grep -i u36v || echo "no e2e-u36v policy file"
python3 $H/xmlcheck.py
echo "--- rpm -V at the end (compare with the baseline in V.log)"
rpm -V qubes-core-dom0 qubes-core-admin-addon-whonix qubes-core-admin-addon-kicksecure qubes-core-qrexec-dom0
echo "(rpm -V rc=$?)"
systemctl is-active qubesd
quiet_check
echo "# END cleanup"
```
