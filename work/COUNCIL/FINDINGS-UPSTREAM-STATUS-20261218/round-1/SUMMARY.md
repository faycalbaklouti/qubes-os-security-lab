# Council FINDINGS-UPSTREAM-STATUS-20261218, round 1 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs.patch: openai/gpt-6.3-astra | 22 cuts applied, 0 not found | - | - | 47 s |
| reader docs.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 34 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs.patch

Cut text: `/srv/lanes/council/FINDINGS-UPSTREAM-STATUS-20261218/round-1/cut-docs.patch` (22 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "This page lists the confirmed security findings of this audit that are not fixed upstream yet, highest priority first, with what each project has done about them." WITH "The audit's confirmed security findings still open upstream appear first, by descending priority, with each project's response."
- REPLACE "It was last checked on 18 December 2026 at 02:13 UTC against GitHub, the mailing lists and their archives, the mail of this audit and the code of the projects." WITH "Last checked on 18 December 2026 at 02:13 UTC."
- REPLACE "The fixed findings follow at the end." WITH "Fixed findings come last."
- REPLACE "Priority is the `[kind:priority]` tag of the report." WITH "Priority comes from the report's `[kind:priority]` tag."
- REPLACE "Findings mailed as security reports on 10 to 12 December, before the tags existed, and the reports of 16 December that the Xen security team classifies itself are listed as not rated." WITH "The security reports mailed on 10 to 12 December predate the tags and are unrated, as are the 16 December reports the Xen security team classifies itself."
- REPLACE "The Qubes Forum guides are not rated either, because they get courtesy notes instead of tagged reports." WITH "Qubes Forum guides are unrated because they get courtesy notes instead of tagged reports."
- REPLACE "We sent two pull requests that night. Neither has been reviewed yet." WITH "Both pull requests we sent that night await review."
- REPLACE "We turned [QubesOS/qubes-core-admin#1029] into those tests that day and asked him what a Windows test should expect." WITH "That day we converted [QubesOS/qubes-core-admin#1029] to regression tests and asked what a Windows test should expect."
- REPLACE "That evening ben-grande said the draft still misses his original concern: a failed detach can also break the loop." WITH "That evening ben-grande said the draft still overlooked that a failed detach can also stop the loop."
- REPLACE "We revised the draft that night, so an error on one qube no longer stops the loop." WITH "In that night's revision, an error on one qube no longer stops the loop."
- REPLACE "We also asked him whether a failed detach should block that qube's traffic through the old net qube." WITH "We asked whether a failed detach should block that qube's traffic through the old net qube."
- REPLACE "We sent the fix as a pull request on 17 December." WITH "We opened a fix PR on 17 December."
- REPLACE "Its first CI run failed on a DNS error while the runner pulled a container image." WITH "Its first CI run failed on a DNS error while pulling a container image."
- REPLACE "Outside CI, the packages from that run install without errors" WITH "That run's packages install cleanly outside CI"
- REPLACE "The report to the Xen security team is being rewritten and hasn't been sent yet." WITH "We're rewriting the report for the Xen security team."
- REPLACE "For each of these guides, a courtesy note for its thread is drafted, and the audit's owner will post it, as they decided on 17 December." WITH "A courtesy note is ready for each thread. On 17 December the audit's owner decided to post them personally."
- REPLACE "The Qubes Forum WireGuard guide with a namespace kill switch" WITH "The WireGuard guide with a namespace kill switch"
- REPLACE "The Qubes Forum OpenVPN guide says a Qubes firewall setting can prevent DNS leaks, but that setting always allows DNS and ping." WITH "The OpenVPN guide says a Qubes firewall setting can prevent DNS leaks, but it always allows DNS and ping."
- REPLACE "The Qubes Forum `sys-dns` guide promises encrypted DNS, but on Qubes OS 4.2 and later the qubes behind it still send DNS queries in cleartext." WITH "The `sys-dns` guide promises encrypted DNS, but on Qubes OS 4.2 and later the qubes behind it send DNS queries in cleartext."
- REPLACE "A later reply's nftables rules work at first, but not after the net qube of `sys-dns` is set to none and back." WITH "A reply's nftables rules work until the `sys-dns` net qube is set to none and back."
- REPLACE "The Qubes Forum guides were checked on their threads for edits and new replies." WITH "We checked the Qubes Forum threads for edits and new replies."
- REPLACE "The xenbits.xen.org web pages showed a bot check, so the Windows PV driver repositories were read over git." WITH "A bot check on xenbits.xen.org meant we read the Windows PV driver repositories over git."

### Reader

1. This is the audit's upstream status report as of 18 December 2026 at 02:13 UTC. It lists 104 confirmed findings by priority and tells readers which projects have responded, which fixes are in progress, and which findings are fixed.

2. Readers of the previous report would miss three findings: a Xen crash affecting x86 PV guests and two Qubes Forum guides that can leave users' DNS queries exposed. They would also miss recent work on the HVM networking and ZFS fixes.

3. It adds those three findings, raises the number awaiting a report from one to four, updates the HVM and ZFS entries, and corrects several links. It explains why the forum findings are unrated and who will notify the guide authors.

4. The page uses the priority tags on upstream reports so readers can find the highest-priority unresolved findings first. Forum guides have no such tags because their authors receive courtesy notes instead.

5. How was the Wyng issue checked? Its link now points to Codeberg, but the methodology says every linked issue and PR was read through the GitHub API. I'd also check that the counts match the entries, that the three new findings were still unreported at the stated time, and that the ZFS proof supports the claim about installing the failed CI run's packages.

6. I would have skimmed these sentences:

   - "We sent two pull requests that night."
   - "On 17 December ben-grande requested regression tests and asked that the pre-set handler stop detaching the old net qube."
   - "We turned [QubesOS/qubes-core-admin#1029] into those tests that day and asked him what a Windows test should expect."
   - "That evening ben-grande said the draft still misses his original concern: a failed detach can also break the loop."
   - "The xenbits.xen.org web pages showed a bot check, so the Windows PV driver repositories were read over git."

7. There is no "Testing and verification" fold. I would read "How this was checked" because the value of this page depends on how thoroughly the upstream status was verified.
