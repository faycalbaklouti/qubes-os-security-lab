# QubesOS/qubes-core-vchan-xen#49 (head 50573168)

Verdict: needs changes

The first line is clear: libvchan opens privcmd in qubes only to check that the peer is alive, which blocks #9717. The kernel-side caveat (no upstream kernel has the ioctl yet) is stated twice, which is fine. Problems:
1. A material result from the proof README is missing. Qube v49-4 ran the PR with restricted privcmd on a kernel without the ioctl. It boots, but a caller into a killed peer is still waiting at 60 s (the documented ring-flag-only fallback). The README says "that combination should not be shipped". A maintainer weighing the lazy fallback needs this, and right now it's only inside a fold.
2. Six qube configurations are hard to follow in prose. The README's small table answers "what was tested" at a glance; a trimmed copy should be visible.
3. README untested scope is missing: the dom0 side and stubdomains were not run live (only the `-DCONFIG_STUBDOM` compile is mentioned).
4. "happy to rebase" is a helpdesk phrase.
5. The test-script fold and the CI fold won't get opened. The kernel-patch fold stays, because it shows the ioctl ABI the PR assumes, and that's something a reviewer will want to check.

## Edits

replace: `Note: small overlap with #48 in `vchan/io.c` and `libvchan_private.h`; happy to rebase.`
with: `This has a small overlap with #48 in `vchan/io.c` and `libvchan_private.h`; I can rebase.`

replace: `On the stock kernel with `xen_privcmd.unrestricted` nothing changes. Commands and raw log:`
with: `On the stock kernel with `xen_privcmd.unrestricted` nothing changes. With restricted privcmd but no ioctl in the kernel, a qube with this change boots, but a caller into a killed peer is still waiting at 60 s (the ring-flags-only fallback), so that combination should not ship. The dom0 side and stubdomains were not run live. Commands and raw log:`

add visible lines after `Commands and raw log: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/56ad82e8c46490a802a4be41d0fa69531eb47aa0/proofs/QubesOS__qubes-core-vchan-xen__49/README.md`:
```
| libvchan | Kernel | privcmd | Boots | privcmd fds in agents | Caller after peer is killed |
|---|---|---|---|---|---|
| stock | stock | unrestricted (today) | yes | yes | exits after 10 s |
| stock | with ioctl | restricted | no (`qubes-sysinit` hangs) | n/a | n/a |
| this PR | with ioctl | restricted | yes | none | exits after 10 s |
| this PR | stock (no ioctl) | restricted | yes | yes, opened lazily | still waiting at 60 s |
| this PR | stock (no ioctl) | unrestricted | yes | yes | exits after 10 s |
| this PR | with ioctl | unrestricted | yes | none | exits after 11 s |
```

remove fold: `Test script (dom0)`

remove fold: `Unit tests / CI on the PR head (GitHub checks)`

Kept unchanged: the `[low priority]` title, `Related to QubesOS/qubes-issues#9717`, the build/harness line, the kernel-patch, before, after and fallback folds, and `Written with AI assistance.` as the last line.
