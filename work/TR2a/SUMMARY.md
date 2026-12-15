# TR2a summary (12 Dec 2026)

All four issues claimed a live result without a published trace (`triage.md`). All four were re-run end to end and
published. Planned in-place edits are in `planned/<n>.md`; nothing was posted or edited on GitHub.

| Issue | Where it ran | Result | Proof (tracker permalink) | Planned edit |
|---|---|---|---|---|
| #11348 | nested Qubes 4.3.2 lab (e2e1 lab3), stock qubes-core-dom0 4.3.53, under the lab's swap lock | confirms halted `auto_cleanup=True` dispVMs in `qvm-ls`/`qubes.xml`; **contradicts "on disk"**: no LVM volumes exist, only an empty `appvms/dispNNNN` dir. qrexec path not re-run (caller qube did not boot) | `dd2d487` `proofs/QubesOS__qubes-issues__11348/README.md` | `planned/11348.md` (fix 2 sentences, add trace) |
| #11350 | bare-metal perf2bm: published R4.3 archlinux template via `qvm-template` | confirms key on disk (3789 bytes, `3FF9 24EE ... 71BA`), package signed with the key copied from the RPM installs; after the first comment's re-key commands + restart the key is gone and the package refused | `c328f77` `proofs/QubesOS__qubes-issues__11350/README.md` | `planned/11350.md` (add only) |
| #11354 | QEMU/KVM nested Xen on AWS: shipped Qubes `xen-4.19.6.gz` (4.19.6-7), stock source build, + PR #226 | confirms: shipped and stock leak the lock for `-EINVAL` and `-ENOMEM`; PR build returns | `dea665b` `proofs/QubesOS__qubes-issues__11354/README.md` | `planned/11354.md` (replace 1 paragraph; drops the unverified "signed tarball" detail) |
| #11356 | bare-metal perf2bm, real dom0 `:0` (xfwm4), full-screen PNGs checked by eye | confirms: 4.3.20 exits with status 1, window gone; PR #196 binary keeps the window | `1629f91` `proofs/QubesOS__qubes-issues__11356/README.md` | `planned/11356.md` (3 images + 1 fold; old Xvnc block becomes a link) |

Notes for the orchestrator:
- The #11356 run doubles as a real-screen proof for QubesOS/qubes-gui-daemon#196 (PR head `bd2b839`, L2's fc41 RPM build).
- The #11354 run doubles as a hypervisor-level proof for QubesOS/qubes-vmm-xen#226 (no RPM install or Qubes boot).
- #11348: L1's unpublished run of core-admin#1005 head `d247461` (`L1-e2e-dom0/raw/logs/run-1005.log`) shows the failed-start case fixed but a regular disposable left behind (`disp257`) after a 6-minute run; L1 has a `fix1005` build. Not touched here.
- Incident: during the first #11356 attempt, background children of my test inherited the `/root/e2e/LOCK.display` file descriptor and kept the display lock held for about 6 minutes after the script ended (12:34-12:40 UTC), delaying L7/L2. Same for about 1 minute after the second run. Both were killed by hand. Lanes that start background processes under `flock` should close the lock fd (`9>&-`) or kill their children before exiting.
- Both lab3 and perf2bm had other lanes swapping `qubes-core-dom0` while my #11348 attempts ran; the first attempts were discarded and the valid run was done under lab3's `/root/e2e/LOCK` with a version check.
- Cleanup: all `e2e-tr2a-*` qubes, the archlinux template, policy files, dom0 files on perf2bm and lab3, Xen worktrees and the extracted template image on AWS were removed. The copied keyring (with the secret key) was deleted. Container images `fedora:41`/`archlinux:latest` on AWS were left (shared, possibly pre-existing).
