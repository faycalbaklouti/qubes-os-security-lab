# Facts for QubesOS/qubes-issues#11396 (placement: V visible, F fold, P proof or PR only, X drop)

Title changes: `[bug:mid]` -> `[sec:mid]`. SEC-KIND-XFAM/final/QubesOS-qubes-issues-11396.json has verdict "confirmed [sec:mid]" (cross-family check, 14 Dec). Its retitle and the matching one of the fix PR QubesOS/qubes-app-linux-split-ssh#3 are held (JUDGE-QUEUE/held/SEC-KIND-XFAM-QubesOS-qubes-issues-11396.md) only because the linked proof README says "Not a qube-isolation break: the client is already allowed by policy to use the agent." This lane prepares that README fix (proof-for-publish/tracker-fix, DIFF.txt), and the body links PROOF_URL.
Labels: C: other, P: default, needs diagnosis, pr submitted, affects-4.3. One comment, DemiMarie 14 Dec: "I think this is both an SELinux labeling but and an error-handling bug." (no quote of the body). On PR #3 she asked: "Can you treat “file exists but cannot be read” as an error?" (a PR matter).

Security grounds:
1. V Attacker and control: a compromised client qube that the policy lets use a split-ssh agent.
2. V Boundary: it signs with keys held in another qube, the vault, without the restrictions the user set for them there: no confirmation prompt (`-c`), no host limit (`-h`), no lifetime (`-t`).
3. V Precondition: qubes-split-ssh installed (not by default), a Fedora-based vault (SELinux enforcing), keys with `.ssh-add-option` files, loaded by the agent service (at every vault boot when the agent starts automatically, as the `split_ssh` Ansible role and `split-ssh enroll` set it up).
4. V Shown: bare-metal Qubes OS 4.3.2, qubes-split-ssh 1.1.0: after a vault boot a client qube signed with all three restricted keys; the `-t 30` key signed 47 s after the service started (proof README Results table; fold: service active since 10:52:25, client signing at 10:53:12).
5. V Why the user doesn't notice: `split-ssh list` looks the same.
6. V Mechanism, one sentence: SELinux denies the script's read test on the option file, and the script then loads the key without its options instead of stopping (matches DemiMarie's "error-handling bug"). `split-ssh reload` applies the options until the service starts again.
7. V Steps, Expected, Actual: as now (the six lines were run as written in a fresh vault; proof Results second table).
8. V Debian templates have no SELinux, so they shouldn't be affected; checked only in a Debian 13 container.
9. V Fix pointer: PR #3; proof README link (PROOF_URL, the corrected page).
10. F One fold: the client qube's view after a vault boot, then after `split-ssh reload work` (the security observation).
11. P The run of the six steps as written (its decisive lines are in Actual), SELinux contexts in detail (`lib_t`, `init_t`, `unconfined_service_t`), the Ansible and enroll boot hooks: PR #3 and the proof.
12. X "This doesn't let a qube reach an agent the policy denies ... What it loses are the restrictions" (now in the grounds as the boundary), the cleft, the second fold.

Model line: attribution.json says finding unknown, verification Claude Opus 5.5, review unknown, text Claude Opus 5.5 (original by the K4 session); SEC-KIND-XFAM (Claude Opus 5.5) did the kind verification. New body and title: Claude Opus 5.5.
