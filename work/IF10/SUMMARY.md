# IF10: open qubes-issues reports with the `security` label

Status: done (13 Dec 2026, 00:40 to 01:56 UTC). Every step ran on anthropic/claude-opus-5-5; no refusals, no fallback model. Nothing was posted on GitHub, mailing lists or Matrix; the two public texts wait in the judge queue. The private lab is destroyed.

## Result

| Issue | Outcome | Where |
|---|---|---|
| #6829 Changing NetVM of an HVM does not change the NetVM of the stubdomain | Reproduced live on stock 4.3.2. Fixed in qubes-core-admin by refusing the netvm change while the qube's emulated network card is in use. Proven before/after on an RPM build, with regression checks. PR queued. | `fix-6829/`, `planned/pr-6829-*`, `JUDGE-QUEUE/items/IF10-6829-pr.json`, proof https://github.com/faycalbaklouti/qubes-os-security-lab/blob/f79d3e463eacbe60e89634b960a6846cd1da30a3/proofs/QubesOS__qubes-core-admin__hvm-stubdom-netvm-change/README.md |
| #3437 qvm-block persistent config is too fragile | Still affects 4.3 (live): a required assignment of `dom0:loop6` attached the other image after the loop devices were set up in the other order. No fix (needs stable device identities, the #2272 design). "Affects 4.3" comment with the reproduction queued. | `block-3437/`, `planned/comment-3437.md`, `JUDGE-QUEUE/items/IF10-3437-comment.json`, proof https://github.com/faycalbaklouti/qubes-os-security-lab/blob/2cfcba11fdf08d5a9f893f0361efb27b67d301be/proofs/QubesOS__qubes-issues__3437-loop-identity/README.md |
| #7628 `repo_gpgcheck=1` is missing from dom0 repo definitions | Not ours to fix: the Fedora 41 repositories named in `fedora.repo.in`/`fedora-updates.repo.in` publish no `repomd.xml.asc` (404 on 3 mirrors each and on dl.fedoraproject.org); the Qubes dom0 and template repositories do (200) | `logs/7628-mirror-check.log` |
| #3498 backup restore does not notice missing VM data | No comment: our `qubes-core-admin-client#545`, #11383 and #11402 already show in its timeline; a design question to marmarek is open | `triage.md` |
| #7085, #5343, #8225, #10648, #9692, ours, feature-sized and `help wanted` features | Skipped with reasons | `triage.md` |

Claims file: `QubesOS/qubes-issues#6829 IF10 2026-12-13T00:42:39Z` only (the #3437 item is a comment, not a fix).

## #6829: what was found

On a running HVM whose guest has no Xen PV network driver, `qvm-prefs <qube> netvm <other>` and `qvm-prefs <qube> netvm ''` succeed, but the qube's traffic keeps going through the old net qube. The emulated card is backed by a vif of the device-model stubdomain that libxl copies from the guest's NIC when it builds the domain (`tools/libs/light/libxl_dm.c` 2092-2102, Xen 4.19); `libxl_device_nic_add/remove`, reached through libvirt `attachDevice`/`detachDevice` from `qubes/vm/mix/net.py`, only touch the guest's own vif. The old net qube keeps the stubdomain vif, the antispoof `allowed` entry, the route and the `qubes-forward` rule for the qube's address (`fix-6829/live/run-before/dom0.log`, "net qube state"). The stubdomain removes its vif only when QEMU reports `DEVICE_DELETED nic0`, which happens when a guest's PV drivers unplug the emulated card (`rootfs/init`, `rootfs/qemu-ifdown` in qubes-vmm-xen-stubdom-linux 4.4.0; confirmed live: the stubdomain of a PV-driver HVM has an empty `device/vif`).

Guest model: Fedora 44 template as HVM with `kernelopts` `xen_emul_unplug=ide-disks module_blacklist=xen_netfront`; only the emulated rtl8139 card (`8139cp`), PV vif frontend state 1 (never connected), address from the stubdomain's DHCP server (`fix-6829/live/03b-hvm-emulated.log`). It stands in for Windows without the QWT network driver; no Windows guest was run.

## #6829: the change

qubes-core-admin commit `4d7b3a588eb5527d5f13a838d3d1e8e4a0cb9c4d` on `main` `d6f47cb4` (tree `3259caef`; author and committer faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>; unsigned, for the judge to sign). In `on_property_pre_set_netvm`: if the new netvm differs from the current one and `/local/domain/<stubdom_xid>/device/vif` is not empty, raise `QubesVMNotHaltedError` "Cannot change netvm of running qube X: its emulated network card would stay connected to the old netvm". Plus `test_147_netvm_change_emulated_nic`. 20 lines of code, 37 of test (`fix-6829/qubes-core-admin-6829.patch`, `.bundle`). Cherry-picks cleanly onto `release4.3` `d092db8b` and `v4.3.53`, and onto the heads of the open PRs that touch `net.py` (#1011, #999, #970, #957, #939, #791) (`fix-6829/checks/cherry-pick-overlap-6829.log`). The commit says "Related to QubesOS/qubes-issues#6829", not "Fixes": making the switch work needs the stubdomain's vif to follow the change (libxl, plus a hotplug path in the stubdomain's init), which the issue's `waiting for upstream` label tracks.

## #6829: evidence

Nested Qubes OS 4.3.2 lab on a KVM host (KSM on at L0), dom0 boot_id `b4929fd1-61e5-4453-8f30-363265249253`, dom0 kernel 6.18.64-1, `xen-runtime-4.19.6-7` (current security-testing), `xen-hvm-stubdom-linux-4.3.4-1`, `libvirt-daemon-driver-libxl-10.5.0-3` (all the newest in r4.3 current/security-testing on 13 Dec, `logs/r43-dom0-repo-versions.log`). Stock `qubes-core-dom0-4.3.53-1` (signed, current stable) against `qubes-core-dom0-4.3.53-2.if10` (rpmbuild of `v4.3.53` + the commit, sha256 `e3cd8ffbfc912b3a58a1adc3d8e75f57f9d07b00d67b48fe92d91516cca1fcd4`, `fix-6829/checks/build-6829.log`, full rpmbuild output in `rpmbuild-6829.log`). Swaps under `/root/e2e/LOCK`, logged in `/root/e2e/SWAP.log` (`fix-6829/live/swaplog-tail.txt`); stock restored at the end, `rpm -V` lists only `/var/run/qubes` (`fix-6829/live/final-rpm-state.txt`).

Each 20 s tcpdump window started after the step had finished; counts are packets carrying the HVM address in that net qube (`fix-6829/live/run-before/`, `run-after/`):

| Step on the running HVM | stock 4.3.53-1 | with the change |
|---|---|---|
| `netvm` fwa → fwb | exit 0; stubdomain vif stays on fwa; fwa 116, fwb 0 | exit 1 with the error; netvm stays fwa; fwa 83, fwb 0 |
| `netvm` → none | exit 0; stubdomain vif stays on fwa; fwa 78, fwb 0; guest `curl http://<public-ip>/` still 301 | exit 1; netvm stays fwa; fwa 107 |
| shut down, set fwb, start | fwa 0, fwb 118 | fwa 0, fwb 117 |

Regression, both builds (`fix-6829/live/regress-*`, `extra-*`): a PVH qube switches fwa → fwb → none → fwa while running (fwb 30 UDP packets after the switch, curl 301/000/301); an HVM with PV network drivers does the same with the traffic loop started before each change (stock 30/0, 0/30, 0/0, 28/0; patched 30/0, 0/30, 0/0, 30/0); setting the netvm the emulated-NIC HVM already uses is accepted; `qubes-prefs default_netvm e2e-if10-fwb` while the emulated-NIC HVM runs on the default netvm is accepted on stock (the qube's netvm becomes fwb while its stubdomain vif stays on sys-firewall) and refused with the change. The first regression run showed 0 UDP packets for the PV-driver HVM after the change on the patched build (30 on stock) because that script started the guest's traffic after the change; the rerun above fixed the harness. The PR body states both.

Unit tests (Fedora 41 container, `fix-6829/checks/unit-6829.log`): the new test fails on `main` (`AssertionError: QubesVMNotHaltedError not raised`) and passes with the change; `qubes/tests/vm/mix/net.py` 14 passed, 1 skipped; `qubes/tests/vm`, `app.py`, `api_admin.py`, `firewall.py` 616 passed with the same 6 environment failures as `main` (615 passed). Lint (Fedora 44 container, `lint-6829.log`): black `-l80` clean, pylint 4.0.5 10.00/10 on both files, mypy clean; whole-package pylint 4.2.0 gives the same 5 `sphinx` import messages on `main` and with the change.

## Kind and priority (for the priority judge)

Proposed title `vm/net: refuse netvm change while an HVM's emulated NIC is in use [sec:mid]`. The before capture shows a qube set to `netvm` none, or moved to another net qube (for example a VPN or Tor gateway), still reaching the network through the old net qube; the after capture shows that state can no longer be entered. Affected: HVM qubes whose guest has no Xen PV network driver (Windows without the QWT network driver, other OSes without netfront); not a default qube type. The maintainers labelled #6829 `security`, `P: default`. Points for the maintainer-view review are in the manifest notes.

## Observations not pursued (for EXP-U27 and the tracker)

- Stale antispoof entries in net qubes: after HVM shutdowns and vif detaches, `nft list set ip qubes allowed` kept entries for interfaces of destroyed domains (`vif12.0`, `vif14.0`, `vif15.0`, `vif18.0`, `vif19.0`, `vif21.0`; `fix-6829/live/run-after/dom0.log`, "net qube state"). The entries are keyed by interface name, which contains the domid, so a stale entry matters only if a domid is reused while that net qube runs. Not checked further; no security impact shown.
- On the patched build, setting `default_netvm` back to its unchanged value right after the `default_netvm` check failed with `libxenlight failed to detach network device` from `detach_network()` (client: `Failed to access 'default_netvm' property`; traceback in qubesd's journal at 01:37:02). The guard returns early when the value doesn't change, so this is stock code; the stock run did that cleanup after shutting the HVM down, so it was not repeated there. Not investigated further.

## Harness notes

`fix-6829/live/run-before-attempt1-mistimed/` and `run-before-attempt2-waithang/` are two aborted first attempts of the stock run, both caused by my scripts: in the first, slow state collection let the 75 s captures end before the netvm changes; in the second, a bare `wait` in bash 5 also waited for the `tee` process substitution and hung. The data they captured agree with the final stock run. `fix-6829/checks/merge-tree-6829.INVALID-quiet-flag.log` is an overlap check that used `git merge-tree --quiet` wrongly; `cherry-pick-overlap-6829.log` replaces it. The first publish attempt was rejected by the tracker's issue-link gate (a URL to qubes-issues#6829 in the proofs table); I reverted exactly my staged files under the tracker lock and published with plain-text references.

## Files in this lane dir

- `SUMMARY.md`, `STATUS`, `triage.md`
- `fix-6829/`: `qubes-core-admin-6829.patch`, `qubes-core-admin-6829.bundle` (branch `fix/hvm-stubdom-netvm-change`, prerequisite `d6f47cb4`), `checks/` (unit, lint, RPM build, overlap), `live/` (every dom0 log, capture and rpm check), `scripts/` (lab, build, test and #7628 scripts)
- `proof/`: the two published folders
- `planned/`: `pr-6829-title.txt`, `pr-6829-body.md`, `tested-paragraph-6829.md`, `comment-3437.md`, both manifests
- `block-3437/`: dom0 logs of the two #3437 runs (`first-run/` has lane-tagged marker text, so only `stock-rerun/` was published)
- `logs/`: #7628 mirror check, r4.3 repository versions, cleanup record

## Cleanup

Private lab `if10` on aws3 destroyed at 01:54 UTC: QEMU pid 1797682 stopped, `/srv/e2e/if10` deleted, no `qubes-if10` process left (`logs/cleanup-aws3.log`). Before that, stock `qubes-core-dom0-4.3.53-1` was restored and `default_netvm` was back on sys-firewall. The aws3 work area `/srv/qubes-lab/runs/IF10` and the container images `localhost/if10-f41` and `localhost/if10-f44` are removed, and so is the git clone in this lane dir. No shared lab, lock or other lane's files were touched; the tracker checkout was left clean.

## Open

- Judges: sign and push `fix/hvm-stubdom-netvm-change` and open the PR (manifest `IF10-6829-pr`); post the #3437 comment (manifest `IF10-3437-comment`) after re-reading the thread.
- #6829 stays open after the PR. Making the switch work needs the stubdomain's vif to follow the netvm change; that is a design question for the maintainers and was not attempted.
