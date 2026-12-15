# QubesOS/qubes-gui-daemon#195: decision

Decision: rewrite (same rules, in the form this file and the other Qubes policies use). Written by Claude Opus 5.5 (writer while Fable 5.2 is unavailable, 15 Dec rule), 2026-12-15.

## Thread state

Open, one commit (987b810b on `main` 4d8c2519), no review, no comment, no label (snapshot 2026-12-15T13:08:50Z). Nobody asked for a change, so there is no reply. The commit carries a `Co-authored-by: sisyphus-dev-ai` trailer, which the 14 Dec rules drop. Patch author by the attribution record: Claude Opus 5.5.

## What breaks

Every dom0 install or update of `qubes-gui-daemon-selinux` prints `Failed to resolve typeattributeset statement at .../qubes-gui-daemon/cil:5` and `semodule: Failed!`. Users reported it in QubesOS/qubes-issues#10373 (opened 30 Oct 2025 by Nurmagoz; confirmed by t-grm on 31 Aug and vof0687 on 5 Nov 2026, for 4.3.14 and 4.3.18; labels `P: default`, `needs diagnosis`, `C: updates`). The old proof showed it for the official 4.3.20 package and for a build of `main`.

Cause: `selinux/qubes-gui-daemon.te` requires the type `qubes_var_run_t`, which only the `qubes-misc` module of qubes-core-agent-selinux declares. That package is installed in qubes, not in dom0, but dom0 still gets `qubes-gui-daemon-selinux` through `Requires: (%{name}-selinux if selinux-policy)`. `semodule` then rejects the whole module.

## Owner note (C1.2)

1. Owner: `selinux/qubes-gui-daemon.te` (Marek, e585798, 14 Jun 2024), the five `filetrans_pattern(xserver_t, qubes_var_run_t, ...)` rules.
2. Existing idiom for exactly this type: qubes-core-qubesdb puts its `qubes_var_run_t` rules in a plain `optional { require { type qubes_var_run_t, var_run_t; } ... }` block (selinux/qubes-core-qubesdb.te, lines 15-25). qubes-gui-agent-linux uses a plain `optional { ... }` block too. This file uses a plain `require { ... }` block. No Qubes policy combines `optional_policy(` with `gen_require(`; qubes-core-qrexec uses `optional_policy(` only around interface calls.
3. Sibling call sites: none; the five rules are the only use of the type here.
4. Places this patch will change: the top `require` block (drop the type) and the five rules (into one optional block).

## Why not keep the PR head

The head is correct: it puts the five rules in `optional_policy(` with `gen_require(`, which compiles to the same policy. But it isn't what I would write for this file: Marek's file and the qubesdb policy write the same construct in plain syntax, and C2.1 asks for the nearest idiom. The rewrite keeps the change the same size and the rules the same; the compiled module will be compared with the head's to show that.

## Size and duplication

- `git diff --shortstat origin/main`: head 1 file, 13 insertions, 6 deletions; revision recorded after the code is written (expected about the same).
- C3.7: the five `filetrans_pattern` lines exist once on base and once on head; the `qubes_var_run_t` requirement moves, it isn't copied.

## Must keep working (C1.5)

In a qube or GUI domain with `qubes-misc` (SELinux enforcing): the module loads and the five `xserver_t` type transitions are present, as on `main`. In dom0 (SELinux disabled): the module installs. Packaging is unchanged.

## Verification plan

Build the RPMs as shipped. Compile the module from the PR head and from the revision and compare (CIL and `sesearch`, with and without `qubes-misc` in a Fedora container's policy store). Install `qubes-gui-daemon-selinux` in a bare-metal dom0 with `rpm -Uvh` so `%post` runs: official 4.3.20 and `main` fail, the revision installs, `main` again fails. Restore stock, `rpm -V` clean.

## Under the 14 Dec stop

Non-security fix ([bug:low]) for a problem users reported. Whether the revision is pushed now is the judge's call; the queue item says so.
