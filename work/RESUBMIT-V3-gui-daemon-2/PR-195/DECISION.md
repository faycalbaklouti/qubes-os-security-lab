# QubesOS/qubes-gui-daemon#195: decision

Decision: rewrite to the plain `optional { require { } }` form; the compiled module is unchanged. Kind `pr-revision`. Written by Claude Opus 5.5 in this lane, 16 Dec 2026.

## Thread state

Open, head `987b810bc7aa8b7aa70926595a5ee96979b6880c` (one commit on `main` 4d8c2519, with a `Co-authored-by: sisyphus-dev-ai` trailer), no comment, no review, no label (snapshot 2026-12-16T06:16:18Z). Nobody asked for a change, so no reply.

## What breaks

Every dom0 install or upgrade of `qubes-gui-daemon-selinux` prints `Failed to resolve typeattributeset statement at .../cil:5` and `semodule: Failed!`; the package installs but the policy module doesn't. Reported by users: QubesOS/qubes-issues#10373 (Nurmagoz, 30 Oct 2025; confirmed for 4.3.14 and 4.3.18 by two more users). The module requires `qubes_var_run_t`, which only the `qubes-misc` module of qubes-core-agent-selinux declares; that package is in qubes, not in dom0, which still gets this subpackage through `Requires: (%{name}-selinux if selinux-policy)`.

## Owner note (C1.2)

1. Owner: `selinux/qubes-gui-daemon.te` (marmarek, e585798), the five `filetrans_pattern(xserver_t, qubes_var_run_t, ...)` rules.
2. Existing idiom for this type: qubes-core-qubesdb puts its `qubes_var_run_t` rules in a plain `optional { require { type qubes_var_run_t, var_run_t; } ... }` block. This file uses a plain `require { }` block.
3. Sibling sites: none; the five rules are the only use of the type here.
4. Places changed: the top `require` block (the type goes) and the five rules (into one optional block).

C3.7: the five rules exist once on base and once on the branch; the requirement moves, it isn't copied.

## Why not keep the head

The head is correct and compiles to the same module, but it uses the `optional_policy(`/`gen_require(` macros, where this file and the qubesdb policy write the same construct in plain syntax (C2.1). The rewrite is one line shorter.

## Code provenance and proof

Every changed line was written in this lane (Claude Opus 5.5, transcript on aws2). The resulting tree, `6b441e872bebee568b240fe0330a9d90d1b922a2`, equals the tree of lane RESUBMIT-CODE-gui-daemon-w2a's commits `0f9fd4cb` and `cb31a8c2` (w2a NOTES). That lane's 15 Dec dom0 run installed `qubes-gui-daemon-selinux-4.4.0-1.gdw2a195.fc41` built from `0f9fd4cb` (w2a `evidence/container/BUILT.txt`). The module from this lane's tree decompiles to CIL sha256 `153b6ebf...`, the same as w2a's and the PR head's (Fedora 41, selinux-policy-devel 41.47, built here). So the 15 Dec run applies, and the earlier SELinux-enforcing Fedora 44 qube test of the PR head applies to the same compiled module. No new run.

## Size

`git diff --shortstat` against `main`: PR head 1 file, 13 insertions, 6 deletions; revision 1 file, 12 insertions, 6 deletions.

## Kind

`[bug:low]`: the module fails to install; SELinux is disabled in dom0, so the failure has no runtime effect there.
