# Plan: ENTRY-XEN-F02, `@releaseDomain` readable by every domain in Xen 4.22 C xenstored

## Problem
Xen 4.22 C xenstored gives `@releaseDomain` read access for `DOMID_ANY` (upstream `258263a4fb`), so every domain gets its watch events, and with the watch depth feature a watch on `@releaseDomain/<domid>` names the domain that went away. On a Qubes OS R4.4 development build a qube received `@releaseDomain/9` and `/10` when unrelated qubes shut down; R4.3.2 on bare metal delivered nothing, and restoring `n0` from dom0 stopped the events.

## Fixed inputs (not reopened)
- Kind `sec:low` from the priority judge. Grounds: code in any qube (root shown); qube isolation (shutdown and destruction times plus domids of other qubes); R4.4 development builds, Xen 4.22 C xenstored, default config; shown live on R4.4 with an R4.3.2 control and a source-bound test.
- Duplicate check clean (`logs/dup-check.log`); proof folder `proof-for-publish/xen__xenstored__releasedomain-readable-by-all-domains/` has 0 missing files and 0 style-check warnings.
- Routing verdict: route (a), one patchless mail to security@xenproject.org; a Qubes issue (Bug report template) only if Xen confirms it won't change; the verdict makes submission depend on a non-Gemini check of its "contradiction" claim.

## Facts from this lane's cross-family check (Claude) that bear on the route
1. Both cover letters of the introducing series (xen-devel 2026-04 msg01163, msg01410) give the security reasoning ("doesn't open a security hole, as the only knowledge which can by gathered from that change is that a domain is gone, not that a domain with a specific domid is existing"), say its problem "was discussed by the Xen security team", and say the series waited for the watch depth feature "as with that feature available it is now possible for a guest to handle the death of a specific domain in a sane way". Upstream knowingly gave guests per-domid death events. The verdict's premise, that the cover letter "assumed guests would NOT learn specific domids", doesn't hold.
2. Qubes' record: the XSA table lists XSA-115 as "Yes | QSB-063"; the 2020 fix `190ddd3403` restricted the watches because "they allow to gain information about presence of other guests on the host".
3. `docs/misc/xenstore.txt` in 4.22.0 still says special events go to privileged or SET_PERMS-enabled domains only.
4. The verifier and the verdict say "normal user"; both live runs started the watcher as root.

## D1. Route
- A. Mail to security@xenproject.org, as the verdict says. To stay honest it must quote the cover letter and ask whether per-domid events of unrelated domains reaching every guest were meant. The cover letter already answers that, and the introducing commit covers the behaviour (description skill D4.5: then it isn't a bug for that project). The likely answer is "intended", at the cost of the security team's time, with nothing new for them except a live demonstration on Qubes.
- B. One `[sec:low]` issue on QubesOS/qubes-issues (Bug report template, as the verdict names for this case and as the 17 Dec orchestrator decision set for `sec:low`). R4.4 inherits a deliberate upstream default that reverses part of XSA-115, which Qubes counted as a security issue (QSB-063). Qubes can keep R4.3's dom0-only setting in R4.4, either with one `XS_SET_PERMS` from dom0 after xenstored starts or a `qubes-vmm-xen` patch that drops the permission part of `258263a4fb`; that choice is the maintainers'. The issue carries upstream's reasoning, so maintainers can decide in one read. Xen intended per-domain notifications; whether it will restrict notifications about unrelated domains remains open. marmarek on qubes-vmm-xen#229 says upstream fixes reach Qubes through point releases; that is packaging practice, not ownership of this decision.
- C. Hold for the orchestrator with no text.
- Prefer B for drafting and C for submission: write the B text, and hold it for an explicit routing decision by the orchestrator before anything is queued or posted. If the orchestrator keeps A, the mail gets its own council round.

## D2. Issue content (route B)
- Title, options: "Any qube can watch other qubes shut down through xenstore on R4.4 [sec:low]" or "R4.4: every qube gets xenstore events when other qubes shut down [sec:low]". Prefer the first (D3.3: what the user meets, release last, no component prefix).
- Qubes OS release: R4.4 development builds, `xen` 4.22.0-1.18 tested; R4.3 not affected.
- Brief summary, grounds first (D4.1): attacker (code running as root in any qube; the default user's group access untested), what it controls (its own xenstore connection), boundary (it learns when other qubes shut down and are destroyed, with the domid), precondition (R4.4 default, Xen 4.22 C xenstored), what was shown (live R4.4 plus the R4.3.2 control). Then upstream's reasoning in one sentence with the quote, QSB-063 in one clause, and one question: should R4.4 keep `@releaseDomain` dom0-only, as R4.3 does?
- Steps: four numbered steps using the watcher script from the proof page. Expected: no event, as on R4.3. Actual: `@releaseDomain/9` at shutdown and at destruction.
- Additional information: cause (two permalinks, RELEASE-4.22.0), the cover-letter link, workaround or fix direction (dom0 `XS_SET_PERMS(@releaseDomain, n0)`, tested at run time only), limits (nested VM, root, no HVM qube started after the change). No @ben-grande mention (xenstored and qubes-vmm-xen aren't his areas).
- Bold Testing and verification spoiler, then one plain fold with the decisive lines of R4.4 and R4.3.2; full logs on the proof page (PROOF_URL). The one-sentence disclosure naming the models comes last.

## D3. Left out
The harness details, the UBSan lines and the log-marker note (proof page only), the docs sentence (proof page), guesses about disposables or split-gpg timing (not shown), the "normal user" claim, and the routing debate.

## Choice
After round 1 (GPT 6.3 Astra, answers in COUNCIL/ENTRY-XEN-F02-WRITER-20261217/round-1/RESPONSES.md): B for drafting, C for submission until the orchestrator revises the route with the corrected facts. The text follows D2 with the critic's changes: "can subscribe" instead of "gets"; R4.3.2 with Xen 4.19.6-9 as the observed comparison; both deliveries per domid only if the quoted run shows them; the cover-letter quote and QSB-063 (with its "non-sensitive" wording) in Additional information; a direct link to the watcher script; the run-time `n0` change as an experiment, with the stale-permission trade-off and patch 1011 in one clause; one bold verification fold and one plain trace fold. Per the orchestrator's 22:02Z decision, the proof and the quoted lines come from the Claude re-verification ENTRY-XEN-20261217-ver2, and nothing is queued before its STATUS confirms FINDING-02.

## Outcome (17 Dec ~22:55Z)
The Claude re-verification ENTRY-XEN-20261217-ver2 (STATUS done, 22:47Z) confirmed the behaviour live but rated it `bug:low`: intended upstream design, lifecycle metadata only, tracker note only. Under the orchestrator's 22:02Z decision its verdict counts, and non-security submissions are stopped (user, 14 Dec). So neither route A (mail) nor route B (issue) is prepared, and nothing is queued. The deliverable is a tracker note plus the proof page built from ver2's logs, reviewed in council round 2 (prose, cut-only and reader test) by another model family. If the orchestrator rates it `sec` after all, B is the venue (ver2 and round 1 agree); the issue text would then need its own council round.
