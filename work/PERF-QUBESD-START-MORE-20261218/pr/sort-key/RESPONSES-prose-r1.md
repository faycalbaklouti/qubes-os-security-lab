# PERF-QUBESD-START-MORE-sortkey-pr-body, prose round 1: answers

Critic: openai/gpt-6.3-astra (cut and reader), RESULT clean with 0 open reader points. Author: anthropic/claude-opus-5-5. Final
text: body.final.md, style-check 0 FAIL (one WARN, the one-sentence disclosure).

Cuts: all 12 taken, with these changes in the final text:
- Restored that tests pin the order, as ben-grande asked on #855 (his condition for dropping the second sort in
  admin.vm.List), in two short sentences instead of the one the reader skimmed. This is the case a reviewer would ask
  about first.
- The unit test sentence now says what test_120_remotevm_sorted_after_dom0 checks: both comparison directions, sorting
  reversed input, and the order after reloading qubes.xml (reader point 7).
- "On main, every loop" became "Every loop" (style-check T1), and the tests sentence was split (S6).
- The disclosure is in the comma form used on #1046.

Reader:
- 5, all VM classes: BaseVM and AdminVM define sort_key; QubesVM, RemoteVM and every qube class below them inherit
  BaseVM's. Policy filters keep the order: the admin.vm.List test filters out a qube between listed ones. Callers that
  rely on the order were listed in the plan before the change (admin.vm.List, qubes.xml on save, load stages 4 and 5,
  backup's default list, the system info for qrexec policy); all of them want this order. The 0.1 s after #1046: the
  import and load row with #1046 has ranges that don't overlap, 749 (725-801) and 678 (652-733).
- 6, the skimmed tests sentence: it carries ben's condition, so it stays, rewritten. The disclosure stays.
- 7, how the restarts were measured: in the spoiler. Both insertion orders: test_120 sorts reversed input and reloads
  qubes.xml, now stated.
