# Blind A/B Prose Evaluation (`PROSE-AB-20261214`)

Seven blind pairs were present under `/srv/qubes-lab/runs/completion-20261212/PROSE-AB-20261214/blind/` and judged against their listed source facts and the `qubes-description-quality` / `clear-human-communication` standards. Item 4 from `WRITER-BRIEF.md` (`issue-template-manager`) was not present in `blind/`. Visible word counts use the `qubes-description-quality` D6 script on the body (excluding `<details>` folds, fenced code blocks, URL destinations, and leading `TITLE:` / `SUBJECT:` / `In-Reply-To:` header lines).

## comment-11352

- **Winner:** B
- **Factual errors:** A: none. B: none.
- **Hard-rule breaks:** A: none. B: none.
- **Visible words:** A: 80 | B: 80
- **Language (D0):**
  - A: `"In 10 shutdowns with the client still sending, no forbidden packet passed; nothing was forwarded during boot, and 2 normal starts let none through."` (S6 three-clause semicolon run-on; W7 `"none"` crosses an intervening clause with a different subject); `"The one leak is a failing start: forwarding comes up anyway and every forbidden packet passes (6 runs)."` (T7 omits that the failure was injected; S4 mixes present tense with a past run count; S11 parenthetical); `"No connected qube can cause that failure; failing closed there is #2248."` (S6 semicolon splice).
  - B: `"No forbidden packet got through in 10 shutdowns and 2 normal starts"` (W3 informal phrasal verb `"got through"`); `"No connected qube can cause that failure, and failing closed there is the open request QubesOS/qubes-issues#2248."` (T2 joins threat-model cause and feature request in one clause); `"Counts per run: https://..."` (T3/W1 detached bare-URL fragment instead of an inline link).
- **Reasons:**
  1. B explicitly scopes the 6 failing-start runs as `"with an injected failure"`, while A's `"a failing start ... (6 runs)"` leaves a reader wondering if `qubes-firewall` crashed spontaneously six times.
  2. B names the exact boot boundary (`"before qvm-start returned"`) and release (`Qubes OS 4.3.2`), directly answering ryrona2's start-up ordering question.
  3. A nicely notes `"with the client still sending"` during shutdown and embeds the counts link inline, but two semicolon run-ons and a tense shift make it bumpier to read.
  4. Both texts are accurate, 80 words, and follow every hard rule; B's cleaner scope, concrete boundary, and natural syntax give it the edge.

## comment-11414

- **Winner:** A
- **Factual errors:** A: none. B: none.
- **Hard-rule breaks:** A: none. B: none.
- **Visible words:** A: 83 | B: 77
- **Language (D0):**
  - A: `"That sentence is my reading of paranoid mode, and I have no documentation for it."` (W10 heavy first-person framing across four sentences, though acceptable in a personal concession); `"If that's intended, I'll close this issue and QubesOS/qubes-core-admin#1033."` (W7 broad `"that"` referring to the preceding two-sentence mechanism).
  - B: `"There the backup is untrusted, yet this lets it give the restored qube unprompted disposables of any existing disposable template, private data included."` (W7 stacked vague deictics `"There"`, antecedent-less `"this"`, and ambiguous `"it"` between backup and DisposableVM); `"QubesOS/qubes-core-admin#1033 leaves it alone. It only refuses values set by the paranoid-mode restore DisposableVM."` (W7 adjacent `"it"` / `"It"` switching referents); `"Not for every restore; that line overstates it."` (S6 semicolon splice; T1 misses the actual question).
- **Reasons:**
  1. A directly answers marmarek's `"Is it really?"` with an honest `"No. That sentence is my reading of paranoid mode, and I have no documentation for it."`
  2. A then gives marmarek and `@HW42` the exact design trade-off to judge: why `default_dispvm` was singled out among all properties `85-admin-backup-restore.policy` allows.
  3. B misreads marmarek's question as normal-versus-paranoid restore, never concedes the lack of documentation for paranoid mode, and defends the claim before offering to close.
  4. B's pronoun chain (`"There ... this lets it ..."`) forces a re-read, whereas A reads cleanly like a candid maintainer peer.

## mail-jan-beulich

- **Winner:** B
- **Factual errors:** A: none. B: none.
- **Hard-rule breaks:** A: none. B: none.
- **Visible words:** A: 192 (105 unquoted) | B: 174 (87 unquoted)
- **Language (D0):**
  - A: `"RFC only meant that I can't add a Signed-off-by; I'll put the question first from now on."` (S6 semicolon join); `"For this series it is: is 1/2 the right fix for the loop end in your 80589800ae62?"` (W7/S9 clumsy `"it is: is"`; T5 `"your 80589800ae62"` reads as finger-pointing); `"This reply, like the patches, was written with an AI coding assistant."` (S3 passive voice).
  - B: `"You're right, I should have asked. RFC only meant: no Signed-off-by."` (S6 comma splice; telegraphic colon fragment); `"2/2 never left: my mail provider refused it (sending limit)."` (S11 parenthetical shorthand); `"They, like this reply, come from an automated, AI-assisted audit of the Xen code Qubes OS uses."` (W7 bare `"They"` pointing back into the quote).
- **Reasons:**
  1. B answers Jan's main complaint with a concrete design question on Patch 1 (`PRIMARY_FAULT_REG_LEN` scaling vs. walking by index like `__do_iommu_page_fault()`), while A falls back to a generic `"is 1/2 the right fix ... in your 80589800ae62?"`.
  2. B supplies the Qubes OS automated-audit origin when answering `"such contributions"`, giving Xen maintainers context for their policy decision that A omits.
  3. B names `2/2` explicitly, uses main-clause-first active voice in block 3, and closes with the sender name matching mailing-list norms.
  4. A avoids B's comma splice and explains `"as a reply to the cover letter"`, but B's real technical question and audit context serve Jan far better.

## pr-core-admin-expire-resume

- **Winner:** B
- **Factual errors:** A: none. B: none.
- **Hard-rule breaks:** A: 1 (security grounds paragraph in the first lines omits the required `"what was shown"` slot). B: none.
- **Visible words:** A: 249 | B: 251
- **Language (D0):**
  - A: `"After a suspend, the firewall qube keeps enforcing a temporary rule ("Allow full access for N min" in Qube Settings) past its end, for up to the time it had left, while qvm-firewall list already hides it."` (S6/S11 37-word multi-clause opener); `"Security grounds: software in that qube, which controls only its own traffic, can reach destinations the displayed rules forbid, through the firewall qube, when the system suspends during such a rule (closing the lid suspends)."` (S1/S6/S11 39-word centre-embedded sentence); `"The new unit test fails on main and #999's head, and passes with the fix."` (T2 introduces `#999` with no explanation).
  - B: `"The rule stays for as long as it had left at suspend, while qvm-firewall list shows it as gone."` (T7 slightly less precise than `"up to the time it had left"` for sleeps shorter than remaining rule time, matching the proof README); `"software in a firewalled qube, controlling only its own traffic, can get traffic that its rules forbid past the firewall qube."` (W3 light verb `"get ... past"` and `"traffic"` repeated); `"On wake-up, before any qube is resumed, it now saves the firewall of each qube with expiring rules, which drops the expired ones, updates the firewall qube and reschedules the timer."` (S3 passive `"is resumed"`, W7 bare `"it"` and broad sentential `"which"`).
- **Reasons:**
  1. B satisfies every hard rule including all four security-grounds slots in paragraph 2 (`Shown on Qubes OS 4.3.2: such packets passed for 191 s after wake-up`), whereas A omits what was shown from its security grounds.
  2. B puts all three arms (stock, patched, stock again) in the visible table, notes the rebuilt RPM explicitly, and explains how `#999` differs (`covers a qubesd restart, not suspend`), while A drops `#999` unexplained and omits the revert arm from its visible table.
  3. B folds all five complete traces including a dedicated regression fold (non-suspend expiry and 82-rule vchan-ring test), whereas A omits those two regression checks from its folds.
  4. A has sharper notes on `data-leaks.html`, `Firewall.save()`, and why the nested resume took 29.6 s, but B's complete rule compliance, 3-arm table, `#999` clarity, and shorter opening sentences win clearly.

## pr-doc-connecttcp

- **Winner:** A
- **Factual errors:** A: none. B: none.
- **Hard-rule breaks:** A: none (minor D2.5/D6 #9 note: mentions `"nested run"` in visible text to explain why the folded trace is not the bare-metal log, and leaves guest `boot_id` lines in Fold 1). B: 1 (security grounds paragraph defers `"what was shown"` to `"Shown below on Qubes OS 4.3.2."` and leaves the qrexec policy boundary implicit).
- **Visible words:** A: 242 | B: 248
- **Language (D0):**
  - A: `"a compromised client qube (the page's untrusted), controlling only its own qrexec calls, can connect to other localhost services of the target qube, across the qrexec policy between two qubes."` (S1/S11 parenthetical and participial interruption before the main verb); `"Precondition: the user followed this recipe and the target runs another TCP service; a stock Fedora 44 app qube has none."` (S6 semicolon join); `"The traces below are from a nested run; the bare-metal run is in the [record]"` (S6 semicolon; D2.5 unnecessary `"nested"` mention).
  - B: `"Both rules now use +444, as example 3 already uses +445"` (W7 `"Both rules"` has no antecedent — example 2 was never mentioned); `"It needs a user who followed this recipe and such a service in the target; a stock Fedora 44 app qube has none. Shown below on Qubes OS 4.3.2."` (W7 antecedent-less `"It"` and vague `"such a service"`, S6 semicolon, incomplete grounds); `"Its third example's +445 rule, added below the first one as the page says, never matches, so port 445 reaches the wrong qube."` (S1/S11 mid-clause interruption).
- **Reasons:**
  1. A fills all four security-grounds slots on the spot (explicit qrexec policy boundary and `"a second service on port 8443 answered untrusted"`), whereas B writes `"Shown below on Qubes OS 4.3.2."` and leaves the boundary implicit.
  2. A explicitly names `"Examples 1 and 2"` before saying `"Both"`, whereas B's `"Both rules"` has no antecedent because Example 2 is never mentioned in the visible text.
  3. A keeps exact run commands and honest provenance linking the bare-metal log directly, whereas B paraphrases the commands in Fold 1.
  4. B has more concrete table cells (`SERVICE-444` / `LOCAL-ONLY-8443`), cites `90-default.policy`'s `+22` warning, and scrubs `boot_id`/`nested` cleanly, but A's complete security grounds and clearer antecedents edge it out.

## pr-openqa-artifacts

- **Winner:** A
- **Factual errors:** A: none (uses `<PROOF_URL>` honestly because no published commit permalink existed; minor fold fidelity blemish: relabeled `revised-f6e79b1d` -> `fix-f6e79b1d` and `/tmp/gitlab_api_revised.py` -> `/tmp/gitlab_api_fix.py` inside folds). B: 1 (fabricated a broken, mutable URL `https://github.com/faycalbaklouti/qubes-os-security-lab/blob/main/proofs/QubesOS__openqa-tests-qubesos__safe-repo-artifact-unpack/README.md` that does not exist in the tracker repository).
- **Hard-rule breaks:** A: none (minor fold noise: leaves container ID `host=9734694b1035 boot_id=...` on line 1 of Fold 1, and `<PROOF_URL>` awaits publishing). B: none (broken mutable link counted under factual errors).
- **Visible words:** A: 247 | B: 250
- **Language (D0):**
  - A: `"The trigger unpacks the artifact with unzip, which restores symlinks, into the published directory, then moves repo/'s content up one level."` (S1 centre-embedded relative clause separating verb and destination); `"whoever opens a PR on an allow-listed repository controls its GitLab pipeline, hence the publish:repo artifact. With it they reach openQA server files outside the published directory"` (W6/T5 stiff `"hence"`; W7 bare `"it"`).
  - B: `"whoever opens a pull request on an allow-listed repository controls its pr-* mirror pipeline, which runs the branch's own .gitlab-ci.yml, and so the artifact; the routine openQArun comment of an allow-listed member is the only precondition."` (S1/S6 42-word centre-embedded semicolon compound); `"Both endpoints unzip the artifact into the published directory"` (W7 `"Both endpoints"` lacks a prior antecedent naming `run_test` and `run_test_pr`); `"run_test behaves the same; pyflakes reports nothing new. The production server wasn't tested; its permissions and proxy settings decide which directories are exposed there."` (S6 consecutive semicolon joins).
- **Reasons:**
  1. B fabricates a `blob/main/` proof URL to an unpublished file that 404s in the tracker repository, violating accuracy ("a link that doesn't show what the text says"); by the rubric, A's zero factual errors beat B's error.
  2. A names both endpoints (`run_test`, `run_test_pr`) before referring to them and reports the revert arm in visible prose, avoiding B's dangling `"Both endpoints"` and semicolon chains.
  3. B is otherwise sharper on the `pr-*`/`.gitlab-ci.yml` mechanism, both real artifacts, `pyflakes`, and clean Fold 1 scrubbing, and keeps `revised-f6e79b1d` verbatim.
  4. Even with A's minor fold relabeling and unscrubbed container `boot_id` line, fabricating a nonexistent proof link is a decisive accuracy failure for B.

## reply-1006-ben

- **Winner:** B
- **Factual errors:** A: none. B: none.
- **Hard-rule breaks:** A: none. B: none.
- **Visible words:** A: 58 | B: 66
- **Language (D0):**
  - A: `"Rebased onto main with your reboot reservation (7b50ef36) kept: commit 2 now also balances when a reservation expires and counts a successful claim as a memory request, each with a test."` (S3 passive `"kept"`, W1/S3 metonymy `"commit 2 now also balances"`, W8 `"a test"` slightly understates two expiry tests); `"For readability, the description is rewritten and commit 2's message is shorter; commit 1 still holds only the tests that pass on main."` (S1 fronted prepositional phrase, S3 agentless passive `"is rewritten"`, S6 semicolon splice).
  - B: `"Rebased onto main, keeping your reboot reservation: a successful claim now counts as a memory request, and the postponed balance also runs when a reservation expires, since this PR drops the frequent balances that used to release it."` (S6 39-word four-clause sentence; D1.5 `"this PR drops"`); `"Both changes have new tests; the second commit's message is shorter, and the description is rewritten for this head with the new bare-metal runs."` (S6 three-clause semicolon join; S3 agentless passive `"is rewritten"`).
- **Reasons:**
  1. B explains *why* the postponed balance now runs on reservation expiry (`"since this PR drops the frequent balances that used to release it"`), directly answering the reviewer who wrote the reboot reservation.
  2. B notes that the rewritten description carries `"the new bare-metal runs"` for the rebased code, telling the maintainer the measurements are fresh.
  3. B uses active `"keeping"` and accurate agency (`"the postponed balance also runs"`, `"new tests"`), whereas A writes `"commit 2 now also balances"` and `"each with a test"` (expiry has two new tests).
  4. Both stay within D5.2's two-sentence limit (forcing semicolons in both); A's commit SHA `7b50ef36` and commit-1 reassurance are nice, but B's rationale and re-test notice save ben-grande more review time.

## Final table

| Item | Winner | Errors A | Errors B | Rule breaks A | Rule breaks B | Words A | Words B |
|---|---|---|---|---|---|---|---|
| `comment-11352` | B | 0 | 0 | 0 | 0 | 80 | 80 |
| `comment-11414` | A | 0 | 0 | 0 | 0 | 83 | 77 |
| `mail-jan-beulich` | B | 0 | 0 | 0 | 0 | 192 | 174 |
| `pr-core-admin-expire-resume` | B | 0 | 0 | 1 | 0 | 249 | 251 |
| `pr-doc-connecttcp` | A | 0 | 0 | 0 | 1 | 242 | 248 |
| `pr-openqa-artifacts` | A | 0 | 1 | 0 | 0 | 247 | 250 |
| `reply-1006-ben` | B | 0 | 0 | 0 | 0 | 58 | 66 |

**Overall count (7 items present in `blind/`):** A: 3, B: 4, tie: 0. (`issue-template-manager` from `WRITER-BRIEF.md` was absent from `blind/`.)
