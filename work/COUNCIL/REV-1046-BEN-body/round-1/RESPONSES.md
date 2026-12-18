# Round 1 (prose, cut + reader) responses, REV-1046-BEN-body (author Claude Opus 5.5)

Cut and reader: openai/gpt-6.3-astra. RESULT: clean (0 open reader points).
Context given to the critic: council-in/CONTEXT-body.md (only the Testing table, its paragraph, the proof line and the
four benchmark folds may be cut; the rest is the reviewed text posted on #1046) and pr/FACTS.filled.md.

Final text = `cut-body.pre-council.md` with four cuts as they are, one cut not taken and one word restored:

## Cuts (all six inside the changed paragraph)
1. "Both releases ran nested in QEMU/KVM, with packages built with the repository's spec, in interleaved sessions." ->
   "Both releases ran interleaved in nested QEMU/KVM sessions using packages built from the repository's spec."
   Accepted: same facts (nested, the repository's spec, interleaved sessions).
2. "I loaded qubes.xml copies offline, in a new process per run, with the same two arms: ..." -> "... with the same
   builds, ...". Not taken: the loads ran the source trees of the arms from PYTHONPATH, not the built packages
   (results/bare-metal/bm-ab-116-316.log and results/lab-r44-load/bm-ab.log name the trees), so "builds" would be
   wrong. The reviewed original sentence stays.
3. "The machines and the qubes.xml copies differ between the releases, so compare the two columns of one release." ->
   "Compare only within each release, since the machines and qubes.xml copies differ." Accepted.
4. "With 316 qubes there, the medians of single sessions varied from 25355 to 26386 ms as the load of the host
   changed." -> "With 316 qubes, session medians ranged from 25355 to 26386 ms as host load changed." Accepted: the
   sentence before it says "On R4.3".
5. "A restart takes about 26 s there because the block extension asks libvirt whether each qube is running, once for
   every qube, 100,489 calls per load." -> "Restarts take about 26 s because the block extension checks every qube's
   running state through libvirt for each qube (100,489 calls per load)." Accepted, with "there" restored after
   "Restarts": without it the 26 s reads as true of both releases, and R4.4 restarts take 2.9 s (the table).
6. "main caches that answer, and this PR doesn't touch it." -> "main caches that answer with or without this PR."
   Accepted: main caches it since bec21370, which this PR doesn't change.

## Reader
1-4. Lead, problem, change and reasons restated correctly. No change.
5. Name uniqueness: `add()` refuses a second qube with the same name and names are write-once (the earlier round's
   answer, PERF-QUBESD-STARTUP-pr-body round 1); duplicate UUIDs keep main's path. Wall-clock time on bare metal: the
   load rows of R4.3 are bare metal; a bare-metal restart wasn't tested, which the text says. No change.
6. The three quoted sentences are outside the changed parts and stay: "The loader makes about ten lookups per qube ..."
   gives the reason loading is slow; "Asked for in ..." is the reference to the request on #855; the disclosure
   sentence always stays.
7. The reader would open the Testing fold: that is where the table is. No change.

## Checks of the final text
- diff against the posted body (PROOF_URL in place of the link): only the table, the paragraph after "Medians, with
  min-max in brackets." and the folds changed (lines 9-15, 19 and the fold blocks); every other line is identical.
- GitHub POST /markdown (gfm, context QubesOS/qubes-core-admin): see checks/render-body.txt.
- style-check --kind pr-body: 0 failures, 1 warning (S6 on the one-sentence disclosure, unchanged from the posted text).
