# Round 1 responses (author anthropic/claude-opus-5-5)

Critic for both passes: openai/gpt-6.3-astra. Result: clean, 0 open reader points.

`git diff --shortstat` against base 6395a7678ea9: before this round `5 files changed, 300 insertions(+)`, after `5 files changed, 298 insertions(+)`. Only README.md changed; the four log files are byte-identical to the round-1 input (the cut critic left them alone too).

## Cuts (16)

1. H1. Accepted in part: took "read past its PDPT page". Kept the `Xen:` prefix, because 22 of the 24 READMEs under `proofs/xenproject__xen__*` start their H1 with `Xen` (for example `# Xen: a compromised stub domain can corrupt hypervisor memory ...`), so the tracker's Xen pages list the same way.
2. "The lab reproduced the read on all three boots ...". Accepted as given.
3. "remain unfixed". Accepted with one word changed: "Upstream Xen and Qubes OS R4.3 and R4.4 have no fix yet." The brief asks the page to say there is no fix yet, and the plain verb reads better.
4. "Each of five test arms makes the same 32-bit hypercall twice, changing only one PDPT slot past the fourth." Accepted.
5. "The slot starts empty, then points through ...". Accepted.
6. DELETE "The result changed in every arm:". Accepted; the table shows it.
7. "All four runs agreed: ...". Accepted as a cut of the visible sentence (also reader answer 6). Two facts it carried moved: "The other three runs printed the same console lines." opens the fold, because the fold shows one run's log; and "one run in each of three boots, and a trial run on the first boot" now qualifies the logs sentence, because the page says "all four runs" and `logs/` holds four files.
8. "Only the internal run name and finding numbers were removed ...". Accepted in substance, kept against reader answer 6 (see below), with one accuracy fix: in the file paths the run name was replaced (the lab directory now reads `test`), not only removed. "Nothing else changed." stays: it is the integrity statement for published evidence.
9. "The test observed hypercall results without instrumenting Xen." Accepted.
10. DELETE "The read past the PDPT page then lands in a page the test owns." Accepted; the lead already says the test put one of its own pages after the PDPT page.
11. DELETE "No option is needed on Qubes OS." Accepted; the lead says "by default", and the next sentence says why.
12. "Checked on 21 December 2026." Accepted.
13. "No fixed build was available to test." Accepted in part: "No fixed build exists to test." No fix exists anywhere, and "was available" would suggest one does.
14. "Fallback models took over after refusals or errors." Accepted (kept against reader answer 6, below).
15. "Rechecked the finding and its variants ...". Accepted.
16. "Rechecked the R4.4, R4.3 and upstream code ...". Accepted.

## Reader

1 to 4. The reader's summary matches the page; nothing to change.

5a. "Check that the linked lab notes support the setup claims, host memory placement and KSM." Checked: LAB.md at 5b54687a3200 has the KSM state of the KVM host and of the lab dom0, and the order-1 allocation that makes gfns 0x122-0x123 contiguous. No change.

5b. "Why does the console say HVM while the configuration says PVH?" Fixed: the fold now says "`HVM 32bit` is the name of the test environment, and the domain ran as PVH." (log line 11: `type = "pvh"`).

5c. "Should the remaining disposable qube names in the logs be removed?" Rejected: `disp3020`, `sys-net`, `sys-usb`, `sys-firewall` and the `-dm` stub domains are Qubes OS default names (Qubes itself numbers unnamed disposables `dispNNNN`), not lab names. The scrub removed only our internal run name and finding numbers.

6. Sentences the reader would skim:
   - "All four runs agreed ...": deleted (cut 7).
   - "Only the internal run name and finding numbers were removed ...": kept. The published logs differ from the lab files in five lines each, and a reader who compares them must know which lines and that nothing else changed. Source: PROOF-RULES step 3 ("map them to role names in any excerpt meant for publication (say so in the proof README)"), and the same kind of note in `proofs/xenproject__xen__msix-bare-metal-amd-vi/README.md`.
   - "Before the test, each boot started a qube, ran a command in it and shut it down.": deleted.
   - "The index macro has had this form since 2008 ...": kept. The brief asks which Xen versions have the code; this is the only sentence that covers releases older than the branches in the table.
   - "All steps ran on 21 December 2026.": deleted.
   - "Fallback models took over after refusals or errors.": kept. Four rows of the model table name fallbacks, and without this sentence "a fallback" is unexplained; full model disclosure is a standing user rule (14 Dec).

7. "There is no Testing and verification fold." Rejected as not applicable: that bold fold is the form for PR descriptions (description skill D2.6). This is a proof page, and the brief asks for the decisive lines in one `<details>` fold, which the page has; the fold says what `Test result: FAILURE` means.

Round 2 (prose) reviews the revised README, because it changed after this round.
