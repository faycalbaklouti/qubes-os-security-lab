# Round 5 (arbiter) responses (SEC-KIND-XFAM-grounds)

Round 5 was the arbiter round after four rounds (`--question`: which side the maintainers would take on each open point). Result: openai/gpt-6.3-astra blocking (6 points), ai-gateway/gemini/gemini-4-neon blocking (3), ai-gateway/gemini/gemini-4-carbon "ready after the non-blocking changes", anthropic/claude-fable-5-2 returned no critique (its answer held only a routing line), so it is not counted. The council skill allows no fifth regular round, so every point is answered here and followed as decided below. Where the critics disagreed, the description skill's rules and the maintainers' evidence decided, and the user's standing rules where they speak to the point.

Final texts: TEXTS-final.md (generated from final/*.json). Checker after the changes (check-report.json): none of the 25 edits adds a FAIL class, `security-grounds` passes on all 25, and the only WARN on new text is `lead` on arkenoi/qubes-win-idd-driver#10 and #11 (the qube name `win-idd-mgmt` in backticks, as in the rest of those bodies).

## openai/gpt-6.3-astra

Blocking:
- B1 checker exception: accepted in part. Every `internal` hit was inspected (work/internal_details.py). Real leaks are removed in this edit: the lab path (now `<run dir>/`) and the cloud provider name in QubesOS/qubes-issues#11372's folds, and Whonix/onion-grater#16's "Whonix <version> gateway", which the checker read as an IP address. Rejected for the rest, with reasons: the `Models used:` line (the user's rule in /srv/lanes/AGENTS.md says "existing items get the line in the rework", and each item's model list must come from its own lane records); `headings` in five PR bodies (a whole-body restructuring); lab qube names inside verbatim traces (renaming them changes the commands shown, for example `qvm-ls --raw-list | grep -c e2e-u12v`, and D2.6 asks for the exact commands and output; an intermediate version renamed them and was reverted for this reason); "KSM off" and "nested" notes (true test-environment facts that the lab rules require). Neon and Carbon took this side. All of it is in REWORK.md.
- B2 #543 proof: accepted. REWORK.md now names the modified restore disposable. QubesOS/qubes-core-admin-client#543 and QubesOS/qubes-issues#11358 are held (`hold_until`): the README line is given verbatim, and the same PATCH replaces #543's proof permalink commit.
- B3 #11364 title: accepted. "qubes.OpenInVM runs batch files in Windows qubes with Qubes Windows Tools [sec:mid]". The body keeps the shared `ShellExecuteExW("open")` explanation and the Wine `.exe` result (Neon's opposite view is answered below).
- B4 AEM: accepted and taken further. QubesOS/qubes-antievilmaid#49 and QubesOS/qubes-issues#11382 move to needs evidence and get no edit. The AEM README says of copied or stolen AEM media "Otherwise, it's game over", and the Qubes AEM page has each user choose between protecting dom0 from a potentially malicious USB drive and protecting the system from evil-maid attacks. The run relabelled the user's stick in a Fedora VM with an emulated TPM. Missing: a run where the attacker has the laptop but not the stick, on a real dom0 boot (VERDICTS.md).
- B5 grounds after the first paragraph: accepted. The paragraph now opens every body (D4.1): the first paragraph of "### Brief summary" on qubes-issues and the first paragraph elsewhere. The old lead follows as the technical cause. Issues open with plain prose; PRs keep the `Security grounds:` label.
- B6 component prefixes: accepted for the five titles this edit changes (QubesOS/qubes-issues#11363, #11364, #11386, #11387, #11392). #11391 gets no edit at all.

Non-blocking:
- Scope and edit mechanics: agreed, unchanged.
- Security versus priority: agreed; labels stay with the maintainers.
- Placement on the five non-template items: done; the look-ahead frames are gone, and Whonix/onion-grater#15 states the cause directly.
- win-idd-driver #10 and #11: accepted in substance: "can get a shell in another qube and images of dom0 windows" (one control verb for both effects). The optional-testbed scope now sits only in the next paragraph, which removes Neon's duplication.
- onion-grater #15 and #16: accepted: "can read the Tor events that show which onion services the other workstations on the same gateway publish and look up"; "Proposed fix: #16." stays.
- Windows wording: "Only Windows qubes with the optional Qubes Windows Tools are affected." accepted. "The target Windows qube" rejected: "another qube, the Windows qube" says that the effect crosses from one qube into a different one.
- core-admin#1015 and #11372: accepted in substance: "untrusted content opened in a preloaded disposable can bypass firewall rules that the user added to the disposable template after the disposable was preloaded"; the table cell reads "all 3 answered".
- split-ssh: "keys in the vault qube" rejected for the same boundary reason; the lifetime comparison stays; the post-fix timings stay because they are the result with the fix; the proof wording and both permalinks (#3 and #11396) are in REWORK.md.
- core-agent-linux #714 and #715: accepted; #715's subject is the compromised qube, and the disposable exception follows the confirmation sentence.
- builder-gentoo#15 and #11386: accepted: the first sentence states the effect ("make the build extract a modified stage3 as root"), and "neither R4.3 template repository lists one".
- gentoo#41 and #11387: accepted ("can make a Gentoo template build use an older signed version"; "net qube"). Replacing the old comparison rows needs the current run's numbers in the table, so it stays for the rework; the edited sentence already says the rows come from an earlier version and links the current record.
- #102 and #11392: accepted: "so I expect a commit signed with a key added there to pass the new check. I didn't test that case."
- #11358 and #543: accepted in substance: "The attack needs a restore with `--paranoid-mode`, the mode meant for untrusted backups, which is off by default." The repeated result in Additional information stays for the rework.
- dispvm-fetch: accepted: "Proposed fix: #2."
- Mirage#239: already first person ("I ran it end to end on Qubes OS 4.3.2.").
- Repetition, folds and evidence: issues now state the result once ("Reproduced ..."); PR paragraphs keep "Shown:"; the diary notes are in REWORK.md.

## ai-gateway/gemini/gemini-4-neon

Blocking:
- #543 proof link, REWORK.md line and judge-written prose: accepted, as in GPT B2. The README line is given verbatim, so the judge commits it without writing prose.
- Framing openers, PR order and stale PLAN.md: accepted for the frames, the duplicated testbed scope on #10 and #11 and the PLAN.md sync. Not followed for PR #11's order: D4.1 asks for the grounds "before any code name", and D2.1 asks sentence 1 for the user-visible problem without code names, which the grounds sentence is. "Fixes the two optional testbed-kit bugs reported in #10:" follows it directly, so both stay within the first two paragraphs.
- Uninspected `internal` FAILs: accepted. Every hit was inspected; the real leaks are fixed (see GPT B1); lab qube names, KSM and nested notes wait for the rework, as you proposed.

Non-blocking:
- split-ssh S6: done (units spelled out; the refused keys and the timed key in separate sentences).
- #11387 "NetVM" and the heavy subject: done ("net qube"; "If a template has ... a net qube based on it forwards traffic that the firewall rules should drop.").
- #10 title: done ("Testbed policy lets win-idd-mgmt open a shell in another qube and capture dom0 windows [sec:low]", no prefix); `win-idd-mgmt` is in backticks in every new sentence.
- #21, #11363, #11364: done; the prompt detail is its own sentence on all four, and #11364 says the prompt doesn't show the file name.
- #543 and #11358 pronoun and S6: done.
- #715 phrasing: done.
- AEM spelling and subject: moot, no AEM edit.
- Label on non-template issues: done, and on every issue (D4.1: "an issue opens its Brief summary with it"; only PRs "may label it").
- REWORK.md and #11364's steps: done. #3 is listed with #11396; the only reproducer line sends `payload.bat`, and no earlier step creates a `.exe`.
- Your choice (3), keep the title prefixes: not followed. D3.3 says "No `component:` prefix ... maintainers set the `C:` label", and the title changes anyway for the tag, so dropping the prefix adds no rename event.
- Your choice (5), keep ".exe and .bat" in #11364's title: not followed. The `.exe` case ran only under Wine, and the title is a claim; the body keeps the shared mechanism, so the batch-file title doesn't suggest a special case.

## ai-gateway/gemini/gemini-4-carbon

- #543 permalink and REWORK.md line 10: done (hold_until and REWORK.md).
- #715 subject and placement: done.
- onion-grater#16 "those events": done.
- #11387 "NetVM" and #239 first person: done.
- #10 item 1 and paragraph overlap: item 1 now says "any qube, for example a vault". The overlap between the new first paragraph and the old lead is listed in REWORK.md; merging them is a whole-body change.

## anthropic/claude-fable-5-2

No critique in round 5 (only a routing line). Its round 1 to 4 critiques are answered in RESPONSES-round-1.md to RESPONSES-round-4.md.
