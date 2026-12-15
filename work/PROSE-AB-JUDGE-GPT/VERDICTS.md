# Blind verdicts for a Qubes OS maintainer

Seven pairs were available. The Template Manager issue has no blind texts or manifest, so it has no score. A and B refer only to the files within a pair.

I checked the supplied facts before comparing the prose. Where a summary disagrees with a run record, I give the observation and its source. The D6 counter ran on each whole file, including its header, inline code, quotations and disclosure. It removes details blocks, fenced code and link destinations. The counts do not decide a winner.

All six PRs have the requested `[sec:low]` tag. All twelve available Qubes texts end with the required disclosure. I list exceptions below. I distinguish literal IPs used in examples or local tests from identifying a lab machine. A trace quoted accurately is not itself a factual error if the tool's label is misleading; the draft still needs to explain the discrepancy.

## 1. pr-core-admin-expire-resume

Winner: B. Visible words: A 260, B 264.

Factual errors, A:

- Lines 3-5 put the software in the only qube named so far, the firewall qube. The client sent the traffic; a separate qube enforced its policy.
- The remaining timer interval is not an upper bound on access. On revert, 187.4 s remained at suspend, QubesDB changed at +187.1 s, and the last UDP packet allowed only by the expired rule passed at +214.9 s. That also defeats the absolute claim about total open time.
- The linked documentation says the firewall *can* fully protect against unintentional leaks. A turns that into a guarantee.
- The table counts only traffic allowed by rule A. Its heading includes all forbidden packets, which would include another 1,293 UDP packets on stock and 4 with the fix after rule B expired.
- Line 36 gives the target rate as the actual rate. The client targeted 10 rounds/s. The patched run recorded only 7 and 49 control packets in the first two 20 s intervals after wake-up. The proof notes that the client slowed down.
- Line 93 says the still-valid rule ended on time. Only its database entry did. Its last UDP packet was 2.9 s late and the nftables change was 3.7 s late.
- Line 160 calls `rpm -V` clean. The logged check excluded bytecode caches and `/var/run/qubes`.

Factual errors, B:

- Line 3 gives the time left at suspend as the duration of enforcement after expiry. That assumes the deadline passes during sleep and ignores the delay after the database update. The reverted run above separates the two.
- Line 23 gives scheduled times as observations. The client targeted 10 rounds/s. The alarm was set for expiry +45 s; actual wakes were +46.4, +47.0 and +47.0 s.
- Line 99 says the baseline poll interval was 5 s. `tools/first-runs/fwlistwatch.sh` sleeps 2 s. The later script uses 5 s.
- Line 512 also calls rule B on time without distinguishing QubesDB from enforcement.

Hard-rule breaks, A: The lead misidentifies the sending qube and leaves the observed result for the table. It prints test IP literals. The folds give a recipe with a symbolic alarm time and selected logs, omit the no-suspend and long-list controls and omit parts of the install, test and lint records. The timing proof omits KSM status.

Hard-rule breaks, B: The folds retain a lab qube's private IP and boot UUIDs as well as test IPs. Several controls share a fold. Some command lines are reconstructions: the state listings on lines 532 and 615 omit the selection filter, and the journal command on line 544 omits the final line limit in `tools/final-run/lib4.sh`.

Evidence: `proof/runs/` summaries, arrival logs and `pcap-check.txt`, `proof/logs/send-rate.txt`, `package-swaps.txt` and `residual-readme.md`. The 191.4/0.9/187.1 s database times and the rule-A counts 1,829/366, 17/4 and 417/83 agree. The capture summaries report tcpdump totals of 3,499 and 4,544; the copied captures contain 3,481 and 4,453. Only B includes that reconciliation.

Reasons:
1. B identifies the client and the boundary, gives the 191 s observation up front, and lets the reviewer compare all three runs. A's wrong actor matters more than B's polling error.
2. A: "software in that qube" (W7) points to the wrong actor; "(closing the lid suspends)" (S11) interrupts the condition; "Forbidden packets that passed" (T7) overstates the count.
3. B: "as long as it had left" (T7) confuses two clocks; "get traffic that its rules forbid past the firewall qube" (S2) separates the verb from its destination; "Packets only it allowed" (W7) makes the reader recover the rule.

## 2. pr-doc-connecttcp

Winner: B. Visible words: A 257, B 262.

Factual errors, A:

- The title promises access to every port on the target. This service connects to TCP listeners on the target's IPv4 localhost address. The body is narrower than the title.
- A stock Fedora 44 app qube "has none" is true only for other services reachable at that address. The linked initial socket listing has two resolver listeners on other loopback addresses.
- The linked bare-metal run is not the same sequence. It lacks the port 631 probe, uses a different policy filename and returns `OTHER-8443`, not `LOCAL-ONLY-8443`. The linked `pol.py` is a different evaluator from the nested `u28pol.py` that printed the fold: it reads different policy paths and formats the decisions differently.

Factual errors, B:

- The link supports the outcome, not the quoted banner or complete sequence. The linked log and its partial nested run say `OTHER-8443`. The displayed `LOCAL-ONLY-8443` and the port 631 decision come from the original nested run.
- The block labelled as commands is an illustrative rewrite. The run script uses helpers, a wait before the client request and actual port arguments, not the displayed `<port>` invocation.

Hard-rule breaks, A: Two guest boot UUIDs remain, along with loopback and wildcard IP literals. The nested trace omits the three guest readiness lines. The linked example 2 and 4 live checks are not folded with the claim about all four examples.

Hard-rule breaks, B: Loopback and wildcard IP literals remain. The command and output extracts omit setup, actual invocations, policy warnings and the other live example checks. Two order checks share the before fold. The security lead defers the observation to "Shown below" rather than saying what passed.

Evidence: `L1-connecttcp.txt` and its run script, `pol-1.txt`, the two rule changes in `firewall.rst`, and the linked `logs/f01-connecttcp.txt`. Both correctly report 444 staying available and 8443 changing from allowed to refused and back. Policy allowed 22 and 631 at baseline; neither was a successful connection. The order of the 445 rule matters with the wildcard.

Reasons:
1. B gives the right scope in the title and explains the argument and lack of a prompt. A gives better commands, but overstates what the rule reaches and misdirects the reviewer to a different evaluator.
2. A: "every port of the target qube" (T7) widens the claim; "has none" (W7) drops the address qualifier; "across the qrexec policy between two qubes" (T6) repeats the boundary.
3. B: "Both rules" (W7) could mean either pair of examples; "It needs a user" (W7) leaves the condition's subject unclear; "Shown below" (T1) postpones the result.

## 3. pr-openqa-artifacts

Winner: A. Visible words: A 261, B 262.

Factual errors, A:

- The report assumes the mirror uses the contributor's pipeline configuration. Project settings were not checked. The author does not necessarily control the pipeline just by opening a PR.
- The claim of the same results on `run_test` exceeds its three cases. That path tested the real qrexec artifact, the database-directory case and the interrupted unpack. It did not repeat the configuration-file or web UI examples in the table.
- The lint fold changes the tested filename from `gitlab_api_revised.py` to `gitlab_api_fix.py`. The line numbers and warning itself agree.

Factual errors, B:

- B states as verified that the mirror runs the branch's own CI file. The finding explicitly leaves that setting unchecked.
- The comment is not the only precondition. The lead says the link moves every file, but moving files requires a writable source directory on the same filesystem. Serving them depends on the deployment. A later caveat about production does not repair the opening claim.
- The `run_test` claim also extends the PR-path results to cases never run there. Only `run_test_pr` has the full two good and eleven rejected cases per revision.
- The proof link does not resolve in tracker `main` at `8def0238`. A staged copy exists, but it is not the page linked.

Hard-rule breaks, A: The first fold prints a container hostname and boot UUID. The proof reference is the literal `<PROOF_URL>`. Both test and lint commands are missing, case and revision labels have been rewritten, and the three CI-path runs share one fold. The logs include loopback URLs.

Hard-rule breaks, B: No working raw-log permalink. Loopback URLs remain. The run and lint commands are missing, a case has been renamed, and the CI-path runs are grouped. The lead reduces several necessary conditions to one.

Evidence: `finding-01/report.md`, verification summary, `openqa-three-arm-e2e.log` and `pyflakes-check.log`. The tested change is `f6e79b1d`, not the first patch. Both include all 48 relevant result rows after label changes. The file held test configuration data. Apache served it; the 403 was the CLI failure. Both real artifacts still published in the PR-path test.

Reasons:
1. A wins on the narrower security claim. B gives useful production caveats and preserves the lint filename, but turns an unverified build setting and filesystem permissions into a single unconditional trigger.
2. A: "move them out of place" (W1) hides the destination; "With it they reach" (W7) piles up pronouns; "with `unzip`, which restores symlinks, into" (S11) splits the action from its destination.
3. B: "symlinks included" (S11) tacks on the key fact; "the only precondition" (W8) erases conditions; "behaves the same" (T7) loses the coverage limit.

## 4. issue-template-manager

Winner: unscored. Visible words: A unavailable, B unavailable.

Factual errors, A: Not assessable. Factual errors, B: Not assessable.

Hard-rule breaks, A: Not assessable. Hard-rule breaks, B: Not assessable.

Reason: `blind/issue-template-manager/` has no `A.md`, `B.md` or `FACTS.md`. The report in the writer brief is not a substitute for either text. No title, six headings, quotations or counts can be checked. This is not a tie.

## 5. mail-jan-beulich

Winner: B. Visible words: A 215, B 197.

Factual errors, A: None. Factual errors, B: None.

Hard-rule breaks, A: None. Hard-rule breaks, B: None. Both use the exact subject and Message-ID, quote Jan inline and disclose assistance. The Qubes footer and title tag do not apply to Xen mail.

Evidence: `jan-mails.txt`, `CHECK.md` and `LESSONS-FOR-XEN-KITS.md`. The 14 December 10:57 attribution, authorship of `80589800ae62`, register indexing comparison and sender-side rejection of 2/2 all check out.

Reasons:
1. B gives Jan a choice between two implementations he can answer directly. It identifies the missing message by number and asks before resending. A is clearer about keeping the resend in the thread.
2. A: "For this series it is: is" (S1) delays the question; "the right fix" (W1) leaves the alternative unstated; "It never left" (W7) requires the quote to identify 2/2.
3. B: "RFC only meant: no Signed-off-by" (T5) sounds clipped; "fine" (W1) is vague; "They, like this reply" (W7) makes the reviewer recover the patches from the quotation.

## 6. comment-11414

Winner: A. Visible words: A 83, B 77.

Factual errors, A: None. The wildcard permits requests to set properties; it does not bypass the property's own validation. The supplied property review supports singling out `default_dispvm`.

Factual errors, B: None on a narrow reading. The patch restricts the restore caller, not normal restores. It still accepts empty values and templates in the same restore. B does not explain this.

Hard-rule breaks, A: None. Hard-rule breaks, B: None.

Evidence: `11414.md`, verification summary for finding 01, and the permission hook and tests for `qubes-core-admin#1033`. The stock and reverted runs read the marker. The patch blocked the outside template but preserved all three control cases.

Reasons:
1. A identifies the expectation as an interpretation, then explains why this property matters. B corrects a claim about every restore that the reviewer did not make. Both writers offer to close before the reviewer asks.
2. A: "No. That sentence" (T4) sounds more categorical than the next clause; "I have no documentation for it" (W7) leaves the referent implicit; "I singled out" (W10) shifts attention to the writer.
3. B: "that line overstates it" (T1) changes the question; "It only refuses values" (W8) obscures the allowed cases; "this lets it give" (W7) blurs the caller and the backup.

## 7. comment-11352

Winner: B. Visible words: A 80, B 80.

Factual errors, A: The six runs show persistent, injected failure, not that this is the only possible leak. The claim that every forbidden packet passed goes beyond the counts: one run has 425 allowed UDP arrivals and 425 and 424 on the two forbidden destinations.

Factual errors, B: The same absolute delivery claim is unsupported. The raw totals establish traffic passed in all six runs, not delivery of every packet sent.

Hard-rule breaks, A: None. Hard-rule breaks, B: None.

Evidence: `startup-shutdown-counts.txt`, `firewall-start-order.txt` and the identical linked counts page, especially the first reverted row (425 + 424 + 85 = 934). The shipped files account for 10 shutdowns, 2 normal starts and 6 persistent failures. No traffic passed during boot up to `qvm-start` returning. The facts support the reference to issue 2248.

Reasons:
1. B gives the observation first, defines the boot interval and names the injected condition. A usefully says the client kept sending. Neither test proves ordering for every possible shutdown.
2. A: "during boot" (W1) lacks a cutoff; "The one leak is a failing start" (T7) implies an exhaustive search; "failing closed there" (W7) leaves the scenario implicit.
3. B: "every forbidden packet passed" (W8) overstates the data; "No connected qube can cause that failure" (T3) omits the local-start reason; "failing closed there is the open request" (S1) buries the reference.

## 8. reply-1006-ben

Winner: A. Visible words: A 58, B 66.

Factual errors, A: None. Factual errors, B: None. Both describe the prepared revision. Neither explicitly claims that it was pushed.

Hard-rule breaks, A: None. Hard-rule breaks, B: None.

Evidence: `1006-ben.md` and the rebase summary. `7b50ef36` is Ben's change. Commit 1 contains the 15 tests passing on main. Commit 2 covers expiry and successful claims. The shorter message, rewritten description and hardware runs are recorded. The inline question had already been answered.

Reasons:
1. A tells Ben how to review the split he requested. B explains why the expiry work is necessary but never says what landed in commit 1. Neither directly answers his request about who writes the prose.
2. A: "with your reboot reservation (`7b50ef36`) kept" (S11) delays the change; "For readability" (T6) adds little; "the description is rewritten" (S3) hides the author.
3. B: "used to release it" (W7) leaves two possible antecedents; "the second commit's message is shorter, and the description is rewritten" (S6) joins separate answers; "for this head" (T6) adds little.

## Results

| Item | Winner | A words | B words |
|---|---|---:|---:|
| pr-core-admin-expire-resume | B | 260 | 264 |
| pr-doc-connecttcp | B | 257 | 262 |
| pr-openqa-artifacts | A | 261 | 262 |
| issue-template-manager | Unscored | - | - |
| mail-jan-beulich | B | 215 | 197 |
| comment-11414 | A | 83 | 77 |
| comment-11352 | B | 80 | 80 |
| reply-1006-ben | A | 58 | 66 |

Overall: A 3, B 4, ties 0. Seven of eight pairs scored; one unavailable.
