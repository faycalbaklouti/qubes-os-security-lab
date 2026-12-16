# Responses, council RESUBMIT-V3-gui-daemon-2-PR-195, round 1 (plan)

Author: Claude Opus 5.5 (this lane's writer). Critic: GPT 6.3 Astra, verdict blocks submission (3 blocking points).

`git diff --shortstat origin/main` before and after this round: 1 file changed, 12 insertions(+), 6 deletions(-), unchanged (tree 6b441e87; only the commit message changed).

## Blocking

| # | Point | Outcome |
|---|---|---|
| 1 | The tested revision isn't identified precisely | Accepted, fixed in DECISION.md and FACTS.md. The 15 Dec dom0 run installed `qubes-gui-daemon-selinux-4.4.0-1.gdw2a195.fc41` (sha256 af9aebf9...), built from w2a's commit `0f9fd4cb` on `main` 4d8c2519 (w2a `evidence/container/BUILT.txt`, `sha256-gdw2a195.txt`). w2a's NOTES give that commit's tree as `6b441e87`, the same tree as w2a's final `cb31a8c2` and as this lane's commit (`git rev-parse HEAD^{tree}` = `6b441e872bebee568b240fe0330a9d90d1b922a2`). The module from this lane's tree decompiles to the same CIL as w2a's and the PR head's (sha256 153b6ebf..., built here in Fedora 41 with selinux-policy-devel 41.47). The proof folder is published as `proofs/QubesOS__qubes-gui-daemon__195-revision/` (PROOF_URL until the permalink exists). The Fedora 44 enforcing-qube result is labelled as an earlier test of the PR head (option A), valid for the same compiled module, and it is described as showing that the rules are present, not that a transition fired. |
| 2 | Testing fold layout, regression and proof link | Accepted. The bold Testing spoiler has the dom0 install results with the module-store check after each install (RPM success alone proves nothing, as the critic says: `%post` ignores semodule's exit), the revert arm, the text copy between two qubes with the revision installed, the Fedora 41 policy identity, untested sys-gui and the proof link; then plain folds with the decisive lines. |
| 3 | Disclosure | Accepted: `Fixes QubesOS/qubes-issues#10373`, then the one-sentence `Written with AI assistance: ...` last; models per step on the proof page. |

## Non-blocking

| # | Point | Outcome |
|---|---|---|
| 1 | Keep B's single optional block | Agreed, no change. |
| 2 | "spec change in three packaging formats" misstates C3.3 | Accepted in PLAN.md: "Dropping the RPM dependency changes which systems receive the policy." |
| 3 | "No Qubes policy combines ..." is an unneeded global claim | Accepted: FACTS.md cites only this file's plain `require` block and qubes-core-qubesdb's plain `optional` block. |
| 4 | One fix commit, no invented test fixture | Agreed, no change. |
| 5 | Commit message: distinguish package from module installation | Accepted, the commit message now says "The package installs, but semodule doesn't install the policy module" and splits the type sentence (style-check: 0 failures; the one WARN is the `selinux:` prefix, kept because it names the changed directory and is the PR's title). |
| 6 | Wording: "interface qube", "the module built from main", "installation results in dom0" | Accepted for FACTS.md, except "interface qube": the Qubes documentation calls sys-gui a "GUI domain", so FACTS.md says "a GUI domain such as sys-gui". |
| 7 | Replace "cosmetic in practice" | Accepted: "The module fails to install. SELinux is disabled in dom0, so the failure has no runtime effect there." Title and `[bug:low]` unchanged. |
