# Council DOCS-PROOFS-04-A2, round 1 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs.patch: openai/gpt-6.3-astra | 50 cuts applied, 0 not found | - | - | 109 s |
| reader docs.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 72 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs.patch

Cut text: `/srv/lanes/council/DOCS-PROOFS-04-A2/round-1/cut-docs.patch` (50 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "That is what the stock dom0 package 4.3.53 did." WITH "This happened on stock dom0 4.3.53."
- REPLACE "The test wrapper retried the refused start a few times, so the message appears more than once there." WITH "The message repeats because the wrapper retried the start."
- REPLACE "the run with the stock package and the run with the PR." WITH "the stock and PR runs."
- REPLACE "the driver, which runs the stock package, then the PR, then restores the stock package." WITH "the driver for the stock run, PR run and restore."
- REPLACE "the changed lines of the PR head and of the backport, compared file by file." WITH "a file-by-file comparison of the PR and backport changes."
- REPLACE "the hash of the built package and the commit it was built from." WITH "the package hash and source commit."
- REPLACE "the traces and the test summary written for the PR description." WITH "the traces and test summary for the PR."
- DELETE "The unnamed one came from `admin.vm.CreateDisposable` and the named one from `qvm-create --class DispVM`."
- REPLACE "After the GUI and audio qube of the disposable template were set to the test qube, the script did this:" WITH "With the template set up as above, the script:"
- REPLACE "The test checks the tags that qubesd sets and that policy uses." WITH "It checks the tags qubesd sets for policy."
- REPLACE "The PR discarded it, and for that discarded start qubesd logged" WITH "When the PR discarded it, qubesd logged"
- DELETE "What the rows show:"
- DELETE "The difference is what is left in dom0."
- REPLACE "It is the same call that the time sync of a qube makes." WITH "Qube time sync makes the same call."
- REPLACE "The Admin API method that reads a feature of a qube, with its template as a fallback, ignored unknown options after the feature name. On `main`, a call with `+bogus` or any other unknown option after the feature name returned the feature." WITH "On `main`, CheckWithTemplate returned the feature from the qube or its template even with `+bogus` or another unknown option after the feature name."
- REPLACE "In the table, `F` stands for the feature name, `e2e-l1-feat`." WITH "`F` means `e2e-l1-feat`."
- REPLACE "The PR changes only a docstring, so its real environment is the Sphinx build that Read the Docs and `make -C doc` run, not dom0." WITH "The docstring was tested with the Sphinx build used by Read the Docs and `make -C doc`."
- REPLACE "Both builds also print the same two warnings that were there before, unrelated to this PR:" WITH "Both builds print two pre-existing, unrelated warnings:"
- DELETE "The test results below stay as a record of what ran and what it showed."
- DELETE "That is the method of the earlier core-dom0 proofs in this tracker."
- REPLACE "A backup to a qube hangs forever when the backup fails while writing to that qube. The command is `qvm-backup -d <qube>`." WITH "`qvm-backup -d <qube>` hangs indefinitely if the backup fails while writing to the target qube."
- REPLACE "It is a small change in the error path of `Backup.backup_do()` in `qubes/backup.py`: 10 lines added and 4 removed, half of them comments." WITH "The error path in `qubes/backup.py` gains 10 lines and loses 4, half of them comments."
- REPLACE "They are here as checks that nothing else changed." WITH "They are regression checks."
- REPLACE "Three unit tests below show the hang with a full queue, and each one hangs on the stock code and passes with the patch." WITH "Three full-queue unit tests hang on stock and pass with the patch."
- REPLACE "On the Qubes OS 4.4 development branch, `main` at `d6f47cb4`, qubesd answers it with an error. The error is `ProtocolError: expected payload`." WITH "On the Qubes OS 4.4 development branch, `main` at `d6f47cb4`, qubesd returns `ProtocolError: expected payload`."
- REPLACE "A temporary firewall rule stayed in force after a suspend. The firewall qube kept it for as long as it had left when the system went to sleep." WITH "After resume, the firewall qube kept a temporary rule for as long as it had left at suspend."
- REPLACE "With the stock package installed again, the rule stayed again." WITH "Reinstalling stock reproduced the bug."
- DELETE "The row that decides the three runs is the one for QubesDB. With the stock package, rule A stays there for about the time it had left. With the fix it is gone at the wake-up, and after the revert it stays again."
- REPLACE "A run counts when three things hold. QEMU reported `suspended` until the wake-up, dom0 booked that sleep, and rule A was still active when the system went to sleep." WITH "A run counts if QEMU reported `suspended` until wake-up, dom0 recorded the sleep and rule A was active at suspend."
- REPLACE "Why the qubes of system B react to the suspend request like that was not investigated, and system A did not show it." WITH "The cause on system B was not investigated. System A did not show it."
- REPLACE "Every package was put back afterwards, and the stock RPMs were reinstalled." WITH "All stock RPMs were reinstalled afterwards."
- REPLACE "The build of unmodified `main` took 24.31 s for it and stored all 20,000." WITH "Unmodified `main` took 24.31 s and stored all 20,000."
- REPLACE "This page tested the commit that the PR was opened with." WITH "This page tested the original PR commit."
- DELETE "This page stays as the record of version 2 and of what it showed."
- DELETE "This record shows both."
- REPLACE "It has the existing check, that a running qube can't be attached to a halted net qube, and the new one." WITH "It still rejects attaching a running qube to a halted net qube."
- REPLACE "This page tests a first version of a change to qubesd that refuses such a change while the emulated network card is in use." WITH "The first fix made qubesd refuse the switch while the emulated card was in use."
- REPLACE "A review found that, when it refused a `default_netvm` change, it could leave other running qubes without network." WITH "Refusing a `default_netvm` change could leave other running qubes without network."
- REPLACE "The runs are in [live/](live/), in the order they ran." WITH "The runs are in [live/](live/) in execution order."
- REPLACE "Runs 1 and 3, stock and reverted, gave the same result in every row, so they share a column." WITH "Runs 1 and 3 (stock and reverted) share a column because every result matched."
- REPLACE "These are three reliability bugs in qmemman, the memory balancer of dom0, found by code analysis." WITH "Code analysis found three reliability bugs in qmemman."
- REPLACE "A harness test shows each one on the upstream code and shows the patch fixing it." WITH "A harness reproduces all three upstream and confirms the fixes."
- DELETE "This page tested the first version."
- REPLACE "`qvm-block attach` then attaches it read-only only." WITH "`qvm-block attach` then enforces read-only access."
- REPLACE "The unit tests ran on a nested test system, with KSM on at the KVM host, and checked tests only" WITH "Only unit tests ran on the nested system, with KSM on at the KVM host"
- DELETE "More about the commit:"
- REPLACE "These runs come from the first version of this proof and are unchanged. The `zfs.py` they ran is the one in this commit." WITH "The original live runs used the same `zfs.py` as this commit."
- REPLACE "This page calls the two qubes client and server." WITH "The two qubes are client and server."
- DELETE "When the firewall rules of a qube are tightened, connections that the new rules block should stop."
- REPLACE "So both flows kept going. With the PR, both entries were removed, and both flows stopped." WITH "The PR removed both conntrack entries and stopped both flows."

### Reader

1. This updates 26 test records for qubes-core-admin and qubes-core-agent-linux. It explains what each test demonstrated, which revision it covered, and where to find newer evidence. It also identifies withdrawn findings and fixes that were never submitted.

2. Readers can mistake a successful test of an earlier revision for proof of the current PR, or a withdrawn finding for an outstanding security issue. The individual pages describe the problems affecting Qubes users, but the reason for updating the collection as a whole is not stated.

3. The change puts the observed behavior and results first, adds links to newer test records, and distinguishes live tests from unit tests and untested cases. It also records the status of the associated PRs and corrects earlier claims.

4. The individual explanations make sense: a changed implementation needs its own evidence, while a commit split that leaves the tested code identical can reuse the existing results. The reason for choosing this particular documentation format is not stated.

5. I would check the links to newer records, the stated PR statuses and the correspondence between tested and submitted code. Three passages need particular attention:

   - #1022 says the daemon started the GUI, but the limitations say only the decision to start it was observed. No window appeared.
   - #1036 reports removal from QubesDB after 0.9 seconds, but the firewall still passed 17 UDP packets and 4 TCP SYNs. I would put that qualification beside the opening result.
   - #1021 says only unit tests ran on the nested system, but the same page describes a nested test with `losetup -r`. Which runs does “only” refer to?

6. I would have skipped these sentences, particularly where they repeat information already given in the result, version table or file list:

   - “This page tested an earlier head of the PR.”
   - “Both answers are accepted.”
   - “The error path in `qubes/backup.py` gains 10 lines and loses 4, half of them comments.”
   - “Every S3 run on this page counts.”
   - “Every check passed.”
   - “The base is upstream `main` at `d6f47cb4`.”
   - “This is the second version of this proof.”
   - “The original live runs used the same `zfs.py` as this commit.”
   - “Models used: text of this page by Claude Opus 5.5, review by GPT 6.3 Astra, other steps as in the table above.”
   - “Models used: text of this page by Claude Opus 5.5, review by GPT 6.3 Astra, earlier steps by models this record does not name.”
   - “Written with AI assistance.”

7. There is no “Testing and verification” section to open in the supplied text. These pages are themselves the verification records. I would follow the links to the revised tests before merging an associated PR, particularly where the implementation changed after the run described here.
