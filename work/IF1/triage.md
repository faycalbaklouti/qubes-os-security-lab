# IF1 triage (QubesOS/qubes-issues, open, `affects-4.3`, labels `C: core` and `C: storage`)

Candidate list: GitHub issue search on 12 Dec 2026, 100 issues (`cands.json`). Timeline of each issue read on 13 Dec 00:xx UTC
(cross-referenced PRs, referenced commits, comments in the last 30 days) in `timelines.json`. Lane limit: at most 2 fixes.
Claims for #10926 and #9890 are in `ISSUE-FIX-CLAIMS.txt` (IF1, 2026-12-12T22:07:29Z).

| Issue | Title | Decision | Reason | Linked PRs (timeline) |
|---|---|---|---|---|
| #8867 | dom0 backup doesn't work if there are files with immutable attribute | being worked on | another lane of ours commented on 12 Dec |  |
| #8618 | If a VM was created by another VM that no longer exists, using it as a disposabl | being worked on | our open PR linked | qubes-core-admin#1025:open |
| #9963 | DispVM templates restored in paranoid mode are broken | being worked on | our open PR linked (core-admin#1025; restore fix core-admin#1026) | qubes-core-admin#1025:open |
| #9739 | Some fatal backup errors cause the backup system to silently hang forever (unles | being worked on | our open PR linked | qubes-core-admin#1024:open |
| #11373 | qubes.GetDate has no lock or timeout and can exhaust dom0's 1024-page xen_gntall | skip | opened by us (faycalbaklouti); our PRs already linked | qubes-core-admin#1016:open, qubes-core-admin-linux#253:open, qubes-core-qubesdb#89:open |
| #11318 | qubes-core-admin: named disposables lose inherited firewall rules after qubesd r | skip | opened by us; our PR linked | qubes-core-admin#1000:open |
| #11319 | qubes-core-admin: temporary expire= firewall rules stay active in sys-firewall a | skip | opened by us; our PR linked | qubes-core-admin#999:open |
| #11269 | qubes.openURL (qubes-open) does not handle URLs with regex metacharacters proper | skip | qubes-open is VM-side (core-agent-linux), outside IF1; active discussion 10 Dec |  |
| #11121 | qmemman constantly tries to give memory to preloaded disposables | being worked on | active maintainer diagnosis (ben-grande, marmarek, piotrbartman); linked PRs | qubes-core-admin#888:closed(merged), qubes-core-admin#1006:open |
| #10443 | qubes.WaitForSession processes keep accumulating with preloaded DispVMs | being worked on | ben-grande's merged qrexec/agent fixes; outside IF1 (qrexec, agent) | qubes-mgmt-salt-dom0-virtual-machines#88:closed, qubes-core-qrexec#217:closed(merged), qubes-core-agent-linux#625:closed(merged) |
| #11337 | GUI shudown from a malicious guest sending notifications | skip | GUI notification path, outside IF1 |  |
| #11311 | `ipv6` feature is not described in `man qvm-features` | being worked on | open PR core-admin-client#539 (docs) | qubes-core-admin-client#539:open |
| #11286 | Libvirt marks unpaused qube as running when it could be suspended | being worked on | open PRs by ben-grande and hippalectryon-0 (libvirt) | qubes-core-admin#921:open, qubes-core-libvirt#57:open |
| #9801 | Empty HVM cannot be started from ISO file | not taken | needs an ISO boot flow to diagnose; lane limit of 2 fixes |  |
| #4493 | Backup restore finishes with error: `failed to decrypt [...]: b'scrypt: Passphra | skip | long-running P: critical backup decryption report with partial merged fixes; not a small fix | qubes-linux-firmware#14:closed(merged), qubes-core-admin#945:closed(merged) |
| #3964 | ERROR: Logical Volume "vm-sys-<vm-name>-root-snap" already exists in volume grou | skip | long-standing LVM snapshot race (70 comments); earlier PR closed; not a small fix | qubes-core-admin#495:closed |
| #4419 | VMs fail to start because adjusting filesystem size times out | being worked on | open core-agent-linux#694 (crass); VM side | qubes-core-agent-linux#693:closed, qubes-core-agent-linux#694:open |
| #951 | Fix/work around vchan "loopback" connection | skip | design-level vchan loopback work, outside IF1 | qubes-core-admin#255:closed(merged) |
| #11212 | Backend does not expose block device size via API | skip | feature request (new API field), not a defect |  |
| #10829 | Possible to attach already-mounted block device to a VM | skip | needs a maintainer decision on blocking mounted devices |  |
| #11075 | Attaching, removing and re-attaching a disk partition to a qube results in error | not taken | plausible block-device bug; needs diagnosis; lane limit |  |
| #10168 | Trying to add a k=v feature through `tag-created-vm-with` causes `qvm-create` to | not taken | doable in core-admin ext/admin (tag-created-vm-with), near our open core-admin#1010; lane limit |  |
| #11194 | Confusion about "Open in VM" target list | skip | UX/design question about the Open in VM target list |  |
| #11187 | qrexec refuses /dev/tcp/host/port symlink from /etc/qubes-rpc/service+arg | being worked on | open core-qrexec#255; qrexec, outside IF1 | qubes-core-qrexec#255:open |
| #11163 | qrexec-agent (env_buf[64]) and qubes-gui-runuser (env_buf[256]) fail silently wh | skip | VM-side qrexec-agent / gui-runuser, outside IF1 |  |
| #10957 | Attaching block device with broken journal header breaks in unexpected and hard- | skip | VM-side filesystem behaviour, outside IF1 |  |
| #11128 | qvm-block attach doesn't properly check for validity of frontend-dev option valu | not taken | doable (qvm-block frontend-dev validation in core-admin ext/block); lane limit |  |
| #11109 | qvm-volume info prints non-human readable timestamps | not taken | small and doable (qvm-volume info timestamps, core-admin-client); lane limit; good next candidate |  |
| #11059 | qrexec calls from a single qube fail above ~10–25 concurrent: xenstored per-doma | being worked on | our open core-qrexec#257; qrexec, outside IF1 | qubes-core-qrexec#257:open |
| #11058 | qubes-qrexec-policy-daemon: Restart=no and no failure signal — once it dies, qre | skip | qrexec policy daemon unit, outside IF1 |  |
| #11055 | qubes-core-agent-linux: eval-based argument parsing in qubes.Restore / qubes.Bac | skip | VM-side core-agent-linux scripts, outside IF1 |  |
| #9181 | `man qvm-run` gives misleading documentation of `--gui` and `--no-gui` | obsolete? | docs PR core-admin-client#490 merged; issue awaits release/closing | qubes-core-admin-client#490:closed(merged) |
| #11017 | @dispvm:<template> policy not working | skip | qrexec policy, outside IF1 |  |
| #10999 | Error when starting Standalone with attached iso | not taken | Standalone with ISO start error; needs diagnosis; lane limit |  |
| #11000 | qrexec-fork-server doesn't refresh environment variables on forked services (e.g | skip | VM-side qrexec-fork-server, outside IF1 |  |
| #10726 | different shutdown methods are undocumented and not differentiated | obsolete? | docs PR core-admin-client#451 merged | qubes-core-admin-client#451:closed(merged) |
| #10019 | Restarting qube with WWAN modem fails, unknown header 127 | skip | needs WWAN modem hardware |  |
| #10832 | VM exposes attached block-device as new block-device | skip | VM-side udev behaviour, outside IF1 |  |
| #9310 | Upgrading packages `qubes-core-admin-client`, `python3-qubesadmin` probably shou | skip | packaging behaviour change needs a maintainer decision |  |
| #9397 | `qvm-template` ignores extra repos when run with `--enablerepo` | not taken | doable (qvm-template --enablerepo, core-admin-client); lane limit |  |
| #10933 | Low resolution icon used for qubes icon extraction | skip | icon extraction is in desktop/gui components, outside IF1 |  |
| #3821 | HVM stub-domain occasionally runs out of memory | skip | stubdomain memory sizing (Xen/stubdom), outside IF1 |  |
| #7414 | qvm-template fails silently with repo_gpgcheck=1 | skip | partly fixed by merged core-agent-linux#451; remainder needs re-diagnosis | qubes-core-agent-linux#451:closed(merged) |
| #6475 | Cannot create qube named a_cmeta | not taken | P: minor, diagnosed (LVM name clash); lane limit |  |
| #8847 | RPC service ctap.ClientPin is called 4 times for a single use of the PIN | skip | CTAP proxy, outside IF1 |  |
| #8646 | Dom0 fails to be source of interactive policy prompt | skip | qrexec policy prompt, outside IF1 |  |
| #9810 | Management console window does not inform which qube it is connected to | skip | management console UX, linked ansible PR merged; outside IF1 | qubes-ansible#15:closed(merged) |
| #9657 | Thunar context menu option to move files will delete them if sent to standard Di | being worked on | open core-qrexec#250 / core-admin#926 (hippalectryon-0) | qubes-core-qrexec#250:open, qubes-core-admin#926:open |
| #10936 | dom0 qvm-copy-to-vm failes with incorrect error - link has been severed. | not taken | doable (dom0 qvm-copy-to-vm error text, core-admin-linux); lane limit |  |
| #10534 | Audio VM causes many failed qrexec policy notifications | being worked on | marmarek's merged core-admin#830 and our core-admin-client#544 | qubes-core-admin#830:closed(merged), qubes-core-admin-client#544:open |
| #10926 | qvm-remove crashes when removing two templates, while one is in use | FIXED (IF1) | Reproduced live on 4.3.36; root cause `QubesVM.klass` on dom0; fix on branch vm-klass-dom0 |  |
| #10916 | Disposable cleanup crashes if there is RemoteVM in the system, related to usb de | not taken | needs a RemoteVM setup to reproduce; lane limit |  |
| #10914 | Qrexec call to a RemoteVM fails if the original target was `@default` | skip | qrexec with RemoteVM, outside IF1 |  |
| #10913 | Policy 'ask' action doesn't work for remote source qube | skip | qrexec policy ask with RemoteVM, outside IF1 |  |
| #10896 | Qubes Global Config: Device assignment rules cause errors when device is missing | skip | Global Config GUI, outside IF1 |  |
| #10586 | "USB Input Devices" should not see policy file errors directly after installatio | skip | GUI tools, outside IF1 | qubes-ansible#36:closed |
| #10859 | qubes-firewall - service stopping throws an error | being worked on | open core-agent-linux#680; VM side | qubes-core-agent-linux#680:open |
| #10828 | Re-attaching USB partition (block device) shows error in dom0's journal | being worked on | open PRs core-admin#840, linux-utils#143, desktop-linux-manager#310 | qubes-desktop-linux-manager#310:open, qubes-linux-utils#143:open, qubes-core-admin#840:open |
| #10812 | Cannot simply move Qubes between machines - pci handling  | skip | P: major design issue; core-admin#929 merged for part of it | qubes-core-admin#929:closed(merged) |
| #10811 | Invalid token can crash qubes-qrexec-policy-daemon | skip | qrexec policy daemon, outside IF1 |  |
| #7000 | `qvm-block ls` shows deleted loop devices | being worked on | marmarek's open core-admin#805 | qubes-core-admin#805:open |
| #10468 | `qvm-run` returns nonzero/error upon `SIGHUP` (and `SIGKILL`) but 0/success upon | being worked on | open core-admin-client#457 | qubes-core-admin-client#457:open |
| #10748 | [Build 2026030509-4.3] openQA test fails in dispvm_preload (`mouse_hide` does no | skip | openQA test flake, not a user report |  |
| #10767 | `qrexec-policy-graph` fails with non-explicit error on domU | skip | qrexec-policy-graph (core-qrexec), outside IF1 |  |
| #10754 | can't attach device to disposable based on newly created disposable template | not taken | device attach to a disposable of a new disposable template; needs diagnosis; lane limit |  |
| #10741 | qvm-block attach --persistent produces unbootable qube | not taken | qvm-block attach --persistent unbootable qube; needs diagnosis (see 9373); lane limit |  |
| #10692 | [dev] Unsupported types in `qvm_pool_legacy.py` | skip | developer typing note, not a user-reported problem |  |
| #10532 | qubes.PostInstall not triggered on in-place upgrade | skip | packaging design (PostInstall on upgrade); earlier PR closed | qubes-core-agent-linux#628:closed |
| #10685 | [dev] Inconsistent type for `required` in `qubes-core-admin-client > QvmCheckArg | skip | developer typing note, not a user-reported problem |  |
| #10683 | [dev] undefined behavior in `qubes-core-admin-client/qubesadmin/tools/__init__.p | skip | developer note, not a user-reported problem |  |
| #9433 | Global Config: `Unexpected policy file contents` message at top of USB Devices w | skip | Global Config GUI, outside IF1 |  |
| #10643 | qubes-firewall service fails with "Interrupted system call" | skip | VM-side firewall service, outside IF1 | qubes-core-agent-linux#644:closed |
| #10560 | Cannot attach loop device to dom0 | skip | dom0 as block frontend is unsupported by design; needs a maintainer decision |  |
| #10621 | Filecopy GUI does not surface `qubes-fs-tree-check` errors to the user | skip | VM-side file copy GUI, outside IF1 |  |
| #8519 | qvm-volume list [--full] confusing behavior | not taken | qvm-volume list UX; lane limit |  |
| #7284 | qubes-network-uplink.service randomly not initialized on cloned standalones | skip | VM-side networking; merged agent fix, needs re-diagnosis | qubes-core-agent-linux#368:closed(merged) |
| #7693 | Opener VM shutdown no longer kills DisposableVM (until it tries to write on the  | skip | qrexec/disposable lifecycle, complex, outside IF1 |  |
| #9608 | Qubes OS Policy Editor (GUI & CLI) could not edit symlinked policy files | skip | policy editor GUI tools, outside IF1 |  |
| #5343 | Too many qrexec requests make the target domain hang - DoS | skip | qrexec DoS design, outside IF1 |  |
| #10531 | `qvm-block ls` replaces underscores with spaces | not taken | qvm-block ls name mangling; likely VM-side encoding, needs diagnosis; lane limit |  |
| #10503 | adding disk space to a template without running the template before running the  | being worked on | crass's open core-agent-linux#694 | qubes-core-agent-linux#639:closed, qubes-core-agent-linux#693:closed, qubes-core-agent-linux#694:open |
| #10300 | On first use, DispVM console has strange control character sequences preloaded i | skip | VM-side console, outside IF1 |  |
| #10384 | qubes.WaitForSession emits an error `Failed to connect to user scope bus via loc | skip | VM-side qubes.WaitForSession, outside IF1 |  |
| #10313 | qvm-start-daemon receiving xid -1 on_domain_start | skip | qvm-start-daemon xid -1 needs audio/GUI diagnosis; not chosen |  |
| #10132 | VM start fails with "Activation of logical volume ... is prohibited while logica | skip | LVM activation race, needs storage timing diagnosis |  |
| #10018 | qrexec prompt makes xscreensaver lockscreen freeze | skip | GUI/xscreensaver, outside IF1 |  |
| #9890 | `qvm-pci ls -s <name>` lists assignments for other qubes too | FIXED (IF1) | Reproduced live on 4.3.36 (pci and block); fix on branch qvm-device-ls-s-filter |  |
| #9881 | Device API: qvm-device has confusing output | skip | umbrella UX issue about qvm-device output |  |
| #9300 | Wrong qrexec-client exit code on missing service | skip | qrexec-client exit code (core-qrexec), outside IF1 |  |
| #9373 | `qvm-device attach --persistent` alias doesn't work | not taken | doable (qvm-device attach --persistent alias, core-admin-client); lane limit; good next candidate |  |
| #11295 | Failure to resize btrfs/xfs private volumes in qubes manager | being worked on | open core-agent-linux#697 | qubes-core-agent-linux#697:open |
| #10147 | Device-identity-based assignments do not work correctly with LUKS/dm devices | skip | needs LUKS/dm device-identity diagnosis |  |
| #11161 | NVMe "timeout, completion polled" causes system freezes and qube start failures; | skip | Xen/NVMe hardware issue |  |
| #11084 | Unable to modify zfs pool option `snap_on_start_forensics` using `qvm-pool set` | being worked on | crass's open core-admin#881 and core-admin-client#501 | qubes-core-admin#881:open, qubes-core-admin-client#501:open |
| #9993 | zfs: AppVM storage curruption | skip | needs a ZFS pool |  |
| #10946 | Installing on a lvm raid 1 then selecting 'create new vm pool' crashes the post  | skip | installer, outside IF1 |  |
| #10506 | Disabling VM swap via fstab has no effect | skip | VM side, outside IF1 |  |
| #10597 | Qubes installer creates broken partitioning if I expand the size of `/boot` and  | skip | installer, outside IF1 |  |
| #9566 | The hidden block devices due to attachment are not restored after detachment | being worked on | open core-admin#840, linux-utils#143 | zaz/qubes-core-admin-client#1:open, qubes-linux-utils#143:open, qubes-core-admin#840:open |
| #10013 | `qvm-block ls` and devices widget polluted with zfs devices | skip | needs a ZFS pool |  |
