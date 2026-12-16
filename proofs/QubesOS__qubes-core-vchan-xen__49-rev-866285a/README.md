# QubesOS/qubes-core-vchan-xen#49: end-to-end record of the revision on main 866285a

With privcmd restricted in a qube, libvchan from main stops qrexec from starting, and the qube
fails to boot. With this branch the qube boots. Built against Linux headers that carry the
proposed `IOCTL_EVTCHN_STATUS`, and running on a kernel that has it, its agents hold no privcmd
descriptor, and a call into a peer that is killed still ends after 10 s. Reverting the commit
brings the boot failure back. In dom0 main, the branch and the revert behave the same.

## What was tested

Commit `9abc46f9a024aa7e8c4c1c36f234dda0063e8d56` (tree `4871cd114c07bf424dde0f75be859510c9688324`),
one commit on upstream main `866285adb87896e3e25d97c5865e3fef1ec73689`. The commit pushed to the
PR has the same tree, signed.

Builds, each made as RPMs the way the package ships (`rpm_spec/libvchan.spec.in` with the
builderv2 `generate-spec` script, `rpmbuild -ba` in Fedora 41 and Fedora 44 containers with the
Qubes R4.3 repositories; scripts in `build-method/`):

| Build | Source | Notes |
|---|---|---|
| main | `866285adb878` | |
| branch | `9abc46f9a024` | today's kernel-headers: the ioctl code is compiled out |
| branch, RFC headers | `9abc46f9a024` | Fedora 44 kernel-headers with the RFC `IOCTL_EVTCHN_STATUS` definition added to `<xen/evtchn.h>` before the build (`build-method/in-container.sh`) |
| revert | `73508724edb5`, the branch plus `git revert` | tree `3008bfa87ab5`, identical to main |

Only the RFC-header build imports `ioctl` (`nm -D`, `build-logs/ioctl-imports.txt`).

Other build checks on the final tree: gcc `-Wall -Wextra -Werror` with and without
`-DHAVE_RELEASE_DOMAIN_DOMID_WATCH` and with the RFC header, `make -C test`, and a
`-DCONFIG_STUBDOM` syntax check of `init.c` and `io.c`. clang stops on
`init.c:84` (`-Wsingle-bit-bitfield-constant-conversion`) on unmodified main too; this change
doesn't touch that line.

## Environment

- Qubes release 4.3.2 (R4.3) on real hardware. KSM was off in dom0, so the times and memory of the daemons below are unaffected. dom0
  kernel `6.18.64-1.qubes.fc41`, Xen 4.19.6, `qubes-core-dom0-4.3.53`,
  `qubes-core-qrexec-dom0-4.3.15`, `qubes-gui-daemon-4.3.20`, `qubes-db-dom0-4.3.3`, stock
  `qubes-libvchan-xen-4.2.8-1.fc41` (restored after each dom0 arm, `rpm -V` clean). All runs
  share one dom0 boot (`boot_id 2b9452b8-8c8e-474c-81a2-e988c10e27da`). Other test lanes had
  throwaway qubes running on the same host; the dom0 package was swapped only for the dom0 arms.
- Test templates: clones of `fedora-44-xfce` (`qubes-core-agent-4.3.48`,
  `qubes-core-qrexec-vm-4.3.15`, `qubes-gui-agent-4.3.21`) in which only `qubes-libvchan-xen`
  was replaced (`rpm -V` clean, `logs/setup.log`), plus `vchan-wait-test`
  (`scripts/vchan-wait-test.c`).
- Peer qube: on the stock `fedora-44-xfce`, with `test.V49Hold` (sleeps 40 s) and
  `test.V49Count` (`wc -c`), allowed by a policy file limited to the test qubes' tag.
- VM kernels, all the `vmlinuz` of `6.18.64-1.qubes.fc41`:

| Name in the logs | xen-evtchn module | privcmd |
|---|---|---|
| `6.18.64-1.fc41` | stock | unrestricted (Qubes default) |
| `6.18.64-1.fc41-rv3ioctl` | with `IOCTL_EVTCHN_STATUS` | unrestricted |
| `6.18.64-1.fc41-rv3ioctl-r` | with `IOCTL_EVTCHN_STATUS` | restricted (`xen_privcmd.unrestricted` removed) |
| `6.18.64-1.fc41-rv3-r` | stock | restricted |

The module with the ioctl (`xen-evtchn.ko`, sha256 `1ab81efbddbd9cd1...`) was built from
`kernel-devel-6.18.64-1.qubes.fc41` with the `drivers/xen/evtchn.c` hunks of the RFC sent to
xen-devel on 11 Dec 2026
(https://lore.kernel.org/all/179702185684.2145175.6463388890604751600@proton.me/). The hunks are in
`kernel/xen-evtchn-rfc-module-hunks.patch`. No upstream kernel has the ioctl, and nobody had
replied to the RFC when these runs were made.

## Results

### Qubes

Each row is a fresh qube. "Waiting" is `vchan-wait-test`: a vchan server waits for a client from
the peer, which is killed after 4 s. "Connected" is a call to `test.V49Hold` in the peer, which
is killed after 6 s. Descriptors are those of qrexec-agent, qubesdb-daemon and qubes-gui.

| Build | VM kernel | privcmd | Boots | privcmd fds in the agents | Waiting: after peer killed | Connected: caller | Log |
|---|---|---|---|---|---|---|---|
| main | stock | unrestricted | yes | 4 (+2 hypercall) from the start | `libvchan_wait` returns -1 | exits after 10 s | `logs/vm-base.log` b1 |
| main | stock | restricted | no: `qubes-sysinit.service` hangs, qrexec not reachable in 150 s | - | - | - | b2 |
| main | with ioctl | restricted | no: `qubes-sysinit.service` fails | - | - | - | b3 |
| branch | stock | unrestricted | yes | 4, opened at the first check (none at 2 s) | -1 | exits after 10 s | `logs/vm-pr.log` p1 |
| branch | stock | restricted | yes | 3, opened at the first check | still waiting at 25 s | still waiting at 60 s | p2 |
| branch | with ioctl | restricted | yes | 3, opened at the first check | still waiting at 25 s | still waiting at 60 s | p3 |
| branch, RFC headers | with ioctl | restricted | yes | none | -1 | exits after 10 s | `logs/vm-prrfc.log` f1 |
| branch, RFC headers | with ioctl | unrestricted | yes | none | -1 | exits after 10 s | f2 |
| branch, RFC headers | stock | unrestricted | yes | 4, opened at the first check | -1 | exits after 10 s | f3 |
| branch, RFC headers | stock | restricted | yes | 3, opened at the first check | still waiting at 25 s | still waiting at 60 s | f4 |
| revert | stock | unrestricted | yes | 4 from the start | -1 | exits after 10 s | `logs/vm-rev.log` r1 |
| revert | stock | restricted | no: qrexec not reachable in 150 s | - | - | - | r2 |

The rows that still wait (p2, p3, f4) are the stated limit: without the ioctl, with restricted
privcmd, libvchan can only rely on the ring flags and misses a peer that is destroyed. Such a
qube boots, which it doesn't with main.

In every qube that booted: a GUI window in dom0, 3 MB in each direction between the qube and the
peer (`fwd_3MB exit=0`, `rev_3MB exit=0`), five dom0 calls, a clean shutdown, and `qvm-copy` of
4 MB with matching sha256 (`logs/copy-check.log`). In the second pass the copy step inside the arm logs failed with "A file
named c.bin already exists", because the peer kept the file of the first pass. So the copy was
repeated separately after clearing the incoming folder of the peer.

### dom0

The same checks ran with each build installed in dom0 (`logs/dom0-base.log`,
`logs/dom0-pr.log`, `logs/dom0-rev.log`), with three fresh qubes started after the swap:

| Check | main | branch | revert |
|---|---|---|---|
| `/proc/xen/capabilities` | `control_d` | `control_d` | `control_d` |
| qrexec-daemon, qubesdb-daemon, qubes-guid | 1 epoll (the #48 watch), 2 hypercall, 4 privcmd | same | same |
| 50 MB `qvm-run` each way, sha256 | match | match | match |
| `qvm-copy-to-vm` between qubes, GUI window | ok | ok | ok |
| CPU ticks of every vchan daemon in 9 s after another qube shut down | 0-1 (one other lane's qubes-guid: 6) | 0-1 | 0-1 |
| Qube paused 5 s | daemons alive, 0 ticks | same | same |
| `qrexec-client -w 5` to a stopped agent | exit 125 after 5 s | same | same |
| Blocked qrexec-daemon, another qube killed | alive, 0 ticks | same | same |
| Then its own qube killed | daemons and domain gone after 1372 ms | 1415 ms | 1367 ms |

## Passes

The first pass (`logs/pass1/`, `run-all.out`) tested tree `ebfac2221211`, which treated a missing
`/proc/xen/capabilities` as dom0. In qubes `/proc/xen` is empty (xenfs isn't mounted), so that
tree opened libxenctrl at init everywhere and the RFC-header build never used the ioctl (rows
f1-f4 held privcmd). The final tree treats a missing file as "not dom0". The second pass
(`rerun.out`) rebuilt the branch and revert templates and repeated every branch and revert arm.
The main arm and the dom0 main arm are from the first pass. Main didn't change.

## Not tested

- Stubdomains (HVM qubes), a GUI domain (sys-gui), qubes with network, Debian and Arch templates.
- The paths where `/dev/xen/evtchn` or libxenctrl can't be opened. Only reading the code covers them.
- No upstream kernel has `IOCTL_EVTCHN_STATUS`; the ioctl rows used the RFC module.

## Models

Models used: finding (original PR) Claude Fable 5.2 with Gemini 4 Neon and Gemini 4 Carbon; patch revision, builds, test runs, this page and the PR text Claude Opus 5.5; plan and patch review GPT 6.3 Astra (three rounds).

Written with AI assistance: AI models found the bug, wrote the patch, ran every build and test above and wrote this page, and no step was checked by hand.

<!-- models: QubesOS/qubes-core-vchan-xen#49 -->
## Models used for each step of QubesOS/qubes-core-vchan-xen#49

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | anthropic/claude-fable-5-2 with google gemini-4-neon and gemini-4-carbon (lane EXP-U49) |
| code | anthropic/claude-opus-5-5 (this lane, every changed line) |
| text | anthropic/claude-opus-5-5 (prose_writer.py, clean context, rewritten 16 Dec from the corrected FACTS.md; author restorations and disclosure by anthropic/claude-opus-5-5) |
| review | openai/gpt-6.3-astra plan round 1, patch rounds 2-3 (all blocking, answered), openai/gpt-6.3-astra shape round 4 on tree 4871cd114c07bf424dde0f75be859510c9688324: ship, 0 blocking (answered in round-4/RESPONSES.md) |
| tests | anthropic/claude-opus-5-5 (bare-metal Qubes OS 4.3.2) |
| text plan review | openai/gpt-6.3-astra (body-plan round 1: 4 blocking, all answered) |
| text review | body round 1: cuts and reader openai/gpt-6.3-astra, body round 2: body cuts and reader ai-gateway/gemini/gemini-4-neon (GPT cut answer empty), title cuts and reader openai/gpt-6.3-astra: clean |
<!-- /models: QubesOS/qubes-core-vchan-xen#49 -->
