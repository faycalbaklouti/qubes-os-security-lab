# XL-027N Summary

skills loaded: clear-human-communication, qubes-description-quality 2026-12-22T17:10Z.

## Verdicts

| Lead | Component | Verdict | Environments |
|---|---|---|---|
| `X44-0216-01` | `libxl_create.c:2264` (`do_domain_soft_reset` `close(0)`) | reproduced (3/3) | `XL-027N-r44` (`4.22.0`), `XL-027N-r43` (`4.19.6`) |
| `X44-0218-01` | `libxl_device.c:1837` (`xl devd` `nested_ao` leak) | reproduced (3/3) | `XL-027N-r44` (`4.22.0`), `XL-027N-r43` (`4.19.6`), bare-metal Qubes 4.3.2 `perf2bm` |
| `X44-0218-02` | `libxl_device.c:1752,1836` (`remove_device` / `check_and_maybe_remove_guest` freed `gc` UAF) | reproduced (3/3) | `XL-027N-r44` (`4.22.0`), `XL-027N-r43` (`4.19.6`); Qubes 4.3.2 VM template check on `perf2bm` |
| `X44-0219-03` | `libxl_disk.c:1197,1611` (stubdom `libxl_cdrom_insert` UAF, dup `X44-0220-01`) | reproduced (3/3 each variant) | `XL-027N-r44` (`4.22.0`, ASan + stock `SIGSEGV`); `r43` (`4.19.6`) rejection confirmed |

No fixes were written, no public posts or judge queue items were created, and no subagents were spawned.

## Key lab findings beyond static review

- **`X44-0218-01` measured leak rate on live Qubes OS 4.3.2 (`perf2bm`, `ksm=0`):** An unprivileged AppVM (`xl027n-cli`) looping its own `device/vif/0/state` (`5 -> 6 -> 1 -> 4`, 1 ms sleep per write) drove `2,166` backend state watch events in `5.55 s` in `xl027n-net`'s `xendriverdomain.service` (`/usr/lib/xen-4.20/bin/xl devd`), raising `VmRSS` from `2552 kB` to `3940 kB` (`+1,388 kB`, `~250 kB/s`, `~656 B/event`) and `VmData` from `516 kB` to `1720 kB`, with zero reclamation after idle or client shutdown (`3960 kB`).
- **`X44-0218-02` / `V-023-01` Qubes 4.3.2 template distinction (`perf2bm`):** Both stock `debian-13-xfce` (`xen-utils-common 4.20.3+127-gc42374a105-0+deb13u1`) and `fedora-44-xfce` (`xen-libs-4.21.2-6.fc44.x86_64`) NetVM templates ship upstream distro `xen-libs`, not Qubes's dom0 `qubes-vmm-xen` `xen-libs` package carrying patch `0605`/`0606`. Consequently, in those stock Qubes 4.3.2 NetVMs, normal client shutdown clears `nft set ip qubes downstream` without hitting `(null)/state`; the patch `0605`/`0606` deterministic trigger runs when a driver domain uses Qubes-patched `libxenlight` (`r44`/`r43`), while upstream distro `xl devd` remains vulnerable on any synchronous removal failure (e.g., `!state` TOCTOU race).
- **`X44-0219-03` live uninstrumented crash (`r44`):** Both Variant (b) (QMP disconnect right after `remove-fd`, no timing needed) and Variant (a) (40 s `cis->time` timeout) crashed stock uninstrumented `/lib/libxenlight.so.4.22.0` with `SIGSEGV` (`exit=139`) during normal `libxl_osevent_beforepoll`/`afterpoll` polling (3/3 on Variant (b), 1/1 on Variant (a)), and triggered ASan `heap-use-after-free` in `beforepoll_internal` (`libxl_event.c:1306`) on the freed 1,752-byte `cis` region (3/3 on Variant (b), 3/3 on Variant (a)).

## Hosts, boot IDs, and lab cleanup

- `aws2` (`qubes-lab-aws2`, `boot_id=e8ad5338-df7d-4ce8-b79d-67546ebeb636`): orchestration, local source inspection, and script authoring.
- `aws` (`xenlab`, `boot_id=843bd23c-1911-4b25-977e-80b053fa9928`, `ksm=0`): nested `xenlab` VMs `XL-027N-r44` (`boot_id=6f56c812-69eb-47c8-8454-e6c4d7fc6351`, `ksm=0`) and `XL-027N-r43` (`boot_id=63fde481-520c-4532-9610-8b7fd967c82a`, `ksm=0`). Both VMs were stopped and their overlays deleted (`xenlab list --running`: `running 0/8`). Note: an earlier `XL-027N-r43` instance (`boot_id=9ad4271a-a8be-477b-b44a-594b625738ad`) hit a Xen 4.19.6 `page_alloc.c:1443` panic after an interrupted test cleanup (`logs/r43-first-serial.log`) and was stopped and replaced by a clean `XL-027N-r43` boot before all recorded `r43` runs.
- `perf2bm` (`dom0`, `boot_id=e9a577f1-113b-43c8-89f9-a1968ce39ff8`, `ksm=0`): non-disruptive throwaway NetVM + AppVM tests under `/root/e2e/LOCK`, no dom0 package modifications; all throwaway qubes removed (`qvm-ls | grep xl027n` empty) and lock released.

## Model record

| Step | Model |
|---|---|
| Source review and test planning (`X44-0216-01`, `X44-0218-01`, `X44-0218-02`, `X44-0219-03`) | Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`, xhigh) |
| Test harness authoring (`xtf_xl027n_sr`, `xl027n_soft_reset.c`, `xl027n_cdrom_uaf.c`, `qmp_stubdom.py`, shell runners) | Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`, xhigh) |
| Lab execution, log capture, and teardown (`xenlab` `r44`/`r43` and `perf2bm`) | Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`, xhigh) |
| Lane notes (`LAB.md`, `SUMMARY.md`, `STATUS`) | Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`, xhigh) |

Source: verified from `/srv/lanes/XL-027N/out.jsonl` (275 assistant messages) and `/root/.omo/agent/sessions/--srv-lanes-XL-027N--/2026-12-22T16-13-56-477Z_01a29e87-e77d-7111-8d06-89953ef715d7.jsonl` (92 assistant messages); 100% of assistant messages have provider `ai-gateway` and model `gemini/gemini-4-neon`. No refusal-fallback model answered.

## Deliverables in `R/XL-027N/`

- `LAB.md`, `SUMMARY.md`, `STATUS`
- `scripts/`: `xtf_xl027n_sr/{Makefile,main.c}`, `xl027n_soft_reset.c`, `run_x44_0216_01.sh`, `build_pv_rootfs.sh`, `run_x44_0218.sh`, `run_perf2bm_0218.sh`, `qmp_stubdom.py`, `xl027n_cdrom_uaf.c`, `run_x44_0219_03.sh`
- `logs/`: environment records (`r44-run-info.txt`, `r43-run-info.txt`, `XL-027N-r44-env.txt`, `XL-027N-r43-env.txt`, `XL-027N-r44-dmesg.log`, `XL-027N-r43-dmesg.log`), `x44-0216-01-{r44,r43}[.log]`, `x44-0218-{r44,r43}[.log]`, `perf2bm-0218.log`, `perf2bm-fedora-0218.log`, `x44-0219-03-r44-osevent[.log]`, `x44-0219-03-r44[.log]`, `x44-0219-03-r43[.log]`.
