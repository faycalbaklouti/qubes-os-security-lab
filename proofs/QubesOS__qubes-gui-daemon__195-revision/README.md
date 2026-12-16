# qubes-gui-daemon#195, revision: the SELinux module in dom0

PR: https://github.com/QubesOS/qubes-gui-daemon/pull/195. The revision is one commit on `main` 4d8c2519 in `selinux/qubes-gui-daemon.te`, 12 insertions and 6 deletions. Its tree is `6b441e872bebee568b240fe0330a9d90d1b922a2`.

Installing or upgrading `qubes-gui-daemon-selinux` in dom0 prints `Failed to resolve typeattributeset statement` and `semodule: Failed!`, and the policy module doesn't get into the store. With the revision the module installs. Where `qubes-misc` is loaded, the resulting policy is the same as with `main`.

## Result

| dom0 `rpm -Uvh` of `qubes-gui-daemon-selinux` | install output | module in the store |
|---|---|---|
| official 4.3.20 | `Failed to resolve typeattributeset statement`, `semodule:  Failed!` | no |
| built from `main` (4d8c2519) | the same | no |
| built from this tree | no error | yes |
| built from `main` again, after removing the module | the same error | no |

With the revision's packages installed, a text copied in one throwaway qube arrived in another (Ctrl+Shift+C, Ctrl+Shift+V), and the target's qubes-guid kept running.

## The same policy

The revision puts the five rules in a plain `optional { require { } }` block. The PR's earlier head (987b810b) used the `optional_policy` and `gen_require` macros instead. Both compile to the same module: the CIL that `/usr/libexec/selinux/hll/pp` prints from either `.pp` has SHA-256 `153b6ebf89a64b6f...` (Fedora 41, selinux-policy-devel 41.47; checked again on 16 Dec for this tree). So the earlier test of that head in an SELinux-enforcing Fedora 44 qube applies to the revision too ([earlier proof](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c2ab57bd89461159d7f2d9ecc1aad4f1a0e2312e/proofs/QubesOS__qubes-gui-daemon__195/README.md)). That test showed the rules are present, not that they take effect: the file got the label `qubes_var_run_t` with either module and without one.

In a Fedora 41 policy store with `qubes-misc`, the binary policy is identical with the module from `main` and with the module from the revision, and `sesearch` shows the same five type transitions for `xserver_t`. Without `qubes-misc`, as in dom0, the module from `main` fails to load and the module from the revision loads.

## Which build ran

The dom0 packages (labelled `rev195` in the trace) were built on 15 Dec from a commit with this tree; the commit message changed afterwards, the tree didn't.

## How it was run

1. The dom0 RPMs were built from `rpm_spec/gui-daemon.spec.in` in a Fedora 41 container with the Qubes R4.3 repositories, from `main` 4d8c2519 and from this tree.
2. Each SELinux package was installed in dom0 with `rpm -Uvh`, so that its install script runs semodule. `%post` ignores semodule's result, so after each install `semodule -l` showed whether the module is in the store.
3. `%post` installs the module at priority 200. So before `main` went in again, `semodule -X 200 -r qubes-gui-daemon` removed it.
4. With the revision's packages installed, a text was copied between two throwaway qubes.
5. At the end the official 4.3.20 RPMs went back (the header hashes match), and `rpm -V` was clean. The store held no `qubes-gui-daemon` module, as at the start.
6. The policy comparison ran in a throwaway Fedora 41 container with `selinux-policy-targeted` 41.47. The warning `rename ... Invalid cross-device link` in its output comes from the container's file system.

The full console output is in [traces.md](traces.md).

## Environment

Qubes OS 4.3.2 in a KVM virtual machine, with Xen 4.19.6 and the dom0 kernel `6.18.64-1.qubes.fc41`. SELinux is disabled in dom0, as shipped. The other dom0 packages were not re-checked against `current` and `security-testing` for this run.

## Not covered

A full running GUI domain such as sys-gui.

Written with AI assistance: AI agents ran these tests and wrote this page, with nothing checked by hand.

<!-- models: QubesOS/qubes-gui-daemon#195 -->
## Models used for each step of QubesOS/qubes-gui-daemon#195

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | none (problem reported by users: QubesOS/qubes-issues#10373) |
| verification | Claude Opus 5.5: dom0 install run in a nested lab and Fedora 41 policy comparison of 15 Dec for this tree (lane RESUBMIT-CODE-gui-daemon-w2a, Claude Opus 5.5 by its notes; transcript not on aws2); bare-metal run of 12 Dec for the old head (lane L2-e2e-gui); CIL identity of this lane's tree, 16 Dec (this lane) |
| code | Claude Opus 5.5 (this lane, RESUBMIT-V3-gui-daemon-2; every changed line written in this session with the edit tool; transcript /srv/lanes/RESUBMIT-V3-gui-daemon-2/out.jsonl on aws2); the old head's code: Claude Opus 5.5 (attribution, transcript match), same compiled module |
| review | GPT 6.3 Astra (actual model gpt-6.3-astra): this lane's plan, patch and shape rounds 1-3 (COUNCIL/RESUBMIT-V3-gui-daemon-2-PR-195), Gemini 4 Neon: lane w2a's plan critique of 15 Dec (by its notes), Claude Opus 5.5: judge JQ3-L2a, 12 Dec (old head) |
| text | Claude Opus 5.5 (prose_writer.py, clean context, from FACTS.md, the final diff and three merged maintainer PR bodies); cuts and reader test by GPT 6.3 Astra (COUNCIL/RESUBMIT-V3-gui-daemon-2-PR-195-body round 1); the disclosure sentence and the edits listed in that round's RESPONSES.md by Claude Opus 5.5 (this lane); the old body (Claude Opus 5.5 and Claude Fable 5.2, attribution) is replaced |
| kind judgement | [bug:low] from the orchestrator's brief (16 Dec); this lane's plan critic (GPT 6.3 Astra) agreed |
<!-- /models: QubesOS/qubes-gui-daemon#195 -->
