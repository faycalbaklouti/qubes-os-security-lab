# Council ENTRY-XEN-F02-WRITER-20261217, round 2 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut ENTRY-XEN-F02-releasedomain-watch.md: openai/gpt-6.3-astra | 11 cuts applied, 0 not found | - | - | 34 s |
| reader ENTRY-XEN-F02-releasedomain-watch.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 35 s |
| cut README.md: openai/gpt-6.3-astra | 16 cuts applied, 0 not found | - | - | 43 s |
| reader README.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 31 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## ENTRY-XEN-F02-releasedomain-watch.md

Cut text: `/srv/lanes/council/ENTRY-XEN-F02-WRITER-20261217/round-2/cut-ENTRY-XEN-F02-releasedomain-watch.md` (11 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Any qube can learn when each other qube shuts down, and which domid it had, on Qubes OS R4.4 development builds." WITH "A qube learns both the shutdown time and the domid."
- REPLACE "This is rated a low-priority bug (`bug:low`), a privacy and design question for R4.4, with no security impact shown." WITH "This is a privacy and design question for R4.4 (`bug:low`). No security impact was shown."
- REPLACE "So it stays in this tracker, and nothing was sent to the Xen or Qubes OS projects." WITH "It stays in this tracker. Nothing was sent to Xen or Qubes OS."
- REPLACE "On a live R4.4 system, a watcher running as uid 1000 got an event naming the domid of each qube that stopped:" WITH "On live R4.4, a watcher running as uid 1000 received shutdown events naming each domid:"
- REPLACE "The system ran 4.4.1 (Rdevel) in a nested VM." WITH "The nested VM ran 4.4.1 (Rdevel)."
- REPLACE "Upstream meant it. The cover letter of the series is message 01410 of April 2026 on xen-devel. It says that letting guests receive these events" WITH "The April 2026 xen-devel cover letter (message 01410) says letting guests receive these events"
- DELETE "The data is lifecycle metadata."
- REPLACE "If the kind is judged `sec` later, the place to report it is QubesOS/qubes-issues, where the maintainers decide whether R4.4 keeps the R4.3 permission. It isn't the Xen security team." WITH "If reclassified as `sec`, report it to QubesOS/qubes-issues, not the Xen security team. Qubes maintainers decide whether R4.4 keeps the R4.3 permission."
- REPLACE "The problem they solve needs a reused domid, which patch 1011 prevents." WITH "That problem requires domid reuse, which patch 1011 prevents."
- REPLACE "On R4.3 those watches got no events either, so `n0` brings back the R4.3 behaviour." WITH "With `n0`, those watches get no events, as on R4.3."
- REPLACE "The proof page is `proofs/xen__xenstored__r44-releasedomain-watch/README.md`, with the logs and scripts of both runs. It names the model of each step." WITH "`proofs/xen__xenstored__r44-releasedomain-watch/README.md` lists each step's model and links both runs' logs and scripts."

### Reader

1. On R4.4 development builds, any qube can learn when other qubes stop and which domain IDs they had. The note asks whether Qubes should restore the privacy restriction it had in R4.3.

2. A normal user in one qube can observe other qubes’ shutdown times and domain IDs without permission from those qubes. The watcher doesn't receive their names or startup events. No released Qubes version is affected, and no further security impact was demonstrated.

3. No patch has been written. The proposed change would restrict `@releaseDomain` to dom0 again, either in the Xen package or when xenstored starts.

4. Xen added guest access to address a problem involving domain ID reuse. Qubes already prevents reuse, so the original reason for granting access may not apply.

5. I'd ask whether the libvchan client and stubdomain socket proxy still handle peer shutdown correctly without these events. Only qrexec was tested after restricting access. I'd also ask whether Qubes considers shutdown timing private under its threat model.

6. I would have skimmed or skipped these sentences:

   - “It stays in this tracker.”
   - “Nothing was sent to Xen or Qubes OS.”
   - “The nested VM ran 4.4.1 (Rdevel).”
   - “Its `xen` 4.22.0-1.18 package was built from qubes-vmm-xen `9b0525d`, with the stock xenstored.”
   - “It also says the series waited for the watch depth feature, so that a guest can "handle the death of a specific domain in a sane way".”
   - “That lowers the priority, not the kind.”
   - “If reclassified as `sec`, report it to QubesOS/qubes-issues, not the Xen security team.”
   - “A search on 17 December 2026 found no XSA, xen-devel thread, qubes-issues issue or QubesOS pull request about it.”

7. There is no “Testing and verification” section in the rendered text. I'd open the linked evidence to check how the test distinguished shutdown from destruction and what the qrexec regression check covered.

## README.md

Cut text: `/srv/lanes/council/ENTRY-XEN-F02-WRITER-20261217/round-2/cut-README.md` (16 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Any qube can learn when each other qube shuts down, and which domain ID (domid) it had, on Qubes OS R4.4 development builds. It needs no root. A watch program running as the normal user gets a xenstore watch event for each qube that stops, disposables included." WITH "Without root, a qube can learn the domain ID (domid) and shutdown time of every other qube, including disposables, from xenstore watch events."
- REPLACE "The cause is upstream Xen 4.22. Its xenstored lets every domain read the special node `@releaseDomain`, and it sends that node's watch events to every domain that can read it. Upstream made the change on purpose." WITH "Upstream Xen 4.22 deliberately lets every domain read `@releaseDomain` and receive its watch events."
- REPLACE "Whether R4.4 should keep the dom0-only permission of R4.3 is a design decision for the Qubes OS maintainers." WITH "Qubes OS maintainers must decide whether to keep R4.3's dom0-only permission in R4.4."
- REPLACE "Events the watcher got when other qubes stopped" WITH "Events on other qubes' shutdown"
- REPLACE "`r32757` is read access for `DOMID_ANY`, the domid value 32757." WITH "`r32757` grants read access to `DOMID_ANY` (32757)."
- REPLACE "The watcher ran as `user` in the qube `untrusted`, which had domid 10" WITH "The watcher ran as `user` in `untrusted` (domid 10)"
- REPLACE "The watcher logs times from the qube's clock, and dom0 from its own." WITH "The watcher and dom0 use separate clocks."
- REPLACE "The victim, domid 416, shut down, and the watcher got no event." WITH "When domid 416 shut down, the watcher got no event."
- DELETE "It doesn't need it."
- REPLACE "The cover letter of the series that made the change," WITH "The series' cover letter,"
- REPLACE "The documentation in Xen 4.22.0 still says these events go to privileged or SET_PERMS-enabled domains only" WITH "Xen 4.22.0 still documents these events as restricted to privileged or SET_PERMS-enabled domains"
- REPLACE "KSM can't change which domains get watch events, so it plays no part in these results." WITH "KSM doesn't affect which domains receive watch events."
- DELETE "- Any data other than domids and times."
- REPLACE "A rebuilt package. The state after the change is a run-time permission change in dom0." WITH "A rebuilt package. dom0 changed the permission at run time."
- REPLACE "What someone can infer from the times in practice. Nobody studied it." WITH "What someone can infer from the times in practice."
- REPLACE "The table lists the model of each step, counted from the finished assistant messages in the session transcripts." WITH "Counts come from completed assistant messages in the session transcripts."

### Reader

1. On Qubes OS R4.4 development builds, an ordinary user in one qube can observe when other qubes stop and learn their domain IDs. Xen deliberately changed this permission, and the report asks whether Qubes should retain R4.3's stricter policy.

2. Users who expect qube activity to remain private from other qubes can have shutdown times and domain IDs exposed, even for disposables. The report demonstrates no disclosure of names, data or memory contents, and makes no security vulnerability claim.

3. It documents the behavior and compares both releases. Restoring the dom0-only permission at runtime stopped the observed events. No permanent fix is proposed or shipped.

4. The permission change isolates the cause without rebuilding Xen. Upstream allows these events so guests can detect stale permissions. Whether Qubes should give up that functionality is an open policy question.

5. I'd check whether the claim about every other qube is justified by the limited watch range, and distinguish event receipt time from actual shutdown time. Before adopting the restriction, I'd also want to know which guests or stubdomains depend on these notifications.

6. I skimmed these sentences:

   - “Upstream commit [`258263a4fb`] added that.”
   - “KSM doesn't affect which domains receive watch events.”
   - “The logs and scripts are copies of the runs' own files with two edits.”
   - “In the R4.4 log, two lines that described our lab image are replaced by one shortened note.”
   - “The crash log lost a trailing line with the exit code of our remote shell.”
   - “Counts come from completed assistant messages in the session transcripts.”

7. There is no collapsed “Testing and verification” section. The results, environment and limitations are already visible. I'd open the linked R4.4 log to check the evidence behind the permission change.
