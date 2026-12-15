# Responses, round 3 (patch), QubesOS/qubes-core-admin#1023

Author: anthropic/claude-fable-5-2. Critics: openai/gpt-6.3-astra (G, blocks), anthropic/claude-opus-5-5
(O, blocks), ai-gateway/gemini/gemini-4-neon (N, ready). Three blocking points: two sentences of the
commit message (G1, G2) and the missing run on the final tree (O1).

After the round: the commit message has the two corrected sentences, and the package built from the
final tree was run on the lab. New commit e510096e, tree 0fb89e09 (unchanged since round 3).
`git diff --shortstat d6f47cb4`: 33 insertions before and after, as on the PR head.

## Blocking

G1. "With 20,000 features, the call blocks qubesd for 7 seconds or more and adds more than 1 MB to
qubes.xml" stated one measurement as a rule and didn't say which features are stored: fixed in the
message. "In a test, 20,000 such features blocked qubesd for 16 seconds and added over 1 MB to
qubes.xml." "such features" are the `supported-rpc.*` features with value 1 of the sentence before.
The run is the one with the unmodified main d6f47cb4 package (`lablogs2/features-mainbase.log`):
the request took 16.7 s, a `qvm-ls` started during it took 16.2 s, and `qubes.xml` grew by
1,188,890 bytes.

G2. "An extension then saves the supported-rpc.* ones in qubes.xml" gave the saving to the wrong
component: fixed in the message. "An extension sets the requested supported-rpc.* features whose
value is 1. qubesd then saves them in qubes.xml." (`supported_rpc()` sets the features;
`qubes_features_request()` calls `self.app.save()`.)

O1. No live run on the exact tree: done. Package `qubes-core-dom0-4.4.1-1.pr1023f` built from tree
0fb89e09; it differs from the unmodified main build in `qubes/api/misc.py` and its test file only,
and the installed `misc.py` has the sha256 of the branch's file (bb512bf8...cc5e). Qubes OS 4.3.2
lab, boot_id c9003412-a75d-4e74-b4a9-3f31cef0422d, 19:50 to 19:55 UTC (`lablogs2/swap3.log`,
`features-pr1023f.log`, `features-stock3.log`):

| Request from a qube | final tree | stock 4.3.53 restored afterwards |
|---|---|---|
| the qube's own post-install scripts, 70 features | accepted, 42 `supported-rpc.*` stored | the same |
| 1024 features | accepted in 1.3 s, 1024 stored | accepted in 1.1 s |
| 1025 features | refused in 1.0 s ("Too many features requested"), none stored | accepted, 1025 stored |
| 20,000 features | refused in 0.5 s, none stored, `qvm-ls` at most 0.14 s | 21.0 s, `qvm-ls` blocked 20.3 s, 20,000 stored |

The stock package was restored with `rpm -V` as before the swap. The earlier runs of the same day
on the same lab (stock, unmodified main, and the 17:47 UTC tree) are in `lablogs2/` as well.

## Non-blocking

O2, N1. The growth of `qubes.xml` wasn't limited to `supported-rpc.*` features, "ones" after a
singular, and the subject jump to "An extension": fixed with G1 and G2.

O3. "for seconds" in the first sentence: fixed, dropped. The number is in the measured sentence.

O4. A reason that names the limit: rejected. "Too many features requested" says why the request is
refused, like "Feature value contains non-ASCII characters" beside it; the limit is the constant
three lines above the handler, and no maintainer asked for the number in the message.

O5, G4. Comment above the constant: kept, "Templates request fewer than 100 features in one call."
The commit message names the templates that were counted.

G3, G5 to G8. Placement, limit, refusal, both tests and their structure, one commit: unchanged.

G9, N2. Proof on the exact tree and the shape round as gates before the push: the run is done (O1);
the shape round is the next round. The one-sentence answer to the `test-copy` warning is in the
round-2 answers and goes into the queue item.

Timing note for FACTS.md: the lab is nested, dom0 has KSM off and the outer host has it on, so the
seconds above show the order of magnitude. The 12 Dec bare-metal run without KSM (published log
`bm-cross-20000.log`) has a request with 60,000 features blocking another qube's call for 24.2 s.
