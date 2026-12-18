# Facts for the revised description of QubesOS/qubes-core-admin#1046 "Look up qubes by name without sorting them [perf:low]"

## The task
ben-grande reviewed the description on 18 Dec:
> Some tables of the description are rendered as code and not as markdown table.
> > Testing and verification
> This is using benchmarks from R4.3, not R4.4. You can do both on the table.

Write the whole description again. Every line of the current text (section "Current text" below) stays byte for byte, except:
1. the table in the bold "Testing and verification" spoiler, and the paragraph right after it ("Medians, ..." and the
   paragraph that starts "I timed"): replace them with the table in section "New table" and a paragraph that says where
   each cell was measured (section "Where each cell comes from");
2. the folds "Restart and load in qubesd, nested Qubes OS 4.4" and "Load of qubes.xml, bare metal Qubes OS 4.3.2": their
   tables were inside a ``` code block, so GitHub showed them as code; use the blocks in section "Folds", verbatim;
3. two new folds for the new runs, also in section "Folds", verbatim.
Change no other sentence: not the three visible paragraphs, not the behaviour paragraph, not the unit-test fold, not the
"Asked for" line and not the disclosure sentence. Numbers appear only inside the Testing spoiler and the folds.
The "Proof page:" line ends with PROOF_URL (the publisher puts the link there).

## Why the tables showed as code (for the reader of the reply, not for this text)
The two folds pasted the output of `summarize.py`, which prints Markdown tables, inside a ``` fence.

## New table (T, verbatim)
NEW_TABLE

## Where each cell comes from (T: keep "Medians, with min-max in brackets." as it is; replace the paragraph that starts
## "I timed" with one short paragraph that holds these facts)
- Restart rows: I timed `systemctl restart qubesd` until `qvm-ls --raw-list` succeeded (as now). Both releases ran nested in
  QEMU/KVM, with packages built with the repository's spec, in interleaved sessions. R4.3: Qubes OS 4.3.2, release4.3 with
  and without this commit, which applies cleanly there. R4.4: Qubes OS 4.4, main fb2b66d8 and this branch.
- Load rows: qubes.xml copies loaded offline, in a new process per run. R4.3: on bare metal, release4.3 with and without
  this commit. R4.4: in the nested lab, main and this branch.
- KSM was off everywhere.
- The machines and the qubes.xml copies differ between the releases, so compare the two columns of one release.
- On R4.3 the two restart columns don't differ beyond the run-to-run spread (medians 26003 and 25988 ms with 316 qubes,
  4742 and 4659 ms with 116; with 316 qubes the medians of single sessions went from 25355 to 26386 ms as the load of the
  host changed). A restart there takes about
  26 s with 316 qubes because the block extension asks libvirt whether each qube is running, once for every qube (100,489
  calls per load). main caches that answer, and this PR doesn't touch it. Say both: the restart isn't measurably faster on
  R4.3, and why it is slow there.
- Keep this fact, now saying which release: with 316 qubes on R4.4, sorts per load in qubesd fell from 4,089 to 1,239;
  loops over all qubes and qube object lookups account for the rest.

## Current text (posted on #1046, approved)
CURRENT_BODY

## Folds (F, verbatim, in this order, replacing the two old table folds; the unit-test fold stays as it is, after them)
FOLDS
