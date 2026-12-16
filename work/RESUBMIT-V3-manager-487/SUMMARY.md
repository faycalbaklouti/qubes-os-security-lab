# RESUBMIT-V3-manager-487: held after the granted shape round 4

16 Dec 2026, lane RESUBMIT-V3-manager-487 (Claude Fable 5.1). The rewrite of QubesOS/qubes-manager#487 is on tree
03259baa8a04fe0b58290c3e47a224298d271055 (branch `v3/487`, fix 7ba0767, tests 836542f). Nothing was pushed, posted or
queued. The judge items stay in `out/queue-ready/`.

## Round 4 (shape, GPT 6.3 Astra, granted by the orchestrator): shrink, 2 blocking points, both valid

1. The reader marks a row when any matching assignment has `no-strict-reset`. Apply rewrites only the first
   matching assignment (`settings.py:1667-1671`). With a port-wide assignment without the option and a
   device-specific one with it, clearing the row leaves the option in place.
2. The removal pass reads the assignments again after the additions (`settings.py:1683-1685`). It unassigns the
   port-wide assignment it just created when a missing device's row at an empty port is added back in the same
   window, and Apply reports success with nothing stored.

Answers and the fix described in words: `/srv/lanes/council/RESUBMIT-V3-manager-487/round-4/RESPONSES.md`.
(1) Rewrite every matching assignment whose option differs, one pair per assignment. (2) Iterate the removal pass
over `old_devs`. Each gets a test with a failing mutant.

## To continue (orchestrator)

The code was not changed after round 4, as the resume note asked. It needs a new implementation lane (Claude), CI,
arms and a live re-run on the new tree. Then a round-5 shape grant. Then body.md, reply.txt and the proof README are
written again from the new diff before the two items are queued. The other choice is to leave #487 closed.
