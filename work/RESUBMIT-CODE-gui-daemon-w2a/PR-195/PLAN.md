# Plan: revision of QubesOS/qubes-gui-daemon#195 (author: Claude Opus 5.5)

## Problem

Every dom0 install or update of `qubes-gui-daemon-selinux` fails with `Failed to resolve typeattributeset statement` and `semodule: Failed!` (QubesOS/qubes-issues#10373, three users). The module requires `qubes_var_run_t`, which only qubes-core-agent-selinux declares, and dom0 doesn't have that package.

## Current PR head (987b810b, 13+/6-)

Moves the five `filetrans_pattern` rules into `optional_policy(\` gen_require(\` type qubes_var_run_t; ') ... ')` and drops the type from the top `require` block. Correct, tested live (dom0 install, enforcing qube).

## Options

A. Keep the head (new commit, same tree). The refpolicy macros compile to the same policy, but no Qubes policy writes a type requirement this way; this file and the qubesdb policy use plain syntax.

B. Same rules in plain syntax, as qubes-core-qubesdb does for the same type (selinux/qubes-core-qubesdb.te:15-25):

        optional {
            require {
                type qubes_var_run_t;
            }
            filetrans_pattern(xserver_t, qubes_var_run_t, qubes_gui_shmid_t, file, "shm.id.0")
            ... (shm.id.1 to shm.id.4 unchanged)
        }

   with one comment line saying the type comes from qubes-core-agent-selinux, which dom0 doesn't have. Same size as A.

C. Packaging: require the subpackage only where qubes-core-agent-selinux is installed. Doesn't repair dom0s that already have the package (each update fails again) and leaves a module that can't load anywhere without that package.

D. Withdraw: no. Users reported it, and the fix is small.

## Choice and evidence

B. Marek's file writes `require {` in plain syntax (e585798); the qubesdb policy, merged in the same project, solves the same missing type with a plain `optional { require { } }` block; qubes-gui-agent-linux, the sibling repository, uses a plain `optional { }` block. C2.1 asks for the nearest idiom. If the critics hold that A is as idiomatic, A is the fallback (same rules; only the commit changes).

## Code and message

One commit on `main` (4d8c2519), author faycalbaklouti, no trailer. Subject unchanged (`selinux: make the qubes_var_run_t rules optional`), so the PR title stays. The body keeps the head's explanation (what fails in dom0, why, what the change does, that the policy is unchanged where `qubes-misc` is present) and ends `Fixes QubesOS/qubes-issues#10373`.

## Tests and proof

1. Build the RPMs from the revision in a Fedora 41 container (Qubes R4.3 repositories), as shipped.
2. Compile the module from the PR head and from the revision; compare the CIL; load both into a Fedora policy store with and without `qubes-misc`; `sesearch` the five `xserver_t` type transitions.
3. Bare-metal Qubes OS 4.3.2 dom0, under the lock: `rpm -Uvh` of `qubes-gui-daemon-selinux` from 4.3.20 (fails), `main` (fails), the revision (installs, module listed), `main` again (fails); stock restored, `rpm -V` clean.

## Left out

Nothing else in the policy changes. Whether dom0 should get the subpackage at all is a packaging question for the maintainers, not part of this fix.
