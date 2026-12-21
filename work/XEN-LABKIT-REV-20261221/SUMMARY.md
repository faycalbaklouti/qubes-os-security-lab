# XEN-LABKIT-REV-20261221 summary

Independent second-family review of the shared Xen lab kit built by `XEN-LABKIT-20261221` (`/srv/qubes-lab/xenlab/`, `bin/xenlab` sha256 `996e562eb24d23351dec96cedc892debf1d7c6060573d0e23975623641198954`).

**Verdict:** `changes` (6 blocking points, 6 non-blocking points). Details, exact file:line citations, failing cases, and proposed fixes are in `REVIEW.md`.

## Key findings

- **Build fidelity is solid:** Both `xen44` (Xen 4.22.0 + 64 `qubes-vmm-xen` `main` `9b0525df4bcc` patches) and `xen43` (Xen 4.19.6 + 84 `release4.3` `60777e871b5a` patches) match `/srv/lanes/xenwave/trees/{r44,r43}` byte-for-byte (`8219423adab3...` and `4c270db6f78b...`). Both release `.config`s match the Fedora 41 wave reference builds (`XEN-WAVE-SETUP-20261219/work/build-{r44,r43}/xen/.config`, and `perf3bm` for r43) except for `CONFIG_GCC_VERSION` (`140200` vs `140301`), and both debug `.config`s match Qubes `xen.spec.in:495-498` (`CONFIG_DEBUG=y`, `CONFIG_FRAME_POINTER=y`, `CONFIG_TRACEBUFFER=y`). All four verify boots and `VERIFY.md` match the raw `verify/final-*.log` files.
- **Blocking issues (all fixable in host scripts/docs without rebuilding the live base images):**
  1. `bin/xenlab:79-82` (`need_vm`): only checks `[ -f "$RUN/$1/port" ]`, never `vm_pid "$1"`. After a VM exits without `xenlab stop`, `free_port()` reassigns its port to another lane's VM, and subsequent commands on the dead VM silently SSH/XTF/copy/reboot the other lane's live VM (potentially a different Xen tree/build).
  2. `bin/xenlab:67-77,207-222`: `cmd_stop()` does not take `$RUN/.lock`, racing with `cmd_start()`/`free_port()` (can abort concurrent starts or unlink a starting VM's pid/overlay during `-mem-prealloc`, leaving an untracked 8 GB QEMU process). Also `ss -Htln ... | grep -q .` under `pipefail` can return an occupied port on `SIGPIPE`.
  3. `bin/xenlab:38-42`: root re-exec via `sudo -u "$owner" -H` silently strips `XEN_ARGS` and `BOOT_TIMEOUT` under `Defaults env_reset` on `aws` (verified live).
  4. `bin/xenlab:96-107,196,199-205`: `xenlab xtf` returns undifferentiated SSH exit `255` after 60 s on a Xen crash; `xenlab dmesg` has no timeout around `vm_ssh`, exits `0` on failure, and `tail -n 40` truncates Xen crash dumps; `wait_boot` waits 600 s on boot-time Xen panics; triple faults silently reboot QEMU.
  5. `bin/xenlab:138-139,199-205,224-242` and `images/SHA512SUMS`: host `/sys/kernel/mm/ksm/run` (currently `0`), `mem-merge=off`, and base-image checksums (`xen44.qcow2`, `xen43.qcow2`) are not recorded by `xenlab` commands or `images/SHA512SUMS`.
  6. `README.md:169-178` and `build/mkimage.sh:63-93`: `./mkimage.sh <name> provision` backgrounds `provision.sh` and returns immediately, so running the documented five-step rebuild recipe back to back reboots the builder VM 1 second into provisioning, and `finalize` does not check step markers.
- **Non-blocking issues:** `xenlab copy` `scp -r` repeat-directory nesting footgun and missing `--`; internal build manifest / `Latest ChangeSet:` / `autoreconf -i` / `xen-syms` copy note / unverified clean rebuild of final builder scripts; missing disk-space guard (root FS is 90% full, 51 GB free) and unbounded stopped `run/` directories; `BOOT_TIMEOUT` integer check, empty `boot_id` guard, and `cmd_reboot` build-column drift; QEMU slirp `10.0.2.2` host-loopback reachability; optional `xenlab console` wrapper.

## Constraints and host verification

- **aws2** (`qubes-lab-aws2`, boot_id `e8ad5338-df7d-4ce8-b79d-67546ebeb636`): read-only inspection of `/srv/lanes/xenwave/`, `/srv/lanes/XEN-LABKIT-20261221/`, and `shellcheck` against the kit scripts. No local files modified.
- **aws** (`<cloud-host>`, boot_id `01ef7bf1-d7c3-428f-b267-d98f2b13ad88`): read-only inspection of `/srv/qubes-lab/xenlab/`, `/srv/qubes-lab/runs/completion-20261212/XEN-LABKIT-20261221/`, `/srv/qubes-lab/runs/completion-20261212/XEN-WAVE-SETUP-20261219/`, `/srv/qubes-lab/repos/qubes-vmm-xen`, `xenlab --help`, `xenlab list`, `ps`, `df`, `sudo -l`, and `/sys/kernel/mm/ksm/run` (`0`). No kit VMs started, stopped, or modified; no kit files or images modified.
- **Files written:** only `/srv/qubes-lab/runs/completion-20261212/XEN-LABKIT-REV-20261221/{REVIEW.md,SUMMARY.md,STATUS}` on `aws`.

## Second-family independence and models per step

- Author lane (`XEN-LABKIT-20261221`, checked from `/srv/lanes/XEN-LABKIT-20261221/out.jsonl`): 111/111 assistant messages from `anthropic` / `claude-opus-5-5`.
- This review lane (`XEN-LABKIT-REV-20261221`, checked from `/root/.omo/agent/sessions/--srv-lanes-XEN-LABKIT-REV-20261221--/2026-12-21T09-31-47-174Z_01a297f1-5c65-72c4-af97-6083ab386deb.jsonl` at `2026-12-21T09:46:04Z`): {('ai-gateway', 'gemini/gemini-4-neon'): 23} - 100% `ai-gateway` / `gemini/gemini-4-neon` (reasoning `xhigh`), zero refusal fallbacks, zero Claude turns.

| Step | Model |
|---|---|
| Inventory of kit files, verify logs, and local Xen r44/r43 trees | Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`) |
| Build fidelity audit (tree digests, configs vs wave/perf3bm, `xen.spec.in`, serial logs, `VERIFY.md` log parity) | Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`) |
| Line-by-line audit of `bin/xenlab`, `build/{mkimage.sh,provision.sh,08_xenlab}`, `xtf-runner`, and live host state | Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`) |
| Evidence, KSM, isolation/safety, and README recipe audit | Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`) |
| Writing `REVIEW.md`, `SUMMARY.md`, and `STATUS` | Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`) |
