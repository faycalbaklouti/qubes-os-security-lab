# XEN-LABKIT-REV2-20261221 summary

Independent second-family re-review of the Xen lab kit fixes from `XEN-LABKIT-FIX-20261221` (`/srv/qubes-lab/xenlab-fix/`, `PATCH.diff`, `CHANGES.md`, `TESTS.md`, `INSTALL.md`).

**Verdict:** `changes` (2 blocking points, 6 non-blocking points). Full line-by-line status, failing cases, and proposed fixes are in `REVIEW.md`.

## Outcome

- **Review 1 point status (`B1`-`B6`, `N1`-`N6`):**
  - **Fixed (8):** `B1`, `B3`, `B5`, `B6`, `N1`, `N3`, `N5`, `N6`.
  - **Partly fixed (4):** `B2` (unlocked `remove_vm_files` at `bin/xenlab:260`), `B4` (stale `run/NAME/boot` after a failed `xenlab reboot` plus old-script watchdog-reset warning gap), `N2` (all no-rebuild items fixed; `BUILD_INFO` and clean full rebuild deferred to next image build as scoped; `autoreconf -i` omission verified against `xen.spec.in:445,474-477`), `N4` (`list` shows wrong build after a failed `xenlab reboot`).
  - **Not fixed (0).**
- **Compatibility & `INSTALL.md`:** State layout under `run/NAME/` is backward-compatible with VMs started by `ORIG/bin/xenlab` (and rollback-compatible). `INSTALL.md` steps are atomic (same-directory `mv -f`, `XENLAB.SHA512SUMS` before `bin/xenlab`, `bin/xenlab` last, identical `.lock` inode across `>` and `>>`, all sha256/sha512 digests verified byte-for-byte against `/srv/qubes-lab/xenlab-fix/` and live images).
- **Blocking defects to fix before install (~6 lines in `bin/xenlab`):**
  1. `R2-B1` (`bin/xenlab:265-283,145-148,322-337,383-389`): A failed `xenlab reboot` (boot panic or timeout) leaves the previous boot's `run/NAME/boot` intact, causing `xenlab dmesg` to print the prior boot's `boot_id`/`build` and emit a false-positive `booted again (a reset?)` stderr warning, and causing `xenlab list` to display the wrong build. Reproduced live on `kitrev-1`.
  2. `R2-B2` (`bin/xenlab:257,260`): `cmd_start` runs `vm_pid || remove_vm_files` after releasing `$LOCK` (`exec 9>&-`), which can delete a concurrent retry `start`'s `disk.qcow2`, `cfg.img`, `port`, sockets, and `qemu.pid` during `-mem-prealloc` and leave an untracked 8 GB QEMU process.
- **Non-blocking defects (`R2-N1` to `R2-N6`):** old-script VM watchdog-reset gives no stderr warning in `dmesg`; `dmesg` `awk` exit 2 when `info` exists without `serial.log`; `list` `df` error when `$RUN` does not exist yet; 60 s SSH keepalive delay on `systemctl reboot` into a boot panic; `CRASH_RE`/`booted_again` anchoring and Linux `Kernel panic` coverage; concurrent `mkimage.sh finalize` temp-file collision, `provision` start/wait race, and `cmd_stop:362` `kill -9` micro-race.

## Verification and constraints

- **aws2** (`qubes-lab-aws2`): `bash -n`, `shellcheck -S warning` (exit 0) and `-S info`, static line-by-line review of all fixed files vs `ORIG/` and `PATCH.diff`, and transcript independence audit.
- **aws** (`<cloud-host>`, `boot_id` `01ef7bf1-d7c3-428f-b267-d98f2b13ad88`, KSM off `ksm/run 0`):
  - Verified sha256 of all 4 files in `/srv/qubes-lab/xenlab-fix/`, byte-for-byte parity of `PATCH.diff`, `ORIG/` parity with live `/srv/qubes-lab/xenlab/`, sha512 of live `xen44.qcow2` and `xen43.qcow2`, Xen `r44`/`r43` panic/shutdown strings, `xen.spec.in:445,474-477`, and read-only `xenlab-fix/bin/xenlab list` on live `/srv/qubes-lab/xenlab/run/`.
  - Ran static edge-case probes under `/tmp/kitrev-static-test` (cleaned up) reproducing `R2-N2` and `R2-N3`.
  - Checked `lab-capacity.sh 8` (`CAPACITY OK`), started one isolated VM `kitrev-1` under `XENLAB_RUN=/tmp/kitrev-run` (while live lane VM `XL-014-r44` held port `22400`; `kitrev-1` cleanly took `22401` and left `XL-014-r44` and `/srv/qubes-lab/xenlab/run/.lock` mtime untouched): verified root multi-word `XEN_ARGS='dom0_max_vcpus=2 ept=no-pml'`, `xtf`, `reboot kitrev-1 debug` preserving `XEN_ARGS`, live reproduction of `R2-B1` on a panicking `xenlab reboot kitrev-1 release`, `stop kitrev-1`, and post-stop refusals. Confirmed `pgrep -fa kitrev` empty and `/tmp/kitrev-run` deleted.
- **Files modified:** only `/srv/qubes-lab/runs/completion-20261212/XEN-LABKIT-REV2-20261221/{REVIEW.md,SUMMARY.md,STATUS}` on `aws` (plus temporary scratch under `/tmp` removed before exit). No kit files installed, no other VM touched, no subagents started, nothing posted.

## Second-family independence and models per step

- Fix lane (`XEN-LABKIT-FIX-20261221`, checked from `/srv/lanes/XEN-LABKIT-FIX-20261221/out.jsonl`): `{'anthropic/claude-opus-5-5': 372}` (100% Claude Opus 5.5).
- This review lane (`XEN-LABKIT-REV2-20261221`, checked from `/root/.omo/agent/sessions/--srv-lanes-XEN-LABKIT-REV2-20261221--/2026-12-21T11-22-51-742Z_01a29857-0dde-7ee3-8f58-02e5ec610b74.jsonl` at `2026-12-21T11:39:10Z`): `{('ai-gateway', 'gemini/gemini-4-neon'): 20}` (100% `ai-gateway/gemini/gemini-4-neon`, reasoning `xhigh`, zero refusal fallbacks, zero Claude turns).

| Step | Model |
|---|---|
| Reading Review 1, fixed kit files, `ORIG/`, `PATCH.diff`, `CHANGES.md`, `TESTS.md`, `INSTALL.md` | Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`) |
| Static audit (`shellcheck`, `bash -n`, Xen `r44`/`r43` crash paths, `xen.spec.in`, edge-case probes) | Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`) |
| Live single-VM verification (`kitrev-1` multi-word root `XEN_ARGS`, `reboot`, `R2-B1` repro, `stop`) | Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`) |
| Writing `REVIEW.md`, `SUMMARY.md`, and `STATUS` | Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`) |
