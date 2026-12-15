# GX lanes: end-to-end tests of six Linux Xen-driver bug fixes (shared notes)

These are ordinary bug-fix patches for Linux Xen drivers that we plan to send upstream as RFC patches. Before
sending, each fix must be shown to work on a real Xen system (Qubes OS 4.3.2 on bare metal): the reported failure
happens with the unpatched kernel, does not happen with the patched kernel, and normal use is unchanged.
Read `/tmp/opencode/completion-20261212/BRIEF.md` first (host rules, perf2bm lock, hygiene).

Inputs on AWS (`ssh -o BatchMode=yes -o ControlMaster=no -o ControlPath=none aws`):
- Patch kits: `/srv/qubes-lab/runs/completion-20261212/G-linux-rfc/kits/` (series dirs `xen-blkfront`, `xen-blkback`,
  `xen-netfront`, `xen-netback`, `xen`), with `SUMMARY.md`, `verdicts.json`, `harness/`.
- Reviewer's required text changes and per-patch test plans (`e2e_plan`):
  `/srv/qubes-lab/runs/completion-20261212/G-review-carbon/verdicts.json` and `SUMMARY.md`.
- Base: torvalds/linux `c7e6e95444f8`. A local reference repo is `/srv/qubes-lab/tcb/linux-6.18`
  (`git clone --reference` it); do not use other lanes' trees, they get deleted.

Kernels (built once by lane GX-build, used by every lane): `/srv/qubes-lab/runs/completion-20261212/GX-kernels/`
- `stock/` = base, `patched/` = base + the six patches below; both from the same config; `USAGE.md` says how they are
  installed on the test host and how a qube is pointed at them; the file `READY` exists when both are usable.
- Test lanes: prepare scripts/test modules while waiting for `READY`; build test modules against
  `GX-kernels/<variant>/build` (headers + `Module.symvers` are kept there).

The six patches after the reviewer's changes (one-line summaries; the kits have the exact descriptions):
| Series | Patch | Fix |
|---|---|---|
| xen-blkfront | 1/2 | state-machine fix for a backend that goes Closing -> Connected (Fixes: `c31ecf6c126d`) |
| xen-blkfront | 2/2 | do not reconnect a device that is in the error state |
| xen-blkback | 1/1 | frontend reaching Connected without ring details |
| xen-netfront | 1/1 | read each RX response from the shared ring once (was 1/2; 2/2 dropped) |
| xen-netback | 1/1 | check the control ring's request producer index |
| xen (split) | 1/1 x86/xen | `alloc_discontig_frames` frees with the wrong order |
| xen (split) | 1/1 gntalloc | `add_grefs` error path does not undo the count |
(`xen` 3/3 pciback is on HOLD; `xen-blkfront` 3/3, `xen-blkback` 2/2, `xen-netfront` 2/2 are dropped.)

Test host: bare-metal Qubes OS 4.3.2 `perf2bm` (`timeout <s> ssh -o BatchMode=yes perf2bm '<cmd>'`, root in dom0,
Xen 4.19.6; templates `fedora-44-xfce`, `default-dvm`; no internet for qubes; copy files over from AWS through the
local machine or `scp -3`). Only throwaway qubes named `e2e-gx-*`; never use dom0 as a test backend or frontend;
never load test modules in dom0. Hold `flock /root/e2e/LOCK` only for dom0-global steps (installing a kernel dir),
not for the whole run. Other lanes share the host: keep qubes small, shut them down when idle, remove them at the
end, and verify `qvm-ls` and `ls /var/lib/qubes/vm-kernels` are back to what they were.

Faults that a peer domain would cause (a backend writing out-of-range ring indices or xenstore states) are reproduced
with a small test kernel module or `xenstore-write` inside the throwaway peer qube, as each `e2e_plan` says. Say so
plainly in the proof ("the backend side was simulated with a test module that ...").

Proof per patch: `/srv/qubes-lab/runs/completion-20261212/<lane>/proof/<series>-<n>/README.md` (kernel SHAs and
config, how the kernels were booted, exact commands, a before/after table with the dmesg/console excerpts, normal-use
regression results, what was not covered) plus raw logs (`/var/log/xen/console/guest-<qube>.log`, dmesg, scripts).
Update each kit's patch text as the reviewer requires (Fixes tags, splitting, Cc lists, the note below `---` saying
there is no Signed-off-by because the author is anonymous and the patch was written with AI assistance) and add a
short testing note below `---` with `<PROOF_URL>` as the placeholder link. Write the updated kits to
`<lane>/kits/<series>/`. Verdict per patch (READY or HOLD with the exact reason) in `<lane>/verdicts.json` and
`<lane>/SUMMARY.md`. Never send mail, never post anything.
