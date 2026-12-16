# Responses, RESUBMIT-V3-core-admin-4-PR-1022 round 2 (shape)

Author: Claude Opus 5.5 (lane RESUBMIT-V3-core-admin-4). Critic: GPT 6.3 Astra. Verdict: ship, no blocking point. Tree judged: 6b71803cc50846e4bc8a4bcf3a1f23b06a2c0265. Diff before and after this round: 2 files changed, 13 insertions(+), 1 deletion(-) (unchanged).

## NON-BLOCKING

1. Smallest fix: agreed.
2. Ownership: agreed; vm_handler is used by both global and single-qube subscriptions.
3. Helpers and fixtures: agreed.
4. No deletions; test_278 kept.
5. Public behaviour: admin.Events subscribers no longer get any features-request event, including the ones qubes.NotifyTools fires. Checked: no code in qubes-core-admin-client, qubes-desktop-linux-manager, qubes-manager or qubes-gui-daemon (audited clones on the lab host, 16 Dec) listens for features-request outside tests. FACTS.md names this as the one visible change for subscribers.
