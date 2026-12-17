# EXP-U48-01-FABLE summary

Result: a tested fix for fwupd/fwupd is queued for a judge as `JUDGE-QUEUE/items/EXP-U48-01-FABLE.json` (kind `new-pr`). Upstream fwupd's Qubes wrapper (contrib/qubes) lets dom0 trust firmware metadata from the UpdateVM when its jcat file holds only a checksum. The fix adds the openssl PKCS#7 check that Qubes OS already ships as downstream patch 0011, in the shared dom0 gate `handle_metadata_update()`, and keeps the jcat-tool check. Title: `qubes: Require a PKCS#7 signature on downloaded metadata [sec:low]`.

## What is queued

| Field | Value |
|---|---|
| Target | fwupd/fwupd, base `main` c1774c693ec1ff5ca93d89ff5be8f4a6524ce8c6 (still upstream main at 05:00Z) |
| Commits | 5dcb49da0 fix (contrib/qubes/src/fwupd_receive_updates.py, contrib/fwupd.spec.in), b28e27ba2 tests (contrib/qubes/test/test_qubes_fwupdmgr.py); author faycalbaklouti, unsigned, no trailers |
| Tree | 86a283b09908f7bc378507ed5e8f15f6cacb5c84, the tree the shape round said "ship" for; push only this tree |
| Bundle | PR/fwupd-qubes-metadata-signature.bundle, verified against a fresh clone of fwupd/fwupd (head b28e27ba2, same tree) |
| Texts | PR/title.txt, PR/body.md: byte for byte the cut files of council EXP-U48-01-FABLE-PR round 2 |
| Proof | proof-for-publish/fwupd__fwupd__qubes-metadata-pkcs7/ (README by Claude Opus 5.5, logs, scripts, patches); the body has one PROOF_URL placeholder |
| Size | 3 files changed, 181 insertions(+), 1 deletion(-); 65 non-test lines changed |

## Route and rules

- fwupd's SECURITY.md treats low-severity security bugs as normal public issues "with no coordinated disclosure process", and asks AI-found security bugs to come with a reproducer on an unmodified binary and a PR with unit tests. So the deliverable is a public PR, not a private report.
- fwupd has no AI ban. AGENTS.md is a build guide, and contributors' commits there carry no DCO requirement; our merged fwupd#11575 had no Signed-off-by.
- fwupd's issue form needs a "human filing this issue" checkbox, which we must not tick, so there is no issue. The held draft `EXP-U3-ver-fwupd-jcat-issue` stays held for good: this PR carries the explanation instead.
- Duplicate search (03:50Z): fwupd/fwupd issues and PRs for jcat with qubes, `_jcat_verification` and update-heads (only the closed #8821, #9938, #10268, #2710 and #5317, plus the open #9933 about another symptom); QubesOS/qubes-fwupd (#11 added patch 0011 downstream, nobody proposed it upstream); tracker docs/submissions.md (only our merged fwupd#11575 and QubesOS/qubes-fwupd#12); the JUDGE-QUEUE (only the held EXP-U3-ver item). Not a duplicate.

## Security grounds (for the judge)

A compromised UpdateVM, which Qubes OS treats as untrusted, controls the metadata, the jcat file and the archive the metadata names. dom0 takes such metadata as verified, and `qubes-fwupdmgr update-heads` uses it to stage the firmware image from that archive in `/boot/updates/<version>/` and ask for a reboot. Nothing is flashed. Preconditions: upstream fwupd 2.1.x or main in dom0, not the Qubes OS R4.3 package; the experimental `update-heads` command. Shown on a bare-metal Qubes OS 4.3.2 dom0: forged metadata reached dom0's trusted metadata directory with unmodified 2.1.10 and with main; a harness showed the forged image staged. Proposed tag: [sec:low], as the verifier judged. On R4.3 the upstream archive download is also broken by a separate bug, so the staging step is shown only in the harness with that bug patched.

## Evidence

| Run | Result | Log |
|---|---|---|
| Installed files, forged metadata with a checksum-only jcat | 2.1.10 and main accept it; the branch refuses it ("Copying metadata signature failed!!"); the reverted branch accepts it again | raw/e2e/04-installed.txt |
| Installed files, LVFS-signed metadata | `refresh` and `update-heads` pass with `--ignore-postquantum` on main and on the branch alike, and fail alike without it | raw/e2e/04-installed.txt |
| Harness, forged metadata | 2.1.10, main and reverted stage `ROM-CHOSEN-BY-THE-UPDATEVM`; the branch refuses | raw/e2e/05-harness.txt |
| Harness, metadata signed by a test CA | main, branch and reverted all stage `GENUINE-HEADS-ROM-0.2.9` | raw/e2e/05-harness.txt |
| Exported .p7b | 2549-byte classic signature for .xz and .zst; dom0's openssl verifies it | raw/e2e/06-exported-p7b.txt |
| Unit tests, three arms | base and reverted fail "RuntimeError not raised"; branch passes; suite 13 to 15 passed, 29 skipped; skipped on OpenSSL 3.0 | raw/02-unit-tests-three-arms.txt |
| jcat-tool output check | an item ID naming another signed file prints a real "PASSED pkcs7" and exits 0 | raw/00-design-check-jcat-item-id.txt |
| Release range | every 2.1.x tag and main; 2.0.x used sqv | raw/01-affected-releases.txt |
| 2_1_X | both commits conflict; a backport needs a manual merge | raw/04-2_1_X-cherry-pick.txt |

Lab substitutions, all stated on the proof page: the main-based arms add the missing `p.communicate()` in `_check_updatevm()`; the harness fakes Heads hwids, redirects the cache and `/boot/updates`, and adds `--filter-escape-chars` to the archive download.

## Council record

| Item | Round | Kind | Critic | Result | Answer |
|---|---|---|---|---|---|
| EXP-U48-01-FABLE | 1 | plan | GPT 6.3 Astra | blocking (4) | council/round-1/RESPONSES.md: installed-files proof added, behavioural tests, compatibility evidence, release range established |
| EXP-U48-01-FABLE | 2 | patch | GPT 6.3 Astra | blocking (2) | council/round-2/RESPONSES.md: `openssl >= 1:3.2` and a codesign skip probe; no `clean_cache()` in the new check; stderr match dropped; tests check messages and use relative paths |
| EXP-U48-01-FABLE | 3 | shape | GPT 6.3 Astra | clean, ship, tree 86a283b0 | council/round-3/RESPONSES.md |
| EXP-U48-01-FABLE-PR | 1 | prose | GPT 6.3 Astra | clean (8 cuts) | council-pr/round-1/RESPONSES.md: one clause restored, which round 2 then reviewed |
| EXP-U48-01-FABLE-PR | 2 | prose | GPT 6.3 Astra | clean (6 cuts) | council-pr/round-2/RESPONSES.md |

Copies: aws2 `/srv/lanes/council/EXP-U48-01-FABLE{,-PR}/` and the lab host's `COUNCIL/EXP-U48-01-FABLE{,-PR}/`.

## Style-check warnings, each answered

- Shape: WARN size, 65 non-test lines. Patch 0011's method plus a third copy in the existing `with` block; the shorter options considered (PLAN.md C and D) don't bind a signature to the file.
- PR body: WARN S6 on the disclosure sentence, which the rules require as one sentence. Its other notes are low-level INFO only.
- Proof README: WARN models-line, because this page is the proof page where the per-step list belongs; WARN S6 on the `Models used:` line, which is one line by rule.
- Commit messages, as stored in git: 0 warnings.

## Models, from the transcripts

| Step | Model |
|---|---|
| Finding (lane EXP-U48) | Claude Opus 5.5, per the verifier's attribution |
| Verification of the finding (lane EXP-U48-ver) | Gemini 4 Neon |
| Plan, patch, tests, lab runs, proof README, PR title and body, commit messages, council answers (this lane) | Claude Opus 5.5: all 107 assistant turns of this session and all 320 of this run's out.jsonl |
| Earlier attempt of this lane (attempt-1) | Claude Opus 5.5 (141 turns) with 93 errored Claude Fable 5.1 retries; it only read files and cloned fwupd, and nothing from it is in the deliverable |
| Plan, patch and shape reviews; PR text reviews | GPT 6.3 Astra (actual model recorded by council.py in every round) |

No Gemini or GPT model wrote code or text in this lane. Nothing was checked by hand.

## Lab state

perf3bm (bare-metal Qubes OS 4.3.2, KSM off): LOCK held only for the installed-files swap. Stock `/usr/share/qubes-fwupd/src` restored (`sha256sum -c` all OK), `rpm -V fwupd-qubes-dom0` exit 0, `updatevm` back to default (D None). `/var/cache/fwupd/qubes` and `/boot/updates` absent, throwaway qube removed (0 left), `/root/e2e/u48f` removed. SWAP.log carries START, SWAP START, SWAP END, END and CLEANUP lines. aws3 and aws4 were unreachable all session and weren't used.

## Follow-ups (tracker only, not in this PR)

- EXP-U48-02: `_check_updatevm()` on main no longer waits for `xl list` (3b632568a), so every download on main fails. Non-security.
- EXP-U48-03: the archive download lacks `--filter-escape-chars`, which R4.3's qvm-run requires next to `--color-output`, so upstream firmware downloads fail on R4.3 (2.1.10 and main). Non-security.
- `clean_cache()` on a failed check wipes `/boot/updates` and the cached archives (existing behaviour of the other checks).
- 2_1_X: a backport of this fix needs a small manual merge.
- The finder's `EXP-U48/proof-for-publish/fwupd__fwupd__update-heads-e2e/` still has no README; this lane's proof folder covers the same runs plus the fix.


## Hold fix 1 (17 Dec 22:20-22:40 UTC, Claude Opus 5.5)

Hold: the disclosure named Claude Opus 5.5 as the finder. The first finding was the 12 Dec run EXP-U3 (finding-02) and EXP-U3-ver, tracker proof fwupd__fwupd__contrib-qubes-jcat-unsigned, with no recorded model; EXP-U48 also had Gemini 4 Neon and Gemini 4 Carbon turns on it.

Evidence (assistant messages only, from the aws2 transcripts): EXP-U48 attempt-1 had Claude Opus 5.5 15 tool turns, Gemini 4 Neon 28, Gemini 4 Carbon 11, and Kimi K3.1 (13) and Claude Fable 5.2 (1) that all errored. EXP-U48's final run had Claude Opus 5.5 208 (44 on fwupd, the live reproduction) and Gemini 4 Neon 22 (findings entry, lane summary). EXP-U48-ver had Gemini 4 Neon only. EXP-U3 left no model record and no transcript on aws2.

Changed: the PR disclosure sentence (PR/body.md), the proof README's `Models used:` line, the item's `models` record (one key per step), and the body's proof link, which is back to PROOF_URL so the publisher republishes. The proof README sha256 is now aa865a44, the body 4cc6567d. Round-2 cuts also trimmed wording elsewhere in both files. Nothing else changed: title, commits, bundle 53a81953, head b28e27ba2, tree 86a283b0. The old files are kept as PR/body.md.before-holdfix1, texts/holdfix1/README.before-holdfix1.md and texts/holdfix1/item.before-holdfix1.json.

| Council EXP-U48-01-FABLE-HOLDFIX1 | Kind | Critic | Result |
|---|---|---|---|
| round 1 | plan (PLAN-HOLDFIX1.md) | GPT 6.3 Astra | blocking, 3 points, all accepted (RESPONSES.md) |
| round 2 | prose: title, body, proof README | GPT 6.3 Astra | clean, 0 reader points; cuts adopted except 4 sentences that carried facts |
| round 3 | prose, same files | GPT 6.3 Astra | clean, 0 reader points; no cuts adopted (they deleted regression-table rows and where the bug was shown); the shipped files are the round's inputs byte for byte |

Style-check: pr-body 0 FAIL, WARN S6 on the one-sentence disclosure (the rule asks for one sentence). Proof README (`--kind issue`, no title, as in the first run): 0 FAIL. Its WARNs are models-line and S6 x7 on the one-line `Models used:` record, which belongs on the proof page, W12 on line 20 and S11 on line 40 (two trimmed sentences, both still clear). With the PR's [sec:low] title, the README check FAILs security-grounds; it did before this fix too. The grounds are in the PR body's first paragraphs; the item notes leave to the orchestrator whether proof pages need their own grounds lead.

Models for this hold fix: investigation, plan, texts and item record by Claude Opus 5.5 (this session); review by GPT 6.3 Astra (3 rounds). No Gemini or GPT model wrote text. EXP-U3-ver-fwupd-jcat-issue stays held for good.
