# XEN-LABKIT-20261221 summary

The shared Xen lab kit is ready on the lab host `aws`. `xenlab start NAME xen44|xen43 [release|debug]` gives a lab lane a Xen VM built from the wave's patched trees in about 20 seconds, with XTF ready in `/opt/xtf`. Two lab lanes, XL-005 and XL-004, already started kit VMs, at 09:17 and 09:21 UTC.

## What is on the lab host

| Path | What it is |
|---|---|
| `/usr/local/bin/xenlab` | Link to `/srv/qubes-lab/xenlab/bin/xenlab` (sha256 `996e562e...`), on the `ubuntu` user's PATH; root calls run as `ubuntu` |
| `/srv/qubes-lab/xenlab/images/xen44.qcow2` | Debian 13.8 dom0 with Xen 4.22.0 from trees/r44 (qubes-vmm-xen `main`, 64 patches), 3.8 GB |
| `/srv/qubes-lab/xenlab/images/xen43.qcow2` | Debian 13.8 dom0 with Xen 4.19.6 from trees/r43 (qubes-vmm-xen `release4.3` rel 9, 84 patches), 3.7 GB |
| `/srv/qubes-lab/xenlab/README.md` | How to use it, what the images contain, the limits and how the kit differs from Qubes OS |
| `/srv/qubes-lab/xenlab/build/`, `src/`, `keys/` | The image build scripts, the source copies (both trees, qemu-xen at the pinned tags, XTF `453490df6f65`), the ssh key |

Each image has a release hypervisor built from the Qubes package config (`xen/.config`), booted by default, and a debug hypervisor built with the Qubes spec's own debug recipe (`CONFIG_DEBUG=y`, `CONFIG_FRAME_POINTER=y`, `CONFIG_TRACEBUFFER=y`). Each image also carries xl and libxl from the same tree, qemu-xen as the HVM device model, XTF built in `/opt/xtf`, sshd with the kit key, and GRUB, Xen and Linux on the serial port (`run/NAME/serial.log`). The xen43 release config matches `/boot/xen-4.19.6.config` of the installed Qubes package on perf3bm except for `CONFIG_GCC_VERSION`.

## Verification

`VERIFY.md` has the commands and verbatim output. In the final run on the shipped script, all four boots (both images, release and debug) showed the right banner (`debug=n` or `debug=y`), and `test-pv64-example` and `test-hvm64-example` passed on each. `xenlab start` took 18 or 19 seconds until ssh answered (19 to 25 seconds wall time). Over the 20 starts of five runs, the wall time was 19 to 36 seconds. The longer starts were always the third or fourth VM of a run.

The same script also passed these checks: the refusals, `XEN_ARGS`, a rebuild of the debug hypervisor (8 seconds) and `xenlab reboot` into it (27 seconds), a tools rebuild, console mode on request, the serial-console login, and the README's Quick start with a custom XTF test. After a forced dom0 crash, `xenlab dmesg` printed Xen's `Hardware Dom0 crashed: 'noreboot' set` from the serial log within 5 seconds.

## Decisions lanes and the orchestrator should know

- `xenlab xtf` runs XTF in logfile mode. XTF's default console mode lost 5 of 84 cold-cache runs of `test-pv64-example` on both images (`xenconsole: Could not read tty from store`), while logfile mode passed 84 of 84. `--results-mode=console` after the test name brings the old mode back.
- I added `xenlab reboot NAME [release|debug]`, which the brief didn't ask for. After a hypervisor rebuild, a reboot over ssh followed by "wait until ssh answers" returned after 1 second in one check, because the old boot still answered. `reboot` and `start` now wait for a new `boot_id`.
- `start`, `xtf`, `dmesg` and `reboot` don't read stdin. Before that fix, `xenlab start` in a script fed through `ssh aws bash -s` swallowed the rest of the script. `xenlab ssh` still passes stdin on, as plain ssh does, and the README says so.
- The debug build is picked per start through a 1 MB FAT config disk that GRUB reads, because all overlays share the base image's `grub.cfg`. `XEN_ARGS` reaches the Xen command line the same way.
- The device model is qemu-xen built from the tag each tree's `Config.mk` pins (`qemu-xen-4.22.0`, `qemu-xen-4.19.1`). The Qubes package uses the system QEMU instead. The tools are configured as in the Qubes spec, minus stubdom, docs, OCaml, Go and the XSM policy.
- The Xen command line is the Qubes default (`ucode=scan smt=off gnttab_max_frames=2048 gnttab_max_maptrack_frames=4096`), plus the serial console, full logging, `noreboot` and a fixed 2 GB dom0.
- The limits are as briefed: at most 8 kit VMs, and no start under 12 GB of `MemAvailable`. RAM is preallocated at start, so the next start's check already counts it. Every VM runs with `mem-merge=off`, and the host's KSM stayed off (`ksm_run 0` in every log).

The README's "How the kit differs from a Qubes OS machine" lists what lanes must say when they report a kit result. Xen runs nested with no IOMMU. dom0 is Debian with xl, not Qubes dom0, and the HVM device model runs in dom0, not in a stub domain. The compiler is GCC 14.2.0 from Debian, not 14.3.1 from Fedora.

## Not done or not exercised

- The `BOOT_TIMEOUT` path, the interactive `xenlab ssh NAME` shell, eight real VMs at once and the 12 GB floor under real memory pressure. Both refusals ran on script copies with changed constants.
- A complete image rebuild with the final `mkimage.sh` and `provision.sh`. Three fixes in them were applied by hand in the builder VMs: source ownership, cloud-init's netplan file and the timers. I didn't rebuild while lanes were using the images.
- Nothing was queued, posted or mailed. The work is infrastructure only, so no duplicate search was needed beyond the fact that `/srv/qubes-lab/xenlab` didn't exist before.

## For the orchestrator

- Resumability: the kit sources are in this lane's `kit/` folder (`bin/xenlab`, `build/mkimage.sh`, `build/provision.sh`, `build/08_xenlab`, `README.md`), and the README's "Rebuilding the images" section has the commands that set up `src/` and `images/` from nothing. `ops_sync.py` and `RESUME.md` could map `/srv/qubes-lab/xenlab/{bin,build,README.md}`. The images (7.8 GB) and `src/` (456 MB) are rebuildable and too large to sync.
- `keys/xenlab_ed25519` is a throwaway key that only reaches kit VMs on `127.0.0.1` of the lab host. Its public half is inside both images, so losing it means rebuilding them. Add it to the encrypted secrets bundle if that matters.
- Lab lane briefs can point to `/srv/qubes-lab/xenlab/README.md`. Its Quick start is the flow checked here.
- The lab host's root file system was 90% full (about 50 GB free) on 21 Dec, and kit overlays grow with what VMs write.

## Hosts and other lanes' state

- aws2 (`qubes-lab-aws2`, boot_id `e8ad5338-df7d-4ce8-b79d-67546ebeb636`) only ran this session and edited the scripts. It ran no build or VM.
- aws (`<cloud-host>`, boot_id `01ef7bf1-d7c3-428f-b267-d98f2b13ad88`) ran the two builder VMs (removed, work disks deleted) and every kit VM, all stopped. I removed my run dirs by name and left XL-004-a's and XL-005-a's alone.
- perf3bm: read only. I ran `rpm -q xen-hypervisor xen-libs` and copied `/boot/xen-4.19.6.config`. No package swap, no lock.
- XL-001's files (`/srv/lanes/XL-001/xtf`, `lab`) were only read. The VMs `qubes-XL-001` (QEMU pid 273381) and `qubes-XL-002` (pid 128125) ran untouched throughout.

## Models per step

From this session's transcript (checked at 09:27 UTC): 108 model fields read `claude-opus-5-5`, 3 read `anthropic/claude-opus-5-5`, and the only provider is `anthropic`. No refusal fallback answered, and no Gemini or GPT model took part.

| Step | Model |
|---|---|
| Survey of the trees, the Qubes spec, XL-001's lab and the lab host | Claude Opus 5.5 |
| Image build scripts (`mkimage.sh`, `provision.sh`, `08_xenlab`) and both image builds | Claude Opus 5.5 |
| `xenlab` script, its fixes and the check scripts | Claude Opus 5.5 |
| Verification runs, the console-race diagnosis and the timing | Claude Opus 5.5 |
| README.md, VERIFY.md and this summary | Claude Opus 5.5 |

No step had a review by a second model family, because this lane can't start subagents. The kit is internal lab infrastructure, and nothing in it goes upstream.

## Skills and checks

- Skills loaded: clear-human-communication (SKILL.md, lines 1 to 80) at 2026-12-21T08:47:35Z. qubes-code-quality and qubes-description-quality weren't needed: I wrote no code in a Qubes or upstream repository, no commit message, and no submission or tracker text.
- shellcheck (`-S warning`) is clean on `xenlab`, `mkimage.sh`, `provision.sh` and the check scripts.
- The style check (`--kind issue`) ran on README.md as information. Its 19 FAILs are all public-posting rules: the missing AI-disclosure line, the lab host name, internal paths and run IDs, and "lane id". They don't fit an internal README whose job is to name the host and its paths, and the README is not published. The remaining WARNs are about the density of command and path names, which a lab lane needs in this README. I fixed the sentences it flagged for semicolons and length.

## Lane folder

| File | What it is |
|---|---|
| `README.md` | Copy of `/srv/qubes-lab/xenlab/README.md` |
| `VERIFY.md` | Commands and verbatim output of the final checks, the start times of all runs, the console-race counts |
| `SUMMARY.md` | This file |
| `STATUS` | One line, written last |
| `kit/` | Copies of `bin/xenlab`, `build/*` and `README.md` as installed |
| `verify/` | The check scripts, every log (named by script version), and the serial logs of my test VMs in `serial/` |
