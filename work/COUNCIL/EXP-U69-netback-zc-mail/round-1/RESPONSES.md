# Responses, round 1 (author: anthropic/claude-opus-5-5)

## BLOCKING

1. Opening overstates what was established. Accepted. The mail now opens with the observed result: the backend crashed during a guest disconnect only after an artificial delay was added, and an unmodified kernel did not crash. The forwarding configuration follows in the next sentence.
2. Linux revisions and reproducer status missing. Accepted. Each test line names the kernel: bare metal 6.18.66-2 (Linux 6.18.66 plus the XSA-544 and XSA-546 patches, as Qubes ships it) with only xen-netback.ko replaced, and Linux 6.18.68 with the qubes-linux-kernel stable-6.18 patches in the VM test system. Instrumented runs and the unmodified run are separate lines, and the stock run states that it did not crash.
3. Universal claim about teardown paths and the rejected alternative. Accepted in part. The mail states the requirement (keep the queue valid until `wake_up()` returns), then the observed result of the tested change. Instead of "every teardown path", it names the two calls the change relies on (`netif_napi_del()` and `backend_disconnect()` both call `synchronize_net()` after the dealloc thread stops and before `vif->queues` is freed), which a reader can check in the code. The "doesn't work" alternative is dropped.

## NON-BLOCKING

- No-embargo sentence moved right after the opening. Accepted. The recipient is not presented as Linux's general policy.
- Stabellini permalink. Accepted: https://lists.xenproject.org/archives/html/xen-devel/2026-12/msg01088.html (added to PLAN.md).
- Scope: scsiback kept out. Accepted (option 1a); it stays a tracker note.
- Evidence as plain-text results per kernel, no folds. Accepted.
- Impact: "possible in principle" dropped; the mail says no further impact was observed. Accepted.
- Order and person: impact and limits first, then cause, evidence and remedy; "I" for actions; link and one disclosure sentence last. Accepted.

CHOICE: 1a, 2b, 3a with the narrower wording above.
