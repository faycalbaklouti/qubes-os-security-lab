# RESPONSES: RESUBMIT-ISSUES-qi-1-11319, round 1

Author of the revision: anthropic/claude-opus-5-5 (the session runs on Opus 5.5 after a Fable 5.2 provider failure). The revised text is `ISSUE-qubes-issues-11319/body.md`, built from `body.src.md` plus a checked excerpt of trace 11 (lines 3-101; the two header lines with the lab banner and the internal test ID are left out). style-check `--kind issue`: exit 0; the one WARN is the title prefix.

Not reviews: `ai-gateway_gemini_gemini-4-neon.md` is one byte and `ai-gateway_gemini_gemini-4-carbon.md` holds only a preamble with no findings. They count as not done and are not named in the model line.

Choice after this round: option A amended, as GPT asked (Fable accepted either): decisive verbatim lines in Actual and one fold of this issue's own stock run, raw file linked in addition. Recorded at the end of PLAN.md.

## openai/gpt-6.3-astra

B1. Grounds come too late; "no time limit" overclaims. Accepted. Sentence 1 is now: "A compromised qube can keep sending traffic through sys-firewall after its temporary firewall access has expired, if qubesd restarts before the expiry." The limit is stated: "The access lasts until the qube's rules are saved again." The user's grant comes in sentence 2, the observation last.

B2. No fold. Accepted. One `<details>` with trace 11 lines 3-101 (packages, setup, restart, listing, QubesDB, ping, workaround, ping filtered); the permalink stays. The post-fix run of an earlier fix version is not included.

B3. Network assumption and overwritten rules. Accepted. The steps say "with a running qube behind sys-firewall whose firewall rules you can replace (here `personal`)" and use `ADDR`, "an address outside Qubes OS that answers ping"; 10.0.2.2 appears only as the value in the recorded run. Steps are numbered: setup, restart, observation.

B4. Authorship record. Accepted in substance. The title stays as first posted, and the original issue (title and body) was written by Gemini 4 Neon (attribution record, item QubesOS/qubes-issues#11319). The body is now a full rewrite by Claude Opus 5.5, so the line says "text by Claude Opus 5.5 (title first written by Gemini 4 Neon)". Finding, verification and the earlier Opus review are as in the record; the review list adds only this council's critics with a valid critique.

N1. Settings sentence mixes action, interfaces and enforcement. Accepted: "Users grant such access with the "Allow full access for" option in Qube Settings." (`settingsdlg.ui` in qubes-manager has that label.) `expire=` is left to the steps.

N2. "the network access it was given for minutes". Accepted: the sentence is gone.

N3. "This was shown on R4.3". Accepted: "I tested a 20-second rule on R4.3 with the stock package: after it had expired, a ping from the qube still got replies."

N4. Expected wording. Accepted: "When the rule expires, sys-firewall blocks new traffic from the qube, so the ping of step 3 fails."

N5. Workaround in a long parenthesis. Accepted, with Fable's caution (see Fable N6): "Workaround: any change to the qube's rules saves them again, and qubesd then updates sys-firewall. In the run, I repeated the `add drop` and `del --rule-no 0` commands of step 1, and sys-firewall then blocked both pings."

N6. "Fix: ... which also shows the run with the fix". Accepted: "Proposed fix, with its own before and after tests: QubesOS/qubes-core-admin#999."

N7. Keep headings, release, excerpt, disclosure; no reboot claim. Agreed; no reboot claim. marmarek's review on #999 is about the code and quotes nothing from the issue.

N8. Title warning. Agreed: unchanged under the brief; recorded.

## anthropic/claude-fable-5-2

B1. `10.0.2.2` exists only on the test machine. Accepted: the steps use `ADDR` (see GPT B3); Actual names 10.0.2.2 as the value used in the run.

N1. "no time limit". Accepted (see GPT B1).

N2. How common. Accepted, after checking `rpm_spec/core-dom0.spec.in` at v4.3.53 (line 207: `%systemd_postun_with_restart qubesd.service`): "qubesd restarts when a dom0 update installs a new `qubes-core-dom0`, and when someone restarts it by hand."

N3. Sentence 2 explains temporary rules. Accepted: one short sentence naming the Settings option; the enforcement point is carried by "through sys-firewall" in sentence 1.

N4, N5. "for minutes", "lists the qube as blocked". Accepted: gone; dom0 "no longer lists" the rule, and Actual says "In dom0 only the `drop` rule is listed".

N6. Attacker role. Accepted: "A compromised qube".

N7. Passive "This was shown". Accepted (see GPT N3).

N8. Workaround as general advice. Accepted (see GPT N5): stated as "any change to the qube's rules", with the run's commands named as what I used.

N9. Steps unnumbered, line 2 unexplained. Accepted: numbered groups with one line of purpose each; `add drop` and `del --rule-no 0` are on separate lines.

N10. `visible_ip`. Accepted: `$(qvm-prefs personal ip)`.

N11. Headerless output row. Accepted: Actual keeps the `$` lines of step 3, with the listing header.

N12. Fold or link. Fold added (GPT B2 blocks on it; D3.7), without the two header lines.

N13. Model line review list. Accepted: Gemini 4 Neon's empty critique is not counted; the list is the earlier Opus review plus GPT 6.3 Astra and Claude Fable 5.2.

N14. `qubesd` formatting. Accepted: plain `qubesd` in prose throughout.

N15. Title. Out of scope for this lane; recorded in SUMMARY.md with your suggested title.

N16. Checked items. Agreed. The cause sentence now links `qubes/firewall.py` at v4.3.53 (commit 16d5a73, lines 528-640: `load()` sets no timer, `save()` calls `call_later`). The checker's detectors ran on aws2 for this revision.
