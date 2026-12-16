# Plan: QubesOS/qubes-gui-daemon#195 (SELinux module in dom0), rework of 16 Dec 2026

Author: Claude Opus 5.5 (this lane's writer while Fable 5.2 is constrained).

## Problem

Every dom0 install or update of `qubes-gui-daemon-selinux` prints `Failed to resolve typeattributeset statement ... cil:5` and `semodule: Failed!`, and the module isn't installed (QubesOS/qubes-issues#10373, reported by Nurmagoz on 30 Oct 2025, confirmed by two more users for 4.3.14 and 4.3.18). The module requires `qubes_var_run_t`, which only the `qubes-misc` module of qubes-core-agent-selinux declares; that package is in qubes, not dom0, but dom0 gets this subpackage through `Requires: (qubes-gui-daemon-selinux if selinux-policy)`.

## Options

- A. Keep the head (987b810b): the five `filetrans_pattern` rules in `optional_policy(` with `gen_require(`. Correct, 13+ 6-.
- B. The same rules in a plain `optional { require { type qubes_var_run_t; } ... }` block. 12+ 6-. Same compiled module (CIL sha256 153b6ebf for both).
- C. Drop the `Requires:` for dom0 in the spec. That changes packaging for every host, and the module is still wanted in a GUI domain with SELinux.

## Trade-offs

- A and B are the same policy; they differ only in syntax.
- C changes who gets the package and needs a spec change in three packaging formats (C3.3).

## What the maintainers would prefer

B. This file (marmarek, e585798) uses the plain `require { }` syntax, and qubes-core-qubesdb wraps its rules for the same type in a plain `optional { require { type qubes_var_run_t, var_run_t; } ... }` block (`selinux/qubes-core-qubesdb.te`). No Qubes policy combines `optional_policy(` with `gen_require(`. C2.1: copy the nearest idiom.

## Tests and commits

No test harness for policy, so no test commit. One commit, built as RPMs with -Werror (0 warnings, this lane). The tree equals the revision tested on 15 Dec (6b441e87): in a Qubes OS 4.3.2 dom0, `rpm -Uvh` of the official 4.3.20 and of `main` prints the error and leaves the module out; the revision installs it; `main` again fails; a text copy between two qubes worked with the revision installed. In a Fedora 41 store with `qubes-misc`, the binary policy is identical with `main`'s module and the revision's. The earlier test of the head in an SELinux-enforcing Fedora 44 qube (same CIL) applies too. No new run.

## Text

- First: the install error users see and that the module isn't installed.
- Visible: cause (type only declared in a qube package) and fix (optional block, as qubesdb does), and that dom0 runs with SELinux disabled, so the module has no runtime effect there.
- Bold Testing fold: dom0 install arms, policy identity with `qubes-misc`, untested sys-gui; trace fold with the four install outputs.
- `Fixes QubesOS/qubes-issues#10373`. Kind `[bug:low]` (orchestrator): the error is cosmetic in practice, nothing stops working. Title unchanged.

## Choice

B, after round 1 (GPT 6.3 Astra, choice B). Tree 6b441e87; record fixes in DECISION.md and FACTS.md.
