# Council DOCS-ADV-02-3-A2, round 1 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs.patch: openai/gpt-6.3-astra | 35 cuts applied, 0 not found | - | - | 115 s |
| reader docs.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 62 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs.patch

Cut text: `/srv/lanes/council/DOCS-ADV-02-3-A2/round-1/cut-docs.patch` (35 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Most reports in this folder are not security vulnerabilities under the Qubes OS threat model." WITH "Most reports here fall outside the Qubes OS threat model."
- REPLACE "They are still worth fixing: one crash can stop every qube at once, and each hardening gap makes the next bug easier to exploit." WITH "One crash can stop every qube at once, and each hardening gap makes the next bug easier to exploit."
- REPLACE "The other reports describe security problems that miss the bar of [folder `01`][f01]." WITH "The remaining security problems fall short of [folder `01`][f01]'s criteria."
- REPLACE "Two bulletins fix bugs that reports here describe:" WITH "Two bulletins address bugs reported here:"
- REPLACE "For a first look, start with the [plain-English overview][root] or the [tested workarounds][wa]." WITH "Start with the [plain-English overview][root] or the [tested workarounds][wa]."
- REPLACE "Ranked by the rating of each report, then by what an attacker gains: crossing a qube boundary comes before a crash, and a crash before a smaller effect." WITH "Ranked by rating, then by impact: crossing a qube boundary comes first, then crashes, then smaller effects."
- REPLACE "These need software or a setup that Qubes OS doesn't install by default, and each rating applies to the users of that software. The ranking rule is the same as above." WITH "These require non-default software or settings. Ratings apply to affected users, with the same ranking as above."
- REPLACE "These are the 87 reports in this folder on 18 December 2026, grouped by the software the bug is in." WITH "All 87 reports as of 18 December 2026, grouped by affected software."
- DELETE "Rows of the ranked reports above are short."
- DELETE "Two bulletins fix bugs that reports here describe."
- DELETE "That folder also needs a default or very common setup, a live before-and-after run on Qubes OS 4.3.2, and a finished hostile review by both review models."
- REPLACE "Where a newer patch, checked with strict `git am`, replaces an older patch of `patches/`, it is named here. For every other report, the report's own patch is still the newest." WITH "This list names newer patches checked with strict `git am` that replace patches in `patches/`. Otherwise, each report links its latest patch."
- DELETE "It is still worth fixing."
- REPLACE "Every qube window disappears at once when a program in dom0 sets the current desktop number past the end of the desktop's work-area list." WITH "A dom0 program can set the current desktop number past the end of the work-area list."
- REPLACE "It is still worth fixing as a reliability bug: one inconsistent property closes every qube window, and the fix is small." WITH "This reliability bug has a small fix."
- REPLACE "The title-bar issue that was the first part of this page moved to" WITH "The former title-bar issue moved to"
- REPLACE "This page keeps its address so that existing links still work." WITH "The address stays the same for existing links."
- DELETE "A qube that serves a disk or a USB device to another qube can use the bugs fixed here to crash the receiving qube's kernel."
- REPLACE "The two-argument form of the USB detach helper can report success while the device stays attached, and the USB attach helper can report success for an attach that didn't happen." WITH "The two-argument USB detach helper can report success without detaching the device. The USB attach helper can likewise report success without attaching it."
- DELETE "and the standard detach command isn't affected."
- REPLACE "Each item has its own evidence, described above:" WITH "The evidence includes:"
- REPLACE "Whonix 18 and Kicksecure: seven fixes inside one qube for privileged helpers, link confirmation and `bindp` (`setup-wizard-dist`, `tb-starter`, `tb-updater`, `tor-control-panel`, `open-link-confirmation`, `bindp`, `msgcollector`)" WITH "Whonix 18 and Kicksecure: seven fixes inside one qube for privileged helpers, link confirmation and `bindp`"
- DELETE "None crosses a boundary between qubes."
- REPLACE "Each repository has its evidence in its section above, and the kinds of evidence are kept apart:" WITH "Evidence by test environment:"
- REPLACE "The first round made claims that the reviews refuted. They are withdrawn:" WITH "Reviewers refuted these claims, now withdrawn:"
- REPLACE "Two statements of this page are narrower now." WITH "Two claims need qualification."
- REPLACE "The audit's own tests and logs, and the before-and-after traces of the reviewers in their own workspaces, are told apart in each section above." WITH "Each section distinguishes the audit's tests and logs from the reviewers' separate before-and-after traces."
- DELETE "The kinds of evidence were:"
- REPLACE "The Mirage firewall is a third-party unikernel that Qubes OS doesn't ship, which is why this page is in this folder." WITH "This report is here because Qubes OS doesn't ship the third-party Mirage firewall unikernel."
- REPLACE "Heads isn't part of Qubes OS, so there is no Qubes security bulletin for it, which is why this page is in this folder." WITH "Heads is outside Qubes OS, so it gets no Qubes security bulletin and belongs here."
- REPLACE "Several claims of the first audit pass were refuted or downgraded in review, and they are listed under [Corrections](#corrections)." WITH "[Corrections](#corrections) lists the initial claims reviewers refuted or downgraded."
- REPLACE "None of these projects is Qubes OS itself, and none is installed by default, which is why they are on this page and get no Qubes bulletin." WITH "These projects are separate from Qubes OS and aren't installed by default, so they belong here and get no Qubes bulletin."
- REPLACE "Many claims of the first pass didn't survive review, and they are listed at the end." WITH "The final section lists the initial claims reviewers refuted."
- REPLACE "Running the three checks above again should print nothing for the last two." WITH "Repeat all three checks. The last two should print nothing."
- REPLACE "They are still worth fixing, because each one is code that trusts input it shouldn't, in tools that people use around Qubes." WITH "These tools trust input they shouldn't."

### Reader

1. This rewrites advisories 46–65 and the index for findings outside the tracker's main Qubes security category. It explains who is affected, what the tests actually showed, which fixes are available and what users can do in the meantime.

2. Some bugs cause crashes or weaken protections inside one qube. Others break security guarantees that users of optional software rely on, including backup encryption, firewall restrictions and signing confirmation. The text doesn't state what was wrong with the previous documentation.

3. The revised pages lead with the impact and advice for affected users, then give the evidence, limitations, fixes and upstream status. The index ranks reports separately for default installations and optional software.

4. Readers need to distinguish a bug outside the Qubes threat model from a security bug in software they chose to install. The separate rankings and explanations of why reports belong in this folder help make that distinction.

5. I'd resolve three inconsistencies before merging:

   - Advisory 48 says only two bugs were shown outside user-space tests, but the table and detailed results include a third bare-metal test, `0013`, using a test module.
   - Advisory 49 describes a live Whonix test on 16 December, but its evidence table and "What wasn't tested live" section say only the preloaded disposables were tested live.
   - The index says the split-gpg2 vault must accept decryption without asking. Advisory 58 says approving a decryption prompt can also expose the signing key to misuse. Does the workaround in the index adequately cover that case?

6. I would have skipped these sentences:

   > The address stays the same for existing links.

   > This reliability bug has a small fix.

   > They are still worth fixing, because each is a kernel bug on a path that another qube feeds.

   > They are still worth fixing, because people install these packages to prevent exactly this kind of leak.

   > These tools trust input they shouldn't.

   > The table above is sorted by importance instead.

   > That work is in the published files (round 2 PASS).

7. There is no section titled "Testing and verification" in the supplied text. I'd read "How it was shown" and open the relevant proof links, particularly for advisories 48 and 49, because their summaries disagree with the detailed test results.
