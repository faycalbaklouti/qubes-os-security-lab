# Patch for EXP-U25 finding 02 (QubesOS/qubes-issues#7000)

`0001-udev-drop-the-export-of-a-loop-device-when-it-is-det.patch`, author `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`, unsigned (the judge signs). Applies to qubes-core-admin-linux `main` f2120f69 and tag `v4.3.26` (261db2ec), where `system-config/00-qubes-ignore-devices.rules` is identical.

Build (`build.sh`, `fedora:41` container on aws4, `qubes-utils-devel-4.3.19-1.fc41` from the Qubes r4.3 repo verified with the R4.3 key):

| Package | sha256 |
|---|---|
| official `qubes-core-dom0-linux-4.3.26-1.fc41.x86_64.rpm` (yum.qubes-os.org r4.3 current, signed, key 1c3d9b627f3fada4) | `eb50504d53bc16307acd5d6785e66d0128602ddbbc9b459e17d84d2da285df07` |
| stock rebuild `4.3.26-1` | `83323d56bb3ce15b8863cdcac174c6f92d78d27e47881a39cb16fd0f622dc254` |
| patched `4.3.26-1.1.u25` | `e927e028e5be1ea9ceaac6bf241006a05b7332355a57d562c752b8e5ae8277ae` |

The only file that differs between the stock rebuild and the patched RPM is `/usr/lib/udev/rules.d/00-qubes-ignore-devices.rules` (diff at the end of `build.log`); the official RPM ships the same rules file as the stock rebuild (sha256 `b6379866...`).

Test sequence on lab u25b (fresh R4.3.2 Btrfs, boot_id `4f0cd488-d1f6-452d-820d-b7aaf3b8e200`):

1. `A-09a-install-official-4.3.26.txt`: official 4.3.26-1 installed, `rpm -K` OK, `rpm -V` clean.
2. `A-08a-stale-export-stock-4.3.26.txt`: bug reproduced, victim data read by another qube.
3. `A-09b-install-patched.txt`: patched RPM installed, `rpm -V` clean, rules hash `494956e3...`.
4. `A-08b-stale-export-patched-4.3.26-1.1.u25.txt`: no stale entry, attach refused.
5. `A-10-regression-patched.txt`: image attach/read/detach, qube start/stop, no helper errors, `udevadm verify` OK.
6. `A-06-restore-and-second-pool.txt` (first lines): official 4.3.26-1 restored, `rpm -V` clean.
