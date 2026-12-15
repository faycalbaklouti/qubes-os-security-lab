# Responses to council round 3 (prose), DOCS-PROOFS-04

Author: Claude Opus 5.5. Valid critiques: GPT 6.3 Astra (5 blocking, 19 non-blocking) and Gemini 4 Carbon (0 blocking, 9 non-blocking). Gemini 4 Neon returned an empty answer. Every point is answered below. Fixes are in the pages themselves; no new file, no rename.

## GPT 6.3 Astra, blocking

1. hvm-stubdom-netvm-change, the open-PR sentence. **Accepted, and it was my error.** The base line is 996 characters long. My reading tool clamped it at 768 columns and showed "…", which I took for a literal ellipsis of the base and wrote into FACTCHECK.md as a correction. The page again names #1011, #999, #970, #957, #939 and #791, says they touch `net.py`, and says that of the ten open PRs that touch `net.py` only #1011 and #999 merge with current `main` while the other eight conflict in their own lines, with the log link. Two follow-ups: `factcheck.py` now also checks every `#NNN` reference of the base (it skipped them before), and it finds no other missing reference on the 22 pages. A scan for base sentences whose content words are mostly missing from the new page found no other loss: each flagged sentence is on its page in other words or was dropped on purpose (lab paths, a retitled heading). The false correction is removed from FACTCHECK.md and from SUMMARY.md.
2. features-request-limit, the 24.60 s request. **Accepted.** `bm-cross-20000.log` says the script "sends 20000 new entries", the request took 24.60 s, and afterwards "supported-rpc.* on e2e-u7-a now: 60000". `bm-swap-run.log` says of the next run that the qube's QubesDB "still holds 60000 entries". The page now says: the script sent 20,000 new entries, and afterwards 60,000 were stored for the qube, because its QubesDB still held the entries of earlier runs and the service reads all of them; the request took 24.60 s. That also removes the apparent conflict with "supported_rpc() replaces earlier entries" (Gemini 4 Carbon's first point): the stored set is the requested set.
3. backup-target-vm-hang, the lead. **Accepted.** The lead now says the backup hangs after a source error or a cancel, that both cases ended with an error within 5 s with the patch, and that a full send queue can also hang it, which unit tests show. S2, the out-of-space case, stays in the table as a no-regression check.
4. features-request-events, the lead. **Accepted.** "and the other event listeners in dom0" became "and other dom0 clients of the `admin.Events` API", which is the base's claim ("other `admin.Events` clients"). The widgets limit stays under "Limits of this run".
5. expire-on-resume, the lead. **Accepted.** The lead now says that the firewall qube applied the change 29.6 s after the wake-up and that until then 17 UDP packets and 4 TCP SYNs that the rule no longer allowed still got through.

## GPT 6.3 Astra, non-blocking

- 1011 lead: accepted ("the clone's `accept` rule", "despite the original's `drop` rule").
- 1014 lead: accepted; the exact tags and the merge base stay in the lead's second sentence and the table.
- 1015 "Ping from a new disposable": accepted, now "Ping from the disposable that `qvm-run` handed out".
- 1016 lead: accepted; the slow and the silent case are now separate sentences.
- 1017 "switching back to 4.3.53 is safe": accepted, now "was safe for this dom0".
- 1018 Firefox sentence: accepted, rewritten as one plain sentence.
- 997 "other ports stayed refused": accepted, now "a call to port 5353 stayed refused".
- backup-restore-default-dispvm side effect: accepted, now begins "With the withdrawn change,".
- empty-payload-set results sentence: accepted, now "matched the results of `main` + fix".
- hvm-stubdom-netvm-change-v2 "It starts after": accepted, now "Each capture starts after". The first-version page already says "Each tcpdump window starts after".
- hvm-stubdom-netvm-change "same counts on both builds": accepted; the last windows were 28/0 and 30/0. Now "both builds sent the traffic through the expected net qube in every window", with the exact counts kept in the list above it.
- pci-live-detach "Three small commits fix it": accepted, now says they fix the detach from PV qubes and refuse it with an error for running HVM qubes.
- protect-backup-restore-tags lead: accepted in part: "a compromised GUI domain with restricted global permissions". I keep "GUI domain" rather than "interface qube", because GUI domain is the term of the Qubes documentation for sys-gui and of the formulas the page quotes.
- qmemman-balance-guards lead: accepted; the lead now names the three behaviours first and the harness test second.
- required-block-ro-and-busy: accepted; the lead says the device's read-only state came from `blockdev --setro` (bare-metal/ro-before-stock.log line 10).
- zfs-remove-empty-parent lead: accepted.
- 703 lead: accepted; "a test DNS responder", and the tunnel in its own sentence.
- 704 "observables": accepted.
- features-request-limit title: accepted, now "a large feature request stalls qubesd (live test of an entry limit)"; the service name stays in the body.
- expire-on-resume: accepted. Columns are "1. Stock", "2. Patched", "3. Reverted"; the test systems are "the first" and "the second" test system everywhere on the page, so A and B now only name the two rules; "The row that decides" became "The test checks when rule A leaves QubesDB".

## Gemini 4 Carbon, non-blocking

1. features-request-limit, the 60,000 entries: accepted, see GPT blocking point 2.
2. qmemman-balance-guards lead: accepted, see above.
3. backup-target-vm-hang lead: accepted, see GPT blocking point 3.
4. empty-payload-set: accepted; the branch and commit moved to the end of the first sentence, and "Not covered" is one list again.
5. "The audit" as a third-person subject: accepted. backup-restore-default-dispvm now says "We closed our issue ... We no longer count ... We accept both answers", as the council-cleared status note of CLOSE-11414 did. pci-live-detach makes the finding the subject ("No security impact was found", "No user has reported the problem either") and says "the bare-metal Qubes test hosts". zfs-remove-empty-parent says "when sending fixes without a security impact upstream stopped".
6. qube and domain: accepted for 1014 ("not a real GUI or audio qube"), and its five run steps are now in the past tense, with "Regression check:" opening the regression sentence. Rejected for protect-backup-restore-tags: "GUI domain" is the documentation's term for that qube and the bullet names the setup; "any qube other than dom0" is right there, because the GUI domain is a qube.
7. Identifiers without code spans: accepted. 1016 lists its versions in code spans in a short list and starts the sentence with "Scenario (c)"; empty-payload-set puts `0843cf91` and the sha256 in code spans; features-request-events puts `v4.3.53`, `3bc2c0e9`, `v4.3.36` and `ab82c98` in code spans; backup-target-vm-hang names the three unit tests in one sentence.
8. expire-on-resume grounds as copular sentences, and the KSM definition: accepted. The grounds now have the software in the restricted qube as the subject, keeping network access across the firewall qube's boundary after a suspend. backup-restore-default-dispvm says what KSM changes (timing and memory use) instead of defining it, the same sentence as on the other pages.
9. Model lines without the human reporter: accepted. backup-target-vm-hang now credits "finding by a person (QubesOS/qubes-issues#9739)" and hvm-stubdom-netvm-change-v2 "finding by a person (QubesOS/qubes-issues#6829)", as the first-version page and zfs-remove-empty-parent do.

## Size of the change

docs.patch before this round: 22 files, 1297 insertions, 893 deletions. The round's fixes are sentence-level edits on the 22 pages; the new shortstat is in round 4's context.
