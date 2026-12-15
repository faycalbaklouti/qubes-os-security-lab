# PROSE-AB-OPUS: assumptions per item

Visible words below are from the D6 counter in qubes-description-quality (folds, code blocks and URLs excluded; for the mail, quoted lines excluded too). Comment files have no TITLE/SUBJECT line, because the brief gives one only for PRs, the issue and the mail.

## pr-core-admin-expire-resume (249 visible words)
- The folds are excerpts of the published proof's run files at a66993cb, cleaned of internal labels: no lane build suffix, host or run names, or KSM. The halted test qube shows as `<halted qube>`, and "unit arm" is relabelled "run". The full files are linked from each fold.
- VERDICT.md printed whole once, including section 5, which quotes an earlier draft body; I used only sections 1 to 4.
- No qubes-issues issue exists for this bug (dup check: none), so there is no Fixes/Related line; #999 is named in the unit-test sentence.
- The "stock 4.3.53-1 again" run is in its own fold but not in the visible table, to stay within 250 words.

## pr-doc-connecttcp (248)
- The bare-metal re-run's raw log wasn't among my inputs. The folds use the original live run (poc/L1-connecttcp.txt, same package versions) and the policy-engine output (poc/pol-1.txt), with "ARM n" relabelled "run n". The proof link is the verification lane's 01 README at f2f893d3.
- That example 3 no longer depends on line order is stated as following from both rules being pinned; it isn't quoted as a separate observation.
- The strict Sphinx build isn't mentioned because its log wasn't in my inputs. finding-01/planned-pr.md (an earlier draft) was not opened.

## pr-openqa-artifacts (250)
- Proof folder QubesOS__openqa-tests-qubesos__safe-repo-artifact-unpack isn't in the tracker yet (git log empty), so I linked its expected path on main; replace it with the commit permalink when it's published.
- I read the final patch f6e79b1d (EXP-U46-ver/finding-01/patch/) to describe the change correctly. The folds leave out the comparison run of the withdrawn first patch (PR history), and the case "u46-patch-bypass" is relabelled "symlink-then-unzip-error".
- planned-pr-body.md and planned-pr-title.txt were not opened. The title is the final commit's subject plus the tag.

## issue-template-manager (295)
- Template: "Bug report (Markdown template)", because the tag is [sec:mid].
- The proof folder dom0-fedora41-third-party-fix-gaps isn't in the tracker yet. I linked proofs/dom0-fedora41-third-party-fix-gaps on main (the published name is my guess); replace it with the commit permalink.
- The steps run the proof's own script, because that is what ran (the GUI window was never started). The cause permalink uses qubes-manager main 55a87fe7 from the audited clone, where line 214 was checked (metadata lookup only).
- No fix PR exists yet, so Additional information points to existing-fix/ in the proof folder; link the PR once it exists. The fold drops the trace's first header line (nested-lab/KSM note).

## mail-jan-beulich (105 own words, 196 with quotes)
- 105 own words is over the 80-word reply budget because the mail answers three separate points inline. Each answer is 21 to 37 words, and the quoted lines are verbatim from his mail.
- The file holds only the In-Reply-To header, as asked. Send to Jan at jan@xenproject.org (his SUSE address is going out of use, per LESSONS-FOR-XEN-KITS.md) and keep the Cc list (Andrew Cooper, Roger Pau Monné, Teddy Astie, xen-devel).
- The question for this series asks Jan, who wrote 80589800ae62, whether 1/2 is the right fix. The offer to send 2/2 follows CHECK.md (send only on request), and "hold back non-security fixes" is the commitment CHECK.md and LESSONS describe.

## comment-11414 (77)
- I used f01/pr-body.md (a listed input) only for #1033's scope (callers without backup-restore-mgmt, normal restores included, are unaffected), assuming the posted #1033 body says the same.
- marmarek quoted our Expected line, so the comment narrows it instead of editing the issue body. "I'll close this and the PR" assumes our account closes both if the maintainers call it intended.

## comment-11352 (80)
- Every number is on the linked counts page (fbb956ee). The page links an existing reply of ours on #11352, which I did not read.
- A manual restart of qubes-firewall (this issue's own topic) is left out, because the counts page doesn't cover it.

## reply-1006-ben (66)
- Per REBASE-1006/SUMMARY.md, the commit split and the inline question were already handled in our 10 Dec reply. This reply covers only what the revision changed, in two sentences (D5.2).
- ben's request for human-written texts is not answered again, because I can't see whether the 10 Dec reply answered it; the shorter commit message and rewritten description are the response here. Post it only after the force-push and body replacement.
