# EXP-U1-ver: Hostile Adversarial Verification & Live Qubes 4.3.2 End-to-End Tests

Verified on live Qubes OS 4.3.2 (`aws4-lab-dom0`, `boot_id: 67a87fa9-1d40-4abe-a6a0-7488be1aa60a`, `KSM=0`, `qubes-release-4.3-6.fc41`, `anaconda-core-41.35-3.fc41`, `qubes-core-dom0-linux-4.3.26-1.fc41`, `qubes-core-admin-client-4.3.36-1.fc41`, `qubes-rpm-oxide-0.2.9-1.fc41`, `rpm-4.20.1-1.fc41`, `dnf5-<public-ip>-1.fc41`). Stock packages and rpmdb keys were restored after testing with `rpm -V` clean, and `EXP-U1`'s leftover `/root/e2e/expu1/` on `perf3bm` was removed.

## Verdicts Summary

| ID | Verdict | Recommended Tag | Component | Summary of Adversarial Review & Live E2E Result |
|---|---|---|---|---|
| `EXP-U1-01` | **`CONFIRMED_E2E`** | `[sec:mid]` (non-QSB hardening / regression of `#8632`) | `qubes-anaconda` (`50-qubes.ks`), `qubes-qubes-release` (`qubes-release.spec.in`) | Real `sys-firewall` serving devel-signed `qubes-rpm-oxide-0.2.9-1.1.fc41` (`1cbe626c`) was accepted by stock `qubes-dom0-update` (`exit 0`) and `dnf5` transaction check, and rejected (`exit 1`, `No key available!`) with the built patched `qubes-release` RPM + fixed `50-qubes.ks`. Caught and fixed 2 bugs in `EXP-U1`'s untested patch (`multi-arg rpm -e` aborting when any old key is absent; `[0-9]*` glob breaking `Rdevel` `VERSION_ID=devel` ISOs). |
| `EXP-U1-02` | **`CONFIRMED_E2E`** | `[bug:low]` (minor DoS / race fix, non-QSB) | `qubes-core-admin-linux` (`dom0-updates/qubes-receive-updates`) | Confirmed `/etc/qubes/policy.d/90-default-linux.policy` (`qubes.ReceiveUpdates * @anyvm dom0 allow`) lets `sys-firewall` invoke `qubes.ReceiveUpdates` unsolicited and concurrently without `qubes-dom0-update` running. Live E2E: 4 concurrent 16 MiB calls bypassed the 57.6 MiB (`90%`) cap, filled 64/64 MiB (`Avail=0`, dom0 write `ENOSPC`), and threw `FileNotFoundError` in `dom0updates_fatal`. Built patched `qubes-core-dom0-linux` RPM (fixing a `0644` `root`->`user` `PermissionError` bug in `EXP-U1`'s patch) rejected 3 of 4 calls (`Another update transfer is in progress`) and kept 48 MiB free. |

---

## 1. Detailed Adversarial Review of `EXP-U1-01` (`CONFIRMED_E2E`)

### Upstream History (`#8632` & `#11391`) and Why This Is a Real Regression
- **`QubesOS/qubes-issues#8632`** (*"R4.2-rc1 dom0 trusts too many keys for RPM package signing"*, filed by `@DemiMarie`, labeled `P: major`, `cryptography`, `security`, `C: updates`) was explicitly accepted and fixed by `@marmarek` in **`QubesOS/qubes-qubes-release#22`**, which changed `qubes-release.spec.in` `%posttrans` from a wildcard `rpm --import /etc/pki/rpm-gpg/RPM-GPG-KEY-*` to an explicit 3-key `import_keys` list (`fedora-41-primary`, `qubes-4.3-primary`, `qubes-4.3-unstable`).
- However, **`qubes-anaconda` `50-qubes.ks`** (`rpm --import /etc/pki/rpm-gpg/*`) from 2018/2020 was left behind. During ISO installation, Anaconda's `Payloads` module imports `default_rpm_gpg_keys` from `qubesos.conf` (`fedora-41-primary` and `qubes-4.3-primary`), and then `%post` script `50-qubes.ks` imports every file in `/etc/pki/rpm-gpg/*`.
- On July 16, 2026, commit `eb9fde6e97` (*"Add devel release key"*, for `#10973` weekly devel ISOs) added `RPM-GPG-KEY-qubes-devel-primary` (`1cbe626c`) to `qubes-qubes-release` on `main` before `release4.3` branched, and `qubes-release.spec.in` installs `RPM-GPG-KEY*` into `/etc/pki/rpm-gpg/`.
- **Why stable R4.3.2 dom0 must NOT trust `1cbe626c` or `b8d0b898` in its rpmdb:**
  - **Devel Host Packages key (`1cbe626c`):** `QubesOS/qubes-meta-packages` has an explicit opt-in package `qubes-repo-devel` (*"Packages built from the main branch directly, not official releases, no any guarantee, no security support. Use at your own risk"*) which is **not installed** on R4.3.2 (`rpm -q qubes-repo-devel` -> not installed) and manages importing/removing `gpg-pubkey-1cbe626c-6942a63f` in its own `%posttrans`/`%postun`. Having `1cbe626c` pre-trusted in every fresh R4.3.2 dom0 allows a compromised UpdateVM to feed any `fc41` package from `yum.qubes-os.org/devel/` (e.g. Qubes 4.4 / Xen 4.22 development snapshots) into a routine dom0 update.
  - **Community Templates key (`b8d0b898`):** Inspected `qubesadmin/tools/qvm_template.py` and `/etc/qubes/repo-templates/qubes-templates.repo` on `aws4-lab-dom0`. `qvm-template` **never** uses dom0's system rpmdb or `/etc/pki/rpm-gpg/`; it reads `/etc/qubes/repo-templates/keys/RPM-GPG-KEY-qubes-4.3-templates-community` (owned by `qubes-repo-templates`) and imports it into an isolated `tempfile.TemporaryDirectory()` via `--dbpath` for both `rpmcanon` (lines 712–720) and `rpmkeys` (lines 798–808). Firstboot (`qubes-anaconda-addon` `InstallTemplateTask`) runs `qvm-template install --nogpgcheck` on ISO-cached template RPMs. Nothing in dom0 needs `b8d0b898` in dom0's rpmdb.
  - **Note on `#11391`:** Our Dec 12 comment on `#11391` mentioned the 5 keys in a fresh 4.3 install as a design limit without identifying the `50-qubes.ks` regression or the `devel` repo exposure.

### Bugs Caught in `EXP-U1`'s Untested Patch (`PROPOSED-untested.diff`)
1. **Multi-argument `rpm -e $remove_keys` aborts without removing anything:** In `rpm` 4.20.1, passing multiple package names to `rpm -e` fails the entire transaction (`exit 1`) if **any** listed package is not installed:
   ```text
   # rpm -e --test gpg-pubkey-fdb19c98-56fd6333 gpg-pubkey-b8d0b898-663c8aa7 gpg-pubkey-1cbe626c-6942a63f
   error: package gpg-pubkey-fdb19c98-56fd6333 is not installed
   Multi-arg rpm -e exit code when first old key is absent: 1
   ```
   `EXP-U1`'s `qubes-release` diff simply appended `b8d0b898` and `1cbe626c` to `remove_keys`, which removes **zero** keys on every R4.3 system! (This same upstream bug in `qubes-release.spec.in` also prevented `qubes-release` from removing R4.2 keys during R4.2 -> R4.3 upgrades whenever R3 keys were absent.) Furthermore, `1cbe626c` must only be removed on non-`devel` releases when `qubes-repo-devel` is not installed.
2. **`50-qubes.ks` `[0-9]*` glob breaks `Rdevel` weekly ISOs:** On `main` (`Rdevel`), `/etc/os-release` sets `VERSION_ID=devel`. Sourcing `/etc/os-release` and importing `RPM-GPG-KEY-qubes-${VERSION_ID}-primary` and `-unstable` (plus `RPM-GPG-KEY-fedora-*-primary`) works identically across `release4.3` (`4.3`), `main` (`devel`), and future `4.4`.

---

## 2. Detailed Adversarial Review of `EXP-U1-02` (`CONFIRMED_E2E`, `[bug:low]`)

### Policy & Unsolicited Reachability Check
- Checked `/etc/qubes/policy.d/*` on `aws4-lab-dom0`: `/etc/qubes/policy.d/90-default-linux.policy:2` has `qubes.ReceiveUpdates * @anyvm dom0 allow` with no earlier override.
- `/etc/qubes-rpc/qubes.ReceiveUpdates` (`qubes-receive-updates`) runs as default dom0 user `user` (`uid 1000`, group `qubes`) and checks only `if source != updatevm.name: exit(1)`. It does **not** check whether `qubes-dom0-update` is active in dom0 and takes **no lock**.
- Thus a compromised UpdateVM (`sys-firewall` by default) can invoke `qubes.ReceiveUpdates` unsolicited and in parallel at any time.

### Threat-Model & Severity Assessment (`low` / `[bug:low]`)
- `qfile-dom0-unpacker.c` caps a single transfer at `min(4 GiB, 90% of st.f_bfree)`. Sequential calls cannot accumulate space because `qubes-receive-updates` wipes `updates_rpm_dir` at the start of each call.
- Concurrent calls each create their own `/var/tmp/qubes-updates-tmp*.UNTRUSTED` directory, read `statvfs(".")` before sibling transfers finish writing, and hold the streams open.
- **Nuance missed by `EXP-U1`'s root-in-container test:** On a real Qubes system, `qubes.ReceiveUpdates` runs as `user` (`uid 1000`), not `root`. On default LVM-thin ext4 dom0 `/`, ext4 reserves 5% of blocks (`262,144` 4K blocks = `1.0 GiB` on `aws4-lab-dom0`) for `uid 0`, so concurrent calls exhaust **100% of non-root `Avail` blocks (`f_bavail = 0`)** — causing `ENOSPC` for all non-root dom0 processes (`qrexec-daemon`, GUI/XFCE session, `/var/tmp`, `qvm-template`) while `root` retains its 5% ext4 reserve. On Btrfs or XFS dom0 layouts (no uid-0 block reserve), total free space hits 0. Concurrent calls also race on `/var/lib/qubes/updates/rpm`, throwing unhandled `FileExistsError` / `FileNotFoundError` tracebacks in `dom0updates_fatal`.
- Because impact is temporary availability/DoS (space is freed as soon as connections close or `sys-firewall` is stopped) plus concurrent race failures, `[bug:low]` (non-QSB) is the honest priority.

### Bug Caught in `EXP-U1`'s Lock Patch
- `EXP-U1`'s patch called `open("/run/qubes/qubes-receive-updates.lock", "w")` **before** `os.umask(0o002)`. If `qubes-receive-updates` is ever executed once as `root` (default umask `0022`), `/run/qubes/qubes-receive-updates.lock` is created with mode `0644` (`root:qubes`), causing every subsequent normal `user`-uid qrexec call to fail with `PermissionError` and breaking dom0 updates until reboot (the exact reason `qubes-dom0-update` explicitly runs `chgrp qubes` and `chmod g+w` on its lockfile).
- Fixed in `patches/qubes-core-admin-linux-receive-updates-lock.patch` by setting `os.umask(0o002)` first and opening with `os.open(lock_file, os.O_CREAT | os.O_RDWR, 0o664)`. Verified live on `aws4-lab-dom0`: `root` invocation creates `-rw-rw-r-- 1 root qubes`, and subsequent `user`-uid qrexec calls work cleanly.

---

## 3. Submission Recommendations

1. **`EXP-U1-01` (`[sec:mid]` / `[bug:mid]`):** Worth submitting upstream! It is a clean, undeniable live-proven regression of `@marmarek`'s `#8632` fix (`P: major`, `security`), with an added bonus fix for the broken multi-arg `rpm -e $remove_keys` in `qubes-release.spec.in`. Submit coordinated minimal PRs to `QubesOS/qubes-anaconda` (`50-qubes.ks`) and `QubesOS/qubes-qubes-release` (`qubes-release.spec.in`, applicable to both `release4.3` and `main`) plus a short issue (or update `#11391` to correct the Dec 12 "design limit" remark and point to the new issue/PRs).
2. **`EXP-U1-02` (`[bug:low]`):** Frame strictly as a minor reliability/DoS hardening fix (`[bug:low]`, Minor bug template if filing an issue, or a concise 10-line PR on `QubesOS/qubes-core-admin-linux` per ben's steer *"sometimes an issue is better explained with a PR"*). Do **not** frame as a high/medium security advisory.

## Artifacts in This Directory
- `verdicts.json` — machine-readable adversarial verdicts and metadata
- `patches/qubes-anaconda-50-qubes-ks.patch` — verified `50-qubes.ks` patch (`release4.3` & `main`)
- `patches/qubes-release.patch` — verified `qubes-release.spec.in` patch (`release4.3` & `main`, built as RPM and live-tested)
- `patches/qubes-core-admin-linux-receive-updates-lock.patch` — verified `qubes-receive-updates` `flock` patch (`release4.3` & `main`, built as RPM and live-tested)
- `logs/live-e2e.log` — full verbatim live Qubes 4.3.2 end-to-end before/after/regression trace from `aws4-lab-dom0`
- `scripts/run_e2e_dom0.sh`, `scripts/sender.py` — live E2E reproduction & verification scripts
