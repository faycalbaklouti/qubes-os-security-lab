# PR 487: held after shape round 3 (council cap)

QubesOS/qubes-manager#487 is closed (marmarta, 2026-12-15T16:11:43Z). The prepared revision (branch v3/487: 474909b fix,
e9e7703 tests, tree a481f96a7f493540c30caf3dbbaa5793d93f6101) keeps the PR's code and rewrites its comment, docstring and
commit message. Its CI passes (422 then 424 passed, 1 skipped; pylint 10.00/10; both new tests fail with the fix commit
reverted), and its code compiles to the same code objects as the PR head 54f38f00.

The shape review blocked it in rounds 2 and 3 (GPT 6.3 Astra, "Hold this tree"): keeping the raw port id lets a device
that replaces another at the same port inherit the old device's no-strict-reset choice when the user adds it in Qube
Settings. Live evidence of that case: RESUBMIT-CODE-manager-w2 live/2a-pr-head.log (15 Dec). The reviewer agrees that no
deletion fixes it; councils stop after round 3, so no queue item is written.

## Options for the orchestrator

1. Accept the limitation and grant one more round (GRANT-ROUND-4 in /srv/lanes/council/RESUBMIT-V3-manager-PR-487/) with
   the argument in round-2/RESPONSES.md: Qube Settings creates per-port assignments, and qubesd applies their options to
   whatever device is at the port; the case needs a per-device assignment made with qvm-device whose device is gone; the
   dialog shows the inherited choice before Apply.
2. A new implementation lane for a per-device record that avoids the two failures lane RESUBMIT-CODE-manager-w2 hit
   (ProtocolError at window open for a device-only assignment matching several devices; label collisions in the dialog).
3. Leave #487 closed (the maintainer closed it and asked for a rewrite by a person).

Nothing was pushed or queued for #487.

## Round 4 (granted, 2026-12-16)

The orchestrator chose option 1 (GRANT-ROUND-4). Round 4 ran on the same tree a481f96a with the round-2 argument in the
round-3 RESPONSES.md. GPT 6.3 Astra again said shrink, "Hold this tree": the dialog asks "Which PCI devices should use
the "no strict reset" option?" (`ui/devicelist.ui:20`), so naming the limitation in the text doesn't keep the
per-device choice. It agrees again that no deletion fixes it. As the grant said, #487 stays held (option 3). No body was
written and nothing was queued or pushed. A fix needs the per-device record of option 2 in a new implementation lane.
Records: /srv/lanes/council/RESUBMIT-V3-manager-PR-487/round-4/ (RESPONSES.md answers the point).
