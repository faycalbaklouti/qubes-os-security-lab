# Tracker notes from the work on QubesOS/qubes-gui-daemon#190 and #195

Things seen on the way that are not part of either fix. None has a demonstrated security impact and nobody has reported them, so they stay in the tracker and nothing is queued. Each note says how far it was checked. Source read: qubes-gui-daemon `main` at `4d8c2519ec70`. Written by Claude Opus 5.5.

## From #190 (`gui-common/double-buffer.c`)

### 1. A large queued paste makes every later message copy the whole queue

What may break: with an image queued in the double buffer and a qube that reads the vchan slowly, each later message that doesn't fit reallocates the buffer to `data_count + size + 8192` bytes and copies everything queued, so the copying grows with the square of the queue. dom0 spends CPU time copying, nothing is lost.

How far it was checked: read in the source, not measured. The PR head of #190 carried a fix (in-place compaction and geometric growth); the revision drops it because the reported crash doesn't need it. `main` behaves the same today, with a smaller limit.

Patch: none written.

### 2. `write_data(vchan, NULL, 0)` calls `memcpy()` with a NULL source

What may break: nothing in the shipped build. `wait_for_vchan_or_argfd_once()` calls `write_data(vchan, NULL, 0)` before every `poll()`, and `double_buffer_append()` then runs `memcpy(buffer + ..., NULL, 0)`. The C standard leaves that undefined even with length 0; UBSan reports it (the #196 proof ran with a suppression for it).

How far it was checked: read in the source; UBSan report seen in the #196 proof's Xvfb run.

Patch: none written; an early return for `size == 0` in `double_buffer_append()` would do it (the PR head of #190 had one).

## From #195 (`selinux/`, `rpm_spec/gui-daemon.spec.in`)

### 3. dom0 gets the SELinux subpackage although SELinux is disabled there

What happens: `Requires: (%{name}-selinux if selinux-policy)` installs `qubes-gui-daemon-selinux` in dom0, because dom0 has `selinux-policy` installed. dom0 runs with SELinux disabled, so the module has no effect there. With #195 the module installs without errors; without it every update prints the error users reported.

How far it was checked: read in the spec; the dom0 runs of #195 (official 4.3.20, `main`, revision) show the package installed in dom0.

Patch: none; whether dom0 should get the subpackage is a packaging choice for the maintainers.
