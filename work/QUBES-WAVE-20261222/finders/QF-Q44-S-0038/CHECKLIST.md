# Bug-Class Sweep Checklist: Q44-S-0038

Chunk: `Q44-S-0038` (`r44`, class `S`)
Scope: `qubes-app-linux-split-gpg/qubes-gpg.sh:1-16` (1 function: `<script-main>`, lines 6-12)
Comparison tree `r43`: `qubes-app-linux-split-gpg` is not present in `/srv/lanes/qubeswave/trees/r43` (0 rows in `r43-delta.tsv`).

## a. C memory & integer safety
- Checked: `qubes-app-linux-split-gpg/qubes-gpg.sh:1-16`.
- Finding: Not applicable (POSIX shell snippet; zero C code, memory allocations, pointer/integer arithmetic, or vchan/socket I/O).

## b. Shared memory & double-fetch
- Checked: `qubes-app-linux-split-gpg/qubes-gpg.sh:6-7` (`[ -s /rw/config/gpg-split-domain ]` followed by `cat /rw/config/gpg-split-domain`).
- Finding: Clean across Qubes trust boundaries. Although checking `-s` and then reading with `cat` is a local filesystem check-then-read sequence, `/rw/config` is created and owned by `root` on the local VM's private volume (`qubes-core-agent-linux/init/setup-rw.sh:30`) and is not writable by any untrusted peer qube, stub domain, USBVM, or NetVM. No vchan/Xen grant rings, X11 SHM, QubesDB, or XenStore reads occur in this script.

## c. Path, filename & filesystem safety
- Checked: `qubes-app-linux-split-gpg/qubes-gpg.sh:6-7` (`/rw/config/gpg-split-domain`), plus installation permissions in `Makefile:36` (`install -m 0644 -D qubes-gpg.sh $(DESTDIR)/etc/profile.d/qubes-gpg.sh`), `rpm_spec/gpg-split.spec.in:92`, `debian/qubes-gpg-split.install:7`, and exclusion from dom0 in `rpm_spec/gpg-split-dom0.spec.in`.
- Finding: Clean across Qubes trust boundaries. The file path `/rw/config/gpg-split-domain` is hardcoded and lives inside the local VM's root-owned `/rw/config` directory. No `..` traversal, attacker-controlled filenames, temporary files, or cross-qube filesystem writes exist.

## d. Protocol framing & escaping
- Checked: `qubes-app-linux-split-gpg/qubes-gpg.sh:6-12` and downstream consumers of `QUBES_GPG_DOMAIN` (`src/gpg-client.c:30,96-97`, `gpg-import-key:23-31`).
- Finding: Clean across Qubes trust boundaries. `qubes-gpg.sh` sets `QUBES_GPG_DOMAIN` to either the contents of local `/rw/config/gpg-split-domain` or the literal `@default`. `qubes-gpg-client` passes `QUBES_GPG_DOMAIN` via `execl()` as a single argv element to `qrexec-client-vm` (`src/gpg-client.c:96-97`), and dom0 validates and authorizes the qrexec target. No Assuan, XML, desktop-file, X11, regex, or glob protocol framing occurs here.

## e. Command & option injection (Shell/C/Python)
- Checked: `qubes-app-linux-split-gpg/qubes-gpg.sh:1-16`, `gpg-client-wrapper:335`, `qubes-core-agent-linux/qubes-rpc/qubes.GetAppmenus:13`, and `qubes-core-qrexec/libqrexec/exec.c:175` (`/bin/sh -lc`).
- Finding: Clean across Qubes trust boundaries.
  - When sourced by `exec_qubes_rpc2(..., use_shell=true)` via `/bin/sh -lc` (`qubes-core-qrexec/libqrexec/exec.c:175`), `/etc/profile` and `/etc/profile.d/qubes-gpg.sh` run *before* the `-c` script exports any `QREXEC_*` environment variables, and `qubes-gpg.sh` reads neither positional parameters nor stdin (`cat` takes an explicit file path).
  - Non-security shell hygiene note at `qubes-gpg.sh:7`: `export QUBES_GPG_DOMAIN=\`cat /rw/config/gpg-split-domain\`` triggers `shellcheck` SC2006/SC2046/SC2155 (legacy unquoted backticks). Verified locally on `/bin/sh`, `/bin/dash`, `/bin/bash`, and `bash --posix` that `export VAR=\`cat ...\`` does not split words or expand globs into extra `export` arguments on current shells, and `/rw/config/gpg-split-domain` is root-owned local VM config rather than untrusted cross-boundary input.

## f. Policy, authorization & state machine
- Checked: `qubes-app-linux-split-gpg/qubes-gpg.sh:6-12`, `qubes.Gpg.policy`, `qubes.Gpg.service:20-40`, `qubes-app-linux-split-gpg2/split-gpg2-client:13-14`, and PR #114 (`debian/changelog:65`).
- Finding: Clean.
  - Lines 8-11 set `QUBES_GPG_DOMAIN=@default` only when `/rw/config/gpg-split-domain` is absent/empty and `$QUBES_GPG_DOMAIN` is unset/empty. This delegates backend resolution to dom0's qrexec policy `target=` parameter (default-deny unless explicitly configured in dom0). A compromised client VM can already pass any target directly to `qrexec-client-vm`, so this default introduces no privilege or policy bypass.
  - Non-security usability note: because line 6 (`if [ -s /rw/config/gpg-split-domain ]`) is checked before `elif [ -z "$QUBES_GPG_DOMAIN" ]`, sourcing `/etc/profile.d/qubes-gpg.sh` in `gpg-client-wrapper:335` overwrites a caller-supplied `QUBES_GPG_DOMAIN` environment variable whenever `/rw/config/gpg-split-domain` is non-empty. This is local to the client VM and does not cross a trust boundary.
  - Line 16 (`#export QUBES_GPG_AUTOACCEPT=300`) is commented out and inactive.

## g. Network & firewall
- Checked: `qubes-app-linux-split-gpg/qubes-gpg.sh:1-16`.
- Finding: Not applicable. No firewall rules, routing, DNS, proxy, or network interfaces are touched.

## h. Error paths & resource exhaustion
- Checked: `qubes-app-linux-split-gpg/qubes-gpg.sh:6-12`.
- Finding: Clean across Qubes trust boundaries. If `/rw/config/gpg-split-domain` exists and is non-empty (`-s`) but unreadable by the current user (e.g., mode `0600` root-only), `cat` writes an error to stderr and `QUBES_GPG_DOMAIN` is exported empty (`export` masks the subshell exit status); this is a purely local misconfiguration with no cross-qube trigger or persistent DoS.

## i. Historical QSB & duplicate check
- Checked: `/srv/lanes/qubeswave/history.tsv` (21 hits matching `split-gpg`/`qubes-gpg`/`QUBES_GPG`) and `/srv/lanes/qubeswave/ref/tracker/`.
- Finding: Clean / no sibling defects.
  - Historical QSBs (`QSB-037`, `QSB-071`, `QSB-084`, `QSB-124`) and prior tracker advisories/PRs (`ADV:07-LOW-split-gpg-vault-crash-and-trust-poisoning`, `ADV:14-LOW-split-gpg2-and-gpg-sign-filter-fixes`, `ADV:58-HIGH-OPTIN-split-gpg2-rsa-pkdecrypt-signing-subkey-bypass`, `ADV:88-LOW-OPTIN-qubes-ansible-collections-split-gpg-import-without-prompt`, `QubesOS/qubes-app-linux-split-gpg#125`) concern option/command filtering in `gpg-common.c`, `multiplex.c`, `splitgpg2`, or Ansible policy templates—none affect `qubes-gpg.sh`.
  - Upstream PR `QubesOS/qubes-app-linux-split-gpg#114` (merged 2026-07-16, commit `c2f0d1d1ef8e`) added lines 8-11 (`elif [ -z "$QUBES_GPG_DOMAIN" ]; then export QUBES_GPG_DOMAIN=@default`); verified clean under the Qubes OS threat model.
