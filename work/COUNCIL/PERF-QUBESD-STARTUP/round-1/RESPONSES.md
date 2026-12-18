# Round 1 (plan) responses, PERF-QUBESD-STARTUP (author Claude Opus 5.5)

Critic: openai/gpt-6.3-astra (actual gpt-6.3-astra), 2 blocking, 8 non-blocking points.

## Blocking
1. A assumes UUID uniqueness that `add()` doesn't enforce. ACCEPTED. `add()` rejects duplicate qids and names only,
   and `qubes.tests.init.TestVM` shares one class-level UUID, so a UUID or object lookup that scans in insertion order
   could return another qube than the sorted scan does. The fix is narrowed to the name scan of `__getitem__` and to
   `__contains__`: names are unique (checked in `add()`), and `any()` gives the same answer in any order. The UUID and
   object path stays as on main. Cost of the narrowing: at 116 qubes about 106 of the 924 sorting lookups come from
   `get_vms_connected_to()` (object keys) and keep sorting; the default_guivm/default_audiovm lambdas (691) and
   VMProperty sets (121) are name lookups.
2. Nested timings can't carry a speed-up claim. ACCEPTED. Added a bare-metal A/B: on a KSM-free bare-metal Qubes OS
   4.3.2 dom0 (perf3bm), the in-process load of the same qubes.xml copies (116 and 316 qubes, from the lab) in
   offline mode, stock tree vs fix tree on PYTHONPATH, interleaved, run counts and ranges. This touches nothing on
   the shared host (no package swap, no qubesd restart). The R4.4 nested lab keeps the installed-RPM restart runs,
   labelled as nested; the deterministic call counts go beside both.

## Non-blocking
1. Scope and size: ACCEPTED, two sites now (name scan, `__contains__`); integer lookup, iteration, comparison methods
   and property defaults unchanged.
2. B: ACCEPTED, dropped from this PR whatever the 316-qube profile shows.
3. C: ACCEPTED, no index.
4. D: ACCEPTED, separate; the reply says "the 20 scans suggest a possible saving of about 110 ms on this
   installation" and doesn't report it as a measured speed-up.
5. E: ACCEPTED, the reply separates the attachment scans from the collection sorting and calls the follow-up
   prepared, not upstream; linked once it is posted.
6. Regression coverage: ACCEPTED. Tests move to TC_30_VMCollection and its two qubes; the TC_90_Qubes tests are
   dropped (iteration is not changed any more). The baseline test adds the two-qube cases the existing tests miss
   (reverse insertion order, name lookup of each, `in` by qid, name and object for both, misses). The test that needs
   the fix uses a raising comparator with both qubes and only exercises the changed paths (name lookup, `in`).
7. Test sequence and proof: ACCEPTED (three arms recorded; baseline failures listed by name; stop, start and the first
   client request reported separately, as restart.py already does).
8. Profile attribution: ACCEPTED. 1,489 comes from the in-process load run, 1,494 from the qubesd profile (which also
   counts the sorts after load: stop_storage, the save on SIGTERM, qvm-ls); every quoted number names its run. "Only
   about 330 sorts come from real loops" becomes "Most sorts came from lookups and membership checks."
9. Reply and PR structure: ACCEPTED, applied when the texts are written (cause first, the comparison question
   answered directly: the cost is the repeated sorting, not a slow comparison).
