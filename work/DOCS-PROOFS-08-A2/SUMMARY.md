# DOCS-PROOFS-08-A2: 26 proof READMEs rewritten

`docs.patch` rewrites the 26 proof READMEs of the brief against tracker `main` at
`759bdc744cffbcccac70b12f900324e47589ff64` (BASE.txt, 18 Dec 2026 03:43 UTC). It changes only those README files. No file
was renamed, moved or deleted, and nothing was committed, pushed or posted. The predecessor lane DOCS-PROOFS-08 left no
folder on the lab host, so all work started from this base.

`docs.patch`: 26 files changed, 1027 insertions(+), 393 deletions(-), sha256 `e3b1e66fa70f66682f7da5d7d0ad4163dfa0c13b9a9f6678db531f80848e18a6`. It applies to the base tree (`git apply --cached --check`), and none of the 26 files changed on the lab host's tracker after the base (checked against its head `e46429b0` of 2026-12-18 06:21 UTC).

Every page now opens with what was shown, where it ran and where the raw logs are. Then comes the state of its issue or pull
request on 18 December 2026 with its source, a result table that fits a phone, the few decisive log lines, the setup, what
was not covered and the files. Thirteen pages were only a file table under one line of setup before; each now says what
its logs show.

## Files in this lane dir

- `docs.patch`, `BASE.txt`, `FILES.txt` (the 26 changed files), `PLAN.md`, `NOTES.md`.
- `renders/<folder>/`: `desktop-light-before.png`, `desktop-light-after.png` and `phone-light-after.png` for each page.
  The pages with screenshots were rendered with the real PNGs from the lab host's checkout, because this clone holds only
  LFS pointers.
- `checks/`: `guard.py` and `measure_tables.py` (from DOCS-PROOFS-07), `checkpage.sh`, `cells.py`, `keywords.py`, `treecmp.sh`,
  the scripts that applied each round's answers (`apply_r1.py`, `apply_r2.py`), the per-page exception lists with their reasons
  (`exceptions/*.tsv`) and the output of every check on the final tree (`checkall-final.txt`).
- `notes/`: the council contexts and logs, the interdiffs between rounds, `interdiff-r3-final.diff` (the four edits after round 3), and the drafts of the fact and warning sections.
- The council rounds are under `COUNCIL/DOCS-PROOFS-08-A2/` on the lab host.

## Checks

| Check | Result |
|---|---|
| Preservation (`checks/guard.py`): every fenced block of each base page byte-identical in the new page, every added fenced block found verbatim in a log of its folder, every code span, number and link of the base page still present | 0 problems on all 26 pages; the exceptions used are listed with their reasons in `checks/exceptions/` |
| "Models used for each step" sections | byte-identical to the base on the 4 pages that have them (11391, btrfs, linux-utils 156, fw-apply-ok) |
| `render_md.py --check` | 0 errors on all 26 pages; 1 warning, the 632-character row of the protected models table of linux-utils 156 |
| Tables at 390 px and 1280 px (`checks/measure_tables.py`, `checks/cells.py`) | no table or page overflow, no broken image, on all 26 pages |
| `style-check --kind issue --repo faycalbaklouti/qubes-os-security-lab`, on each page without its protected models section | 0 FAIL except 5 hits of a lab qube name inside verbatim blocks of the base (exempt); 82 W11 warnings and no other warning, answered below |
| Incoming anchors | the only anchor into these pages, `#a-fix-and-what-was-tested-of-it` of the btrfs page (4 links in `work/`), still resolves |
| Patch | applies to the base tree (`git apply --cached --check`); the 26 files are unchanged on the lab host's tracker head `e46429b0` (06:21 UTC) |
| Keyword comparison of each base page with its rewrite (`checks/keywords.py`: KSM, unsigned, nested, container, not run, regression and others) | every hit is the same fact in other words, except one dropped KSM statement on dvm-appmenus-group-info, restored after round 3 |
| Visual review | the desktop render of every changed page looked at in light mode, the phone render of four pages (11377-11378, 11387, 484, and 11385 in dark mode), the open fold of 3437, and each embedded screenshot before embedding it; the table measurement covers the phone width of every page |

### Style-check and render warnings, answered

The checker ran on each page without its protected models section (`checkpage.sh` strips it; the full-page FAIL counts with
the section included are in `checks/checkall-final.txt`).

- W11 identifier density: the remaining warnings are sentences that carry exact commands, versions, package names, test
  names, file names and log strings. The brief keeps those exactly, and most of them moved out of tables so the tables fit a
  phone. Sentences that could say the same in words were rewritten in the rounds (for example the 11379 test names became a
  list, and the 11391 and sys-gui-gpu tables use short words with the exact values below them).
- FAIL "lab qube name" on 5554 (3 hits) and search-prohibit-start (2 hits): all five are inside verbatim fenced blocks that
  are byte-identical to the base page (`e2e-u14-hvm` in the logged lines). The brief exempts verbatim blocks. Prose on those
  pages no longer names the qube.
- FAIL "model-name", "internal: orchestrator" and the disclosure FAIL on the full pages of 11391, btrfs, linux-utils 156 and
  fw-apply-ok: inside the protected "Models used for each step" sections, which stay byte for byte.
- render --check, linux-utils 156: "table row is 632 characters long", the review row of the protected models section.

## What changed per page

| Page | Change |
|---|---|
| 11377-11378 | file table turned into a result page: what each of the two patches does, the ASan harness lines, the socket and policy tests, full suite, fuzzers, pylint; status of both PRs |
| 11378 | status of #262 and its revision; phone-width result table with the exact messages listed below it; roles instead of lab qube names; KSM sentence with its timing context |
| 11379 | result page from `f1-tests.txt`; the issue's closure and the revert that removed the faulty lookup; link to the current #65 record |
| 11380-11381 | result page from `f3-f4-tests.txt`, including the one test that fails with both fixes; links to the live records of #48 and #49 |
| 11382 | result page: the stock seal sequence from the log, the label table of upstream and both patch versions, slot and symlink checks |
| 11383 | result page; what the earlier #545 covered and that it no longer has the #11383 check; why the base run fails; trace 66 linked |
| 11384 | result page with the two assertion lines; trace 66 linked; the later #366 records |
| 11385 | result page: the repo file of the template, the signature and test-install results, the override that disables the repo; fixed state |
| 11386-11388 | security grounds of #11386 and #11387 first; result table and the failing harness lines; the corrected "FIREWALL FAIL-OPEN" label; status table with short reference links |
| 11387 | lead with the answer; five-column table rebuilt as three columns with the variant details below; plain paragraphs instead of the bold "So:" list; PR #41 state; missing `build/` files pointed to their copy |
| 11389-11390 | result page: the pillar render table with the upstream lines, the signing checks of upstream, v1 and v2; status of #101 and #272 |
| 11391 | security grounds first; the maintainers' fix and the closure; result tables for both runs with their decisive lines and what "rejected" means; models section kept |
| 11392 | security grounds first; result tables, including the two error paths the tested fix changed, and what "installed" means in the mocked harness; status and live records of #102 |
| 3437 | the comment this record backs and the issue's state; steps as one list; the full log folded |
| btrfs-lvm-devices-file | lead with the effect and the filed issue; case table split into a short table and a numbered case list; installer PR of another contributor; anchor heading kept; models section kept |
| linux-utils 156 | status line; the two timing tables narrowed to fit a phone; what "both commits" means; disclosure sentence names this revision; models section kept |
| qubes-manager 484 | lead on what breaks; status and the revised record; the paste screenshot pair embedded; roles instead of lab qube names |
| fw-apply-ok | lead with the issue's state; result table with merged step and time columns; KSM cell says why it doesn't matter here; models section kept |
| issue-10433 | merged state; table without unbreakable cells; the dialog screenshot pair embedded |
| issue-10996 | merged state; qubes A and B instead of lab names; the crash screenshot pair embedded; regression checks as a list |
| strict-reset-5554 | the PR and its closure; phone-width tables; plain "Not covered" list with the later replacement-device limit |
| search-prohibit-start | phone-width table with the exact messages below it; the tracker note linked; code checked unchanged on `main` |
| salt-dom0-qvm 9279 | bold-label bullets replaced; the PR and its revision; exact log lines instead of a merged summary string |
| salt 101 | status and the revision's different empty-field result; render errors as a numbered list below the table |
| dvm-appmenus-group-info | bold-label bullets replaced by a plain tracker note; the evidence described as the logs show it; KSM state kept |
| sys-gui-gpu-ask-target | bold-label bullets replaced; why the patch was not sent; phone-width table with exact values below it |

## Facts corrected or added, with sources

| Page | Correction | Source |
|---|---|---|
| 11377-11378 | patch 01 went out as QubesOS/qubes-core-qrexec#261, closed without merging on 16 Dec 2026 after a live run showed a mixed-version problem | `JUDGE-QUEUE/done/RESUBMIT-V3-core-qrexec-2-PR-261.md` and its posted comment; `proofs/QubesOS__qubes-core-qrexec__261-v3/README.md` |
| 11377-11378 | patch 02 went out as #262, open, revised on 16 Dec to check rules with the policy parser | GITHUB-SNAPSHOT (head `683dcd65`), `proofs/QubesOS__qubes-core-qrexec__262-v3/README.md` |
| 11377-11378 | sections 3 and 4 of the log are titled "Pre-Fix FAIL -> Post-Fix PASS" but log only the pre-fix arm; the new tests pass inside the full-suite runs (406 and 405 passed) | `01-02-qrexec-fc41.log` lines 1363, 1532, 1850, 1892, 2029, 2142, 2530 |
| 11377-11378 | the policy test failed on `main` only because `/run/qubes/policy.d` was missing | `01-02-qrexec-fc41.log` line 1526; the 11378 page said so already |
| 11378 | the revised #262 leaves the file mode as it is, so the mode rows apply only to head `b63afa9a` | `262-v3/README.md` line 78; the snapshot diff of #262 has no mode change |
| 11379 | #11379 was closed as completed on 16 Dec 2026 (11:15:38Z, by our account) after marmarek's revert `9d4e53d` of 15 Dec removed the faulty cache lookup; #65 now brings the lookup back with the backend fixed | `done/RESUBMIT-V3-app-linux-usb-proxy-PR-65-issue.md`; GitHub API; upstream clone (`9d4e53d7`, 15 Dec 03:50 +0100) |
| 11380-11381 | with both fixes one test still fails, `test_frontend_shutdown_clears_attached_webcam_cache` | `f3-f4-tests.txt` lines 1-3 |
| 11383 | the tests belong to the earlier, wider #545 (scrypt and qubes.xml bounds, the archive exit code, the missing-volume check); on 16 Dec #545 was narrowed to #11402 and no longer has the #11383 check | `proofs/QubesOS__qubes-core-admin-client__545-rework/README.md`; lab `RESUBMIT-V3-core-admin-client-2/PR-545/TRACKER-NOTE.md` |
| 11383 | the four volume-check tests fail on the base with `TypeError`/`AttributeError` because they call the interface the fix adds, so the base run doesn't show base behaviour | `v2-regression-base.log` lines 170, 210, 248, 255 |
| 11383, 11384 | "trace 66" is now a link to `traces/66-baremetal-open-prs-live-verify-2026-12-12.txt`, with section 6 and section 1 of its run report | the trace's own headings |
| 11384 | #366 now also escapes device descriptions in notifications | `proofs/QubesOS__qubes-desktop-linux-manager__366-r4/README.md`; snapshot commits |
| 11385 | fixed by QubesOS/qubes-builder-rpm#161, merged 2026-12-14T12:45:03Z; marmarek closed #11385 as completed at the same second | GitHub API; `docs/submissions.md` |
| 11385 | in the template the repository is disabled by an override | `f5-override-effective.txt`, `f5-official-...txt` |
| 11386-11388 | the harness label "FIREWALL FAIL-OPEN" was wrong: the later live run showed the stock template fails closed | `proofs/QubesOS__qubes-issues__11387/README.md` (base text) |
| 11386-11388 | part 4 of `a2-rerun.log` covers qubes-vmm-xen-stubdom-legacy, which none of the three issues is about | `a2-rerun.log` |
| 11387 | #41 changes only `eclass/qubes.eclass` since 16 Dec (head `8e8fd610`), so its current version no longer touches the ebuild runs of the page | snapshot diff of QubesOS/qubes-gentoo#41 |
| 11387 | the base page listed `build/` and `build/template-ebuild-vs-pr.diff`, which are not in the proof folder; a copy of the build script and the diff is in `work/QI-fix/proof/QubesOS__qubes-issues__11387/build/`; the emerge logs of the build and the PR ebuild as built aren't published; `bare-metal-env.txt` is under `live/` | `git ls-files` of the tracker |
| 11389-11390 | v1 of the builderv2 fix broke re-signing a signed buildinfo (rc=1), v2 fixed it | `builderv2-checks.log`, `builderv2-checks-v2.log` |
| 11389-11390, 101 | the revision of #101 of 16 Dec keeps the upstream result for an empty field, so `!` for an empty field applies only to head `400dd3cb` | `proofs/QubesOS__qubes-mgmt-salt-dom0-virtual-machines__101-quote-hash/README.md` line 11 |
| 11391 | fixed by commit `4a983213` of Frédéric Pierret ("Supersedes QubesOS/qubes-builderv2#273", "Closes QubesOS/qubes-issues#11391"), merged by Marek through #275 (merge `6a831c21`); marmarek closed #11391 at 2026-12-16T14:54:59Z, and #273 was closed unmerged at 14:55:55Z | upstream clone `/srv/qubes-lab/repos/qubes-builderv2`; GitHub API; `held/SEC-KIND-XFAM-QubesOS-qubes-builderv2-273.md` |
| 11391 | with the fix the make target fails, and the downloaded RPM is still listed in the cache directory | `postfix.log` lines 64-68 |
| 11392 | the tested fix also changed two error paths (net qube, stale policy rule); the revised #102 changes one argument only | `pre-qubes.log`, `post-qubes.log`, `test_qvm_create_windows_qube.sh`; `proofs/QubesOS__qvm-create-windows-qube__102-revision/README.md` |
| 3437 | the record backs our comment of 13 Dec 2026 (id 7664436710); andrewdavidwong then labelled the issue `affects-4.3` (2026-12-13T15:17:56Z); no reply since | `done/IF10-3437-comment.md`; GitHub API (comments, events) |
| btrfs | "Nothing was posted upstream by this check" was stale: it became QubesOS/qubes-issues#11413 on 14 Dec 2026, whose body links this page | `done/EXP-U25-btrfs-devices-file.md`; snapshot body of #11413 |
| btrfs | QubesOS/qubes-anaconda-addon#31 by jayeshv18, opened 16 Dec 2026, open, proposes the installer fix; not built or tested here | GitHub API; the #11413 body |
| linux-utils 156 | open at head `11ba3658`, whose tree `04cb1399` is the branch the page describes (the live tests used packages from the earlier tree `11e4dbf9`, which the page shows builds the same library); labelled Low priority | GitHub API (commit), `docs/submissions.md`, the page itself |
| 484 | revised on 16 Dec into three commits; the revised record runs the size limit live (300000-byte copy refused) | snapshot commits; `proofs/QubesOS__qubes-manager__484-v3/README.md` |
| fw-apply-ok | `main` at `a12e503` (16 Dec) has no change to `qubesmanager/firewall.py` since 55a87fe | upstream clone |
| 10433 | merged as #486 at 2026-12-16T20:55:37Z; marmarek closed #10433 as completed at 20:55:39Z; the two merged commits (tree `41c8d2aa`) hold exactly the tested change | GitHub API; upstream clone: the folder's patch applied to `55a87fe` gives the files of `be9d844` byte for byte (`checks/treecmp.sh`) |
| 10996 | merged as #485 at 2026-12-16T20:55:38Z; marmarek closed #10996 at 20:55:39Z; the two merged commits (tree `8c730e3f`) hold exactly the tested change | GitHub API; upstream clone: the folder's patch applied to `55a87fe` gives the files of `37b2732` byte for byte (`checks/treecmp.sh`) |
| 5554 | the commit went out as QubesOS/qubes-manager#487 on 14 Dec 2026; marmarta closed it unmerged on 15 Dec (16:11:43Z), found the description and the code comment unreadable and asked that a person rewrite them before a reopen; still closed | `done/EXP-U14-VER-R2-qm-strict-reset-5554.md`; GitHub API (events, comment) |
| 5554 | a later live check found that with the commit a device that replaces another at the same port inherits its choice; the page names this as not covered and says the log isn't published | `work/RESUBMIT-V3-manager/PR-487/FACTS.md`, `HOLD.md` |
| 5554, search | the strict-reset and search code is unchanged on `main` at `a12e503`; the only change to `settings.py` since 55a87fe is the #485 fix in `clear_threads()` | upstream clone (`git diff 55a87fe origin/main`) |
| 9279 | "Patch commit (unsigned, ready to sign)" was stale: it went out as QubesOS/qubes-mgmt-salt-dom0-qvm#43 on 13 Dec 2026 ("Related to" #9279), revised on 16 Dec | `done/EXP-U17-ver-04-qubes-mgmt-salt-dom0-qvm-9279.md`; snapshot head `3090163f` |
| 9279 | both packages print `Result: None` and `Succeeded: 1 (unchanged=1, changed=1)` with the same predicted change; the base's `Result: None (unchanged=1)` merged two lines, and its stock column read as if the stock run showed no diff | `before-stock-4.3.8-1.txt`, `after-patched-4.3.8-3.u17.txt` |
| dvm-appmenus | the base said "render tests in Fedora 41 container", but `before-render.txt` shows pytest 9.2.0 with Python 3.12.3 in a host venv; the `group.info` output is not in the folder; the stock one-member value comes from reading the template | `before-render.txt`, folder listing |
| sys-gui-gpu | "Patch commit (unsigned, ready to sign)" was stale: the patch was held on 13 Dec and not sent (no security impact shown, a policy consistency change, no user report) | `held/EXP-U17-rev-03-sys-gui-gpu.md`, `held/EXP-U17-ver-03-sys-gui-gpu.md`; marmarek on #11367 (comment 7616750196, GitHub API) |
| sys-gui-gpu | the base table said the stock package allowed `sys-gui-gpu` as an answer, but the stock log doesn't evaluate that answer | `before-stock-4.3.19-1.txt` |

## What I couldn't verify

- 5554: the live log behind the same-port replacement limit (`2a-pr-head.log` of an earlier lane) is not published; the page cites the public fact sheet and says so.
- 11380-11381: what `test_frontend_shutdown_clears_attached_webcam_cache` covers beyond its name; the page says "by its name".
- 11392: what the repository labelled `Arkenoi` in `upstream-signature-checks.log` is; the page quotes the label.
- 11389-11390: whether v2 of the pillar fix equals the first head of #101; the page doesn't claim it.
- dvm-appmenus: the `group.info` output of the live check; it is not in the folder, and the page says so.
- The test model of the 22 pages without a models section; their closing sentence says "AI agents" rather than naming one.

## Council

| Round | Kind | Critic (model that answered) | Result |
|---|---|---|---|
| 1 | prose, the whole `docs.patch` | GPT 6.3 Astra, cut and reader | clean: 61 cuts (2 not found), 0 open reader points |
| 2 | prose, with the interdiff since round 1 | GPT 6.3 Astra, cut and reader | clean: 35 cuts (2 not found), 0 open reader points |
| 3 | prose, with the interdiff since round 2 | GPT 6.3 Astra, cut and reader | clean: 34 cuts (1 not found), 0 open reader points |

Every cut and reader point is answered in each round's `RESPONSES.md` (`COUNCIL/DOCS-PROOFS-08-A2/round-<n>/` on the lab host): accepted, accepted with a change, or rejected with the reason. Rounds 1 and 2 led to four and five fixes from the reader's questions, so each was followed by another round. No round-3 cut was applied, to keep the reviewed text.

Four one-line edits came after round 3. Each brings a sentence back to its evidence:

- settings-search-prohibit-start: "a bracket or a parenthesis" became "an opening bracket or parenthesis", in answer to the round-3 reader's question. The tests typed `[` and `(`, the base said "`[` or `(`", and a lone `]` raises no dialog.
- dvm-appmenus-group-info: the KSM state of the live check, "KSM on at L0" on the base page, is back, as "with KSM on in the host. Nothing here depends on timing or memory." A keyword comparison of each base page with its rewrite (`checks/keywords.py`) found that the rewrite had dropped it.
- linux-utils 156: "the tree tested here" became "the branch described below". The page says that the live tests used packages from the earlier tree `11e4dbf9`. Round 2's reason for rejecting cut 19 was wrong for the same reason.
- settings-pci-strict-reset-5554: "asked for a rewrite before a reopen" became "asked that a person rewrite them before a reopen", which is what the maintainer's comment asks.

The exact interdiff is `notes/interdiff-r3-final.diff` (8 changed lines). No fourth round ran, because council.py stops after round 3 unless the orchestrator writes GRANT-ROUND-4. A judge can check the four lines against their sources, or grant a fourth round to have them reviewed: `python3 /srv/lanes/council.py --item DOCS-PROOFS-08-A2 --round 4 --kind prose --repo faycalbaklouti/qubes-os-security-lab --author anthropic/claude-opus-5-5 --context <lane dir>/notes/interdiff-r3-final.diff <lane dir>/docs.patch`.

`council.py` ran with `--author anthropic/claude-opus-5-5` instead of the `claude-fable-5-2` in the brief, because the lane rules say to name the model the lane actually ran on. The two context screenshots of 11379 had the same file name in round 1, so the critic saw only the after render there; rounds 2 and 3 got distinct names.

## Models

| Step | Model |
|---|---|
| Reading, fact checks, page text, tables, check scripts, the edits after each round, this summary | Claude Opus 5.5 (`PI_MODEL=claude-opus-5-5`; all 233 assistant messages of this session when this summary was written are `anthropic/claude-opus-5-5`, no refusal fallback) |
| Council rounds 1 to 3, cut pass and reader test | GPT 6.3 Astra |
| Renders and checks | `render_md.py`, Playwright, `style-check`, `guard.py` and `measure_tables.py` from DOCS-PROOFS-07, this lane's `checkpage.sh`, `cells.py`, `keywords.py` |

Fable 5.2 wasn't used: the writer gate had moved writing to Opus 5.5 when this lane started (`family.note`, 2026-12-18T04:10:57Z). The closing sentence of each page names Claude Opus 5.5 as the writer and GPT 6.3 Astra as the reviewer of the rewrite. The four one-line edits after round 3 are the only text GPT 6.3 Astra did not see.

## Follow-ups outside this lane

- 11387: the base page listed `build/` files that are not in its proof folder. A copy of the build script and the ebuild diff is in `work/QI-fix/proof/QubesOS__qubes-issues__11387/build/`, and the page links it. Copying them into the proof folder would make the record complete; files weren't moved here.
- 5554: the live log behind the same-port replacement limit (`2a-pr-head.log` of an earlier lane) is not published. The page cites the public fact sheet.
- 5554 and search-prohibit-start: verbatim blocks of the base pages carry the lab qube name `e2e-u14-hvm`. They stay byte for byte here; the pipeline could re-scrub those logs.
- Two links point into the tracker's public `work/` mirror, whose folder names are lane names: the 11387 build copy (`work/QI-fix/...`) and the 5554 fact sheet (`work/RESUBMIT-V3-manager/...`). The link texts don't show them, and published proof pages already link `work/` folders the same way (`work/REBASE-1006/...`). Copying the two files into the proof folders would remove those paths.
- The protected "Models used for each step" sections carry internal record names (`RESUBMIT-ATTRIB`, `SEC-KIND-XFAM`, "orchestrator"), which the style checker flags. The pipeline that writes them could leave those out.

