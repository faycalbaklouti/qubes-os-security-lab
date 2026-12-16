# Context for round 3: the final artifacts

## 1. The proof page as it will be published (lane copy plus the per-step table that the publishing pipeline appends from the item's models record)

# QubesOS/qubes-core-admin#1000: a disposable keeps the firewall rules of its disposable template after a qubesd restart

Untrusted software in a named disposable, for example a document opened there, controls only that disposable. The net qube should still enforce the firewall rules the user set on the disposable template. With the signed package, the named disposable loses those rules at the next qubesd restart and gets the default rule, which accepts everything. A named disposable goes through a qubesd restart at every reboot and at every update of `qubes-core-dom0`. I showed this on Qubes OS 4.3.2. The change in QubesOS/qubes-core-admin#1000 keeps the rules. For QubesOS/qubes-issues#11318.

**Result: the bug reproduces on Qubes OS 4.3.2, the change fixes it, and it comes back when the change is taken out.** The live test of 14 Dec ran the earlier form of the change, which differs in one comparison line (see What ships). A disposable template had the single firewall rule `drop`. With the signed package, its disposables had no `firewall.xml`, and after a qubesd restart they listed `accept`. The named one then started with `accept` in its firewall qube, and its pings got out. With the change, they kept `drop`.

## What ships

| | |
|---|---|
| Base | qubes-core-admin `main` 54618967 |
| Commit 1 | `Save firewall rules cloned from the disposable template` |
| Commit 2 | `tests: firewall rules cloned for a disposable are saved` |
| Tree of commit 2 | `4a031e1883fe1fc82abddb701e2534179a0dd2a3` |

Commit 1 changes 10 lines of `qubes/vm/dispvm.py`. Commit 2 adds one test of 16 lines. Signing the commits changes their hashes but not the tree. Both commits are in `commits.patch`.

The live test of 14 Dec used the earlier form of commit 1, which had `self.firewall != qubes.firewall.Firewall(self)`. After review, commit 1 compares the rule lists directly: `self.firewall.rules != qubes.firewall.Firewall(self).rules`. Two firewalls are equal when their rules are equal ([`Firewall.__eq__`](https://github.com/QubesOS/qubes-core-admin/blob/54618967645f712a6cab3f412b29584d8a2a75d1/qubes/firewall.py#L460-L463)), so both forms decide the same way. That comes from the source, not from a new live run. The new unit test runs the line that ships (`ci.md`).

## The live test of 14 Dec

The full record with scripts and logs is [proofs/QubesOS__qubes-core-admin__1000-r2](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d3629c55bd653d86beedbf42004622d2e7b9cccd/proofs/QubesOS__qubes-core-admin__1000-r2/README.md).

| Disposable template with the single rule `drop` | Signed 4.3.55-1 | With the change, earlier form | Signed 4.3.55-1 again |
|---|---|---|---|
| `firewall.xml` of the named disposable and of a `qvm-run --dispvm` disposable | none, none | 166 bytes, 166 bytes | none, none |
| `qvm-firewall <disposable> list` for both after a qubesd restart | `accept` | `drop` | `accept` |
| The firewall qube's QubesDB for the named disposable once it starts | `0000 = action=accept` | `0000 = action=drop` | `0000 = action=accept` |
| Ping from the named disposable to the upstream qube, 3 sent | 3 received | 0 received | 3 received |

The test ran on a nested Qubes OS 4.3.2 system with Xen 4.19.6-7, not on real hardware. It is a functional test, so KSM, which was on in the host and off in dom0, doesn't matter: no result here depends on timing or memory. The patched package is the 4.3 branch, version 4.3.55, plus the change to `qubes/vm/dispvm.py`. It was built with `rpmbuild` from the spec file of the repository. The signed package came from the `current-testing` repository.

The decisive lines come from `logs/run1/` of that record, after `systemctl restart qubesd` and the start of the named disposable:

```
# signed 4.3.55-1
  test-named:
0   accept  -     -         -        -               -          -       -
      0000 = action=accept
# with the change, earlier form
  test-named:
0   drop    -     -         -        -               -          -       -
      0000 = action=drop
```

These kept working with the change. A template with the default rules and its disposables got no `firewall.xml`, and pings passed. A rule change on a disposable was saved and enforced. Backup and restore of the named disposable kept `drop` before and after a qubesd restart.

## Checks on each commit, 16 Dec

The commands of the repository's CI ran in a Fedora 41 container on the base and on each commit of the tree that ships. They are the test suite, pylint, mypy and black. The results are in `ci.md`.

| Commit | Tests | pylint, mypy, black |
|---|---|---|
| base 54618967 | 1072 passed; 50 ids fail or error | clean |
| 1, the fix | 1072 passed; the same 50 ids | clean |
| 2, the tests | 1073 passed; the same 50 ids | clean |

The 50 ids are storage and pool tests. They need loop devices, LVM or ZFS, which the container lacks. Their list is in `failed-ids-base.txt`.

The new test fails on the base with only the test added. It passes on commit 2 and fails again with the fix reverted, as `arms.txt` shows for the earlier form of commit 1. The arms without the fix have the same tree for both forms. With the fix that ships, the test passes on commit 2 (`ci.md`). The branch that ships merges into `main` fb2b66d8 without conflict. On the merged tree, the disposable and firewall test modules give the results of `main` plus the new test (`merge-tests.txt`).

## Not covered

- Real hardware.
- The traffic of a disposable that keeps running across the qubesd restart. Its listed rule changes the same way, but its traffic was not probed.
- `main` itself was not run live, because it needs a 4.4 dom0. The unit test and the CI commands ran on `main`.
- A disposable that inherits a temporary rule now gets that rule's timer. If the disposable is removed before the rule ends, qubesd logs `firewall save error` once at the rule's end. qubesd already logs this for any qube that is removed with a pending temporary rule.

## Files

- `commits.patch`: the two commits, as `git format-patch` writes them.
- `ci.md` and `failed-ids-base.txt`: the CI commands on the base and on each commit.
- `arms.txt`: the three arms of the new test, for the earlier form of commit 1.
- `merge-tests.txt`: the merge into `main` and the two test modules on the merged tree.

Written with AI assistance: AI models found the bug, wrote the patch and this page and ran the tests, with no check by hand.

<!-- models: QubesOS/qubes-core-admin#1000 -->
## Models used for each step of QubesOS/qubes-core-admin#1000

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | Gemini 4 Carbon (audit session of 1 Dec; the finding is shared with QubesOS/qubes-issues#11318) |
| verification | Kimi K3 (verifier session, 1 Dec) and Claude Opus 5.5 (first end-to-end proof, 12 Dec) |
| replaced first commit | Claude Opus 5.5 and Gemini 4 Carbon (2-3 Dec; replaced by the current commits) |
| replaced first PR text | Gemini 4 Carbon (4 Dec), edited by Claude Opus 5.5 (12 and 14 Dec); replaced by the current text |
| patch | Claude Fable 5.2 (fix, test, fix commit message, 14 Dec); the .rules line of this revision by Claude Opus 5.5 (16 Dec) |
| commit split and tests commit message | Claude Opus 5.5 |
| analysis of Firewall.save() and its test run | Claude Opus 5.5 (16 Dec) |
| live test | Claude Opus 5.5 and Claude Fable 5.2 (14 Dec) |
| unit arms and CI per commit | Claude Fable 5.2 and Claude Opus 5.5 (14 Dec); CI of the revision and the merge test by Claude Opus 5.5 (16 Dec) |
| reviews before the revision | GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5 |
| review of the revision's code | GPT 6.3 Astra |
| kind and priority | judge on Claude Opus 5.5 |
| PR text | Claude Fable 5.1; cut-only review and reader test by GPT 6.3 Astra |
| proof page | Claude Opus 5.5 |
| plan critique for the proof page update | GPT 6.3 Astra |
<!-- /models: QubesOS/qubes-core-admin#1000 -->



## 2. The item's models record (JSON)

{
 "finding": "Gemini 4 Carbon (audit session of 1 Dec; the finding is shared with QubesOS/qubes-issues#11318)",
 "verification": "Kimi K3 (verifier session, 1 Dec) and Claude Opus 5.5 (first end-to-end proof, 12 Dec)",
 "replaced first commit": "Claude Opus 5.5 and Gemini 4 Carbon (2-3 Dec; replaced by the current commits)",
 "replaced first PR text": "Gemini 4 Carbon (4 Dec), edited by Claude Opus 5.5 (12 and 14 Dec); replaced by the current text",
 "patch": "Claude Fable 5.2 (fix, test, fix commit message, 14 Dec); the .rules line of this revision by Claude Opus 5.5 (16 Dec)",
 "commit split and tests commit message": "Claude Opus 5.5",
 "analysis of Firewall.save() and its test run": "Claude Opus 5.5 (16 Dec)",
 "live test": "Claude Opus 5.5 and Claude Fable 5.2 (14 Dec)",
 "unit arms and CI per commit": "Claude Fable 5.2 and Claude Opus 5.5 (14 Dec); CI of the revision and the merge test by Claude Opus 5.5 (16 Dec)",
 "reviews before the revision": "GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5",
 "review of the revision's code": "GPT 6.3 Astra",
 "kind and priority": "judge on Claude Opus 5.5",
 "PR text": "Claude Fable 5.1; cut-only review and reader test by GPT 6.3 Astra",
 "proof page": "Claude Opus 5.5",
 "plan critique for the proof page update": "GPT 6.3 Astra"
}

## 3. The attribution record for this PR (RESUBMIT-ATTRIB/attribution.json, the steps of QubesOS/qubes-core-admin#1000, sessions as recorded)

{
 "finding": [
  {
   "model": "Gemini 4 Carbon",
   "session_or_lane": "Audit h05a core-admin firewall & Admin API [ses_dcd422525ffeB9fVs4V5IS5AwR]",
   "basis": "copied from QubesOS/qubes-issues#11318: internal ID H05A-01 on a tracker line naming only this item; earliest assistant-written record of that ID",
   "time": "2026-12-01T18:24:49Z"
  }
 ],
 "verification": [
  {
   "model": "Claude Opus 5.5",
   "session_or_lane": "L4-e2e-net [ses_d96894ec8ffecQ5q7IYptJsW36]",
   "basis": "produced proof folder proofs/QubesOS__qubes-core-admin__1000 (lane folder copy dated 2026-12-12T15:16)"
  },
  {
   "model": "Kimi K3",
   "session_or_lane": "Verify h05a firewall & Admin API (Kimi-K3) [ses_dcd1e9a2affeFKgeq2SENXo8zx]",
   "basis": "verdict file written by the verifier session",
   "time": "2026-12-01T18:56:31Z"
  }
 ],
 "patch": [
  {
   "model": "Claude Opus 5.5",
   "session_or_lane": "Split disposable firewall fix [ses_dc8a09f3fffetqY23Tg94AKH3p]",
   "basis": "added lines of the original commit (GitHub) matched against assistant-written tool input",
   "time": "2026-12-02T16:10:46Z"
  },
  {
   "model": "Gemini 4 Carbon",
   "session_or_lane": "Wave 1 Core Python Patches [ses_dc6a39be8ffeLtq2B94TA5ygZx]",
   "basis": "added lines of the original commit (GitHub) matched against assistant-written tool input",
   "time": "2026-12-03T01:36:54Z"
  }
 ],
 "review": [
  {
   "model": "Claude Opus 5.5",
   "session_or_lane": "JQ22-L4 [ses_d941fdbb5ffeYV3vVVibhWxnft]",
   "basis": "ACTIONS 2026-12-12T20:17 edit: JQ22-L4 edited the body or title (judge reviewed the drafted change before applying it)"
  },
  {
   "model": "Claude Opus 5.5",
   "session_or_lane": "SEC-GROUNDS-20261214 [st_01a272c9]",
   "basis": "ACTIONS 2026-12-14T04:37 edit: SEC-GROUNDS-20261214 edited the body or title (judge reviewed the drafted change before applying it)"
  }
 ],
 "text": [
  {
   "model": "Claude Opus 5.5",
   "session_or_lane": "JQ22-L4 [ses_d941fdbb5ffeYV3vVVibhWxnft]",
   "basis": "ACTIONS 2026-12-12T20:17 edit: JQ22-L4 edited the body or title"
  },
  {
   "model": "Claude Opus 5.5",
   "session_or_lane": "SEC-GROUNDS-20261214 [st_01a272c9]",
   "basis": "ACTIONS 2026-12-14T04:37 edit: SEC-GROUNDS-20261214 edited the body or title"
  },
  {
   "model": "Gemini 4 Carbon",
   "session_or_lane": "QubesOS security PRs by HW42 and marmarek [ses_dc1ea9f81ffeabO3k1Ql1VfTro]",
   "basis": "GitHub edit history (original body revision) matched against assistant-written tool input or text",
   "time": "2026-12-04T16:51:24Z"
  }
 ],
 "line": "Models used: finding by Gemini 4 Carbon, verification by Claude Opus 5.5 and Kimi K3, patch by Gemini 4 Carbon and Claude Opus 5.5, review by Claude Opus 5.5, text by Claude Opus 5.5 and Gemini 4 Carbon."
}


## 4. The PR body as queued (approved by the judge at 06:30Z; only the proof link changes: PROOF_URL is replaced by the new permalink)

Untrusted software in a named disposable controls only what runs there, yet after a qubesd restart it bypasses the firewall rules the user set on the disposable template. The net qube then enforces the default rule, which accepts everything. qubesd restarts at every reboot and every `qubes-core-dom0` update. On Qubes OS 4.3.2 I showed this with a single `drop` rule on the disposable template. After the restart, its named disposable listed `accept`, the firewall qube's QubesDB had `action=accept` for it, and 3 of 3 pings to the upstream qube got replies.

`DispVM.__init__()` clones the template's rules in memory before the disposable's directory exists. Nothing writes `firewall.xml` later. So the next load of `qubes.xml` gives the disposable the default rule, and a backup of the disposable has no `firewall.xml` either.

Once its directory exists, the disposable saves the cloned rules unless they match what it loads from disk. With default template rules, creating a disposable still neither writes `firewall.xml` nor fires `firewall-changed`. Disposables created before the fix have no `firewall.xml`; their rules have to be set again.

<details><summary><strong>Testing and verification</strong></summary>

I ran this on a nested Qubes OS 4.3.2 test system in three runs: the signed `qubes-core-dom0` 4.3.55-1, a package built from `release4.3` plus this change, and the signed package again. After a qubesd restart the named disposable of a `drop` template listed `accept`, `drop` and `accept`, and its pings got 3, 0 and 3 replies. A template with the default rules still gets no `firewall.xml`, a rule change on a disposable is saved, backup and restore keep `drop`, and the new unit test and CI's commands give each commit the same results as `main`. I did not test real hardware, or the traffic of a disposable that keeps running across the restart. Full logs: PROOF_URL

</details>

<details><summary>Decisive lines</summary>

Signed 4.3.55-1, after `systemctl restart qubesd`, then the firewall qube's QubesDB once the named disposable starts:

```
  test-named:
0   accept  -     -         -        -               -          -       -
      0000 = action=accept
```

With this change, the same steps:

```
  test-named:
0   drop    -     -         -        -               -          -       -
      0000 = action=drop
```

</details>

Fixes QubesOS/qubes-issues#11318

Written with AI assistance: AI models found the bug, wrote the patch and this text and ran the tests on a nested Qubes OS 4.3.2 system, with no check by hand.


## 5. Answers to round 1 (RESPONSES.md)

# RESPONSES: RESUBMIT-V3-core-admin-PR-1000-attrib round 1 (critic GPT 6.3 Astra)

Author: Claude Opus 5.5.

## Blocking

1. "The live test ran on tree f8a23152". Fixed. The page now says the 14 Dec live test used the earlier form of commit 1 (the package was the 4.3 branch plus that change, as the page already says further down). It gives both forms of the line and says the equivalence comes from the source, not from a new live run. Rejected: a new live run. The two lines call the same method: Firewall.__eq__ returns self.rules == other.rules for a Firewall and NotImplemented otherwise (qubes/firewall.py:460-463 at the base 54618967, read today). Both operands are Firewall objects, so `a != b` and `a.rules != b.rules` give the same result for every input. The new unit test test_034 runs the line that ships and passes on commit 2 (ci.md). The pre-judge of 14:32Z accepted that the r3 live proof holds because the behaviour is the same (its check 5). That judgment matches the code, so a lab run would only repeat it.
2. "Firewall.__eq__ ... so behaviour is the same" is an inference. Fixed. The sentence links the method at the base commit (https://github.com/QubesOS/qubes-core-admin/blob/54618967645f712a6cab3f412b29584d8a2a75d1/qubes/firewall.py#L460-L463). It says the claim comes from the source, kept apart from the observed results.
3. arms.txt and the merge claim. Fixed. arms.txt is labelled as covering the earlier form of commit 1. Its arms without the fix (base plus test, fix reverted) are the same tree for both forms because the tests commit is unchanged. The merge claim was re-run today on the commits that ship: `git merge-tree --write-tree fb2b66d8 9c1a42fd` exits 0 (current upstream main is still fb2b66d8). The two test modules on the merged tree gave 89 passed and test_024 failing, against 88 passed with the same test_024 failure on main alone, outside the container. The new file merge-tests.txt holds this, and the page links it.
4. Final artifacts were not checked. Fixed where it is in my hands. The final README went through style-check --kind issue with 0 failures and 0 warnings, and round 2 gets it as context. The per-step table is added by the pipeline (models_step.py) after publication, from the item's models record. I built it with that script's own functions to check the result (15 rows, one per step). The embedded copy failed style-check's model-name rule, which applies to the lane copy, so I removed it and the pipeline adds the table. The body is unchanged except for its proof link, which the pipeline replaces (PROOF_URL). Its testing text is already in the bold Testing and verification fold, as the 06:30Z verdict approved.

## Non-blocking

- Duplicate "Models used" line. Taken: the line is removed. The table that models_step.py adds is the only model list, and the page ends with the single disclosure sentence.
- Original and current authorship kept apart. Taken: the models record has separate keys for the finding, verification, replaced first commit and replaced first PR text, and for the current patch, text, tests and reviews. It names no sessions or lanes.
- "They read the body, not the page". Taken: the plan no longer assumes that.
- Title, code and commits unchanged. Agreed: nothing outside the page, the models record and the body's link changes.

