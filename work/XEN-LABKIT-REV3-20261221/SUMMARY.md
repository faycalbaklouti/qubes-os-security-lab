# XEN-LABKIT-REV3-20261221 summary

Independent second-family re-review of the round-2 Xen lab kit fixes from `XEN-LABKIT-FIX2-20261221` (`/srv/qubes-lab/xenlab-fix2/`, `PATCH.diff`, `FULL-vs-live.diff`, `CHANGES.md`, `TESTS.md`, `INSTALL.md`).

**Verdict:** `accept` (0 blocking points, 4 non-blocking follow-up notes). Full point-by-point status, exact line numbers, verification evidence, and proposed fixes for the non-blocking notes are in `REVIEW.md`.

## Outcome

- **Review 2 point status (`R2-B1`, `R2-B2`, `R2-N1`-`R2-N6`):**
  - **Fixed (8/8):** `R2-B1`, `R2-B2`, `R2-N1`, `R2-N2`, `R2-N3`, `R2-N4`, `R2-N5`, `R2-N6`.
  - **Partly fixed (0), Not fixed (0).**
  - FIX2 also caught and fixed two real races discovered during testing: `wait_boot` now tracks QEMU's PID so a stopped-and-restarted `start` #1 cannot adopt `start` #2's VM, and `wait_boot` stops when GRUB loads Xen a second time during a boot (`xen_loads > 1`).
- **Backward compatibility & `INSTALL.md`:** Pass. Verified live on `kitrev-1` started by the original live script (`list --running`, `ssh`, `dmesg`, `stop` all succeeded with the unchanged `run/NAME/` state layout) and read-only `list --running` on live `/srv/qubes-lab/xenlab/run/` (`XL-006-a`, `XL-017-r44`). All `INSTALL.md` sha256/sha512 digests match verbatim, all file replacements use same-directory atomic `mv -f` with `bin/xenlab` last, old `>` and new `>>` share `/srv/qubes-lab/xenlab/run/.lock`, and rollback sources (`xenlab-fix/ORIG/` and `xenlab-fix2/ORIG/`) match byte-for-byte.
- **Non-blocking notes (`R3-N1` to `R3-N4`):**
  1. `R3-N1` (`bin/xenlab:198-206`): `wait_boot` breaks on a new `boot_id` before checking `crash_after` and `xen_loads` (can miss a reset/crash if the second boot is already answering SSH on the first probe after the reset; 4-line reorder fixes it).
  2. `R3-N2` (`build/mkimage.sh:115-121`): `touch "$sums"` at line 119 bumps the old `XENLAB.SHA512SUMS` mtime above the newly moved image for a millisecond window before `mv -f "$sums.new" "$sums"`.
  3. `R3-N3` (`bin/xenlab:154-159,274-279,367-372`): `cmd_start` writes no pending `run/NAME/boot`, so after a triple-fault reset during `start` (no crash line), a subsequent `dmesg` does not repeat the reset warning.
  4. `R3-N4` (`bin/xenlab:122-124,195-201,275,305-310`): PID captured inside `wait_boot` after releasing `$LOCK` / after `systemctl reboot`, `boot_id` called before `vm_pid` check, and `boot_id` still inherits 60 s `SSH_OPTS` keepalives.

## Verification and constraints

- **aws2** (`qubes-lab-aws2`, `boot_id` `e8ad5338-df7d-4ce8-b79d-67546ebeb636`): line-by-line review of `bin/xenlab`, `build/mkimage.sh`, `build/provision.sh`, `build/08_xenlab`, `README.md`, `PATCH.diff`, `FULL-vs-live.diff`, `CHANGES.md`, `TESTS.md`, and `INSTALL.md`; `shellcheck -S warning` (0.9.0, exit 0) and `-S info`; transcript independence audit of `XEN-LABKIT-FIX2-20261221/out.jsonl`.
- **aws** (`<cloud-host>`, `boot_id` `01ef7bf1-d7c3-428f-b267-d98f2b13ad88`, KSM off `ksm/run 0`):
  - Verified all sha256/sha512 digests, byte-for-byte parity of `PATCH.diff`, `FULL-vs-live.diff`, `xenlab-fix2/ORIG/` vs `xenlab-fix/`, and `xenlab-fix/ORIG/` vs live `/srv/qubes-lab/xenlab/`, `bash -n`, `/usr/local/bin/xenlab` symlink, `ssh -G` keepalive precedence, `setsid` non-forking `wait $!` behavior, Xen `r44`/`r43` `Hardware Dom` messages, raw bytes of all 42 live serial logs (48 `Loading Xen` lines, 0 non-anchored) and FIX2 `Kernel panic` logs, and read-only `list --running` against live `/srv/qubes-lab/xenlab/run/`.
  - Checked `lab-capacity.sh 10` (`CAPACITY OK`, `mem_avail=41G`), ran isolated `kitrev-1` tests under `XENLAB_RUN=/tmp/kitrev3-run` (never touching any other VM or live state): `R2-N3` missing-dir `list`, old-script-started `kitrev-1` compatibility (`list --running`, `ssh`, `dmesg`, `stop`), root `sudo` multi-word `XEN_ARGS='dom0_max_vcpus=2 ept=no-pml'` start (`xl info xen_commandline` and 2 vCPUs confirmed), `reboot kitrev-1 debug` (`debug=y` + preserved `XEN_ARGS`), live `R2-B1` failed `reboot kitrev-1 release` (`boot_id=`, `build=release`, `list --running` showing `release`, `dmesg` showing panic with no false reset warning), and clean `stop`.
  - Ran deterministic static reproductions under `/tmp/kitrev3-static` for `R3-N1`, `R3-N2`, and `R3-N3`.
  - Verified afterwards: zero `kitrev` processes running, `/tmp/kitrev3*` removed, live `/srv/qubes-lab/xenlab/` file sha256s and `run/.lock` mtime (`2026-12-21 13:25:33.624750774 +0000`) unchanged, and running lane VMs (`XL-006-a`, `XL-017-r44`) untouched.
- **Files modified:** only `/srv/qubes-lab/runs/completion-20261212/XEN-LABKIT-REV3-20261221/{REVIEW.md,SUMMARY.md,STATUS}` on `aws` (plus temporary scratch under `/tmp` removed before exit). Nothing installed, no subagents started, nothing posted, no lanes started/stopped/resumed.

## Second-family independence and models per step

- Fix lane (`XEN-LABKIT-FIX2-20261221`, checked from `/srv/lanes/XEN-LABKIT-FIX2-20261221/out.jsonl`): `{('anthropic', 'claude-opus-5-5'): 117, ('ai-gateway-anthropic', 'claude-opus-5-5'): 162}` (100% Claude Opus 5.5, zero Gemini or GPT turns).
- This review lane (`XEN-LABKIT-REV3-20261221`, checked from `/root/.omo/agent/sessions/--srv-lanes-XEN-LABKIT-REV3-20261221--/2026-12-21T13-56-17-931Z_01a298e3-878b-7884-9df5-ea5035597519.jsonl` at `2026-12-21T14:11:48Z`): `{('ai-gateway', 'gemini/gemini-4-neon'): 19}` (100% `ai-gateway/gemini/gemini-4-neon`, reasoning `xhigh`, zero refusal fallbacks, zero Claude turns).

| Step | Model |
|---|---|
| Reading Review 2, FIX2 artifacts (`CHANGES.md`, `TESTS.md`, `PATCH.diff`, `FULL-vs-live.diff`, `INSTALL.md`, logs), and fixed/ORIG/live kit files | Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`) |
| Static audit (`shellcheck`, `bash -n`, digest/diff parity, `ssh -G`, `setsid`, serial-log raw-byte checks, `R3-N1`–`R3-N3` static reproductions, transcript independence check) | Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`) |
| Live single-VM verification (`kitrev-1` old-script compat, root multi-word `XEN_ARGS`, `reboot debug`, `R2-B1` failed reboot, `stop`, and clean-state verification) | Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`) |
| Writing `REVIEW.md`, `SUMMARY.md`, and `STATUS` | Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`) |
