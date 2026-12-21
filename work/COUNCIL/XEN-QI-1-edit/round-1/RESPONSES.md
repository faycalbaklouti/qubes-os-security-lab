# Responses: XEN-QI-1-edit, round 1 (issue, QubesOS/qubes-issues)

Author: anthropic/claude-opus-5-5. Critic: openai/gpt-6.3-astra for all four runs (cut and reader on body.md and title.txt). council.py marks a run ok only when every reply came from the assigned model, and all four were ok. RESULT: clean (0 open reader points).

Final text: `cut-body.md` with one sentence deleted after reader answer 6 (below), and `cut-title.txt` unchanged. No cut removed a required fact, so nothing was restored.

| file | sha256 |
|---|---|
| cut-body.md | 6784ad94ea1f3c3a3cd578c54183c8bf3e2d6d2f6412ad6050bd976121cc20cc |
| final body.md (queued as planned/body.md) | f2116934bf6c971bacd80815cc61026aebde9c95ed78f8c0b8ef19d3471a6d34 |
| cut-title.txt = final title | 783d84aa5252383e7f036e6206eb8a682a36ec40932e104f7112cc21a84925fa |

## Cuts on body.md (13 applied, all accepted)

1. "The required QEMU compromise in the stub domain wasn't demonstrated.": accepted. The precondition and its limit both stay.
2. "On Qubes OS 4.3.2 with the shipped Xen, `sys-usb` read and overwrote ...": accepted. The word "live" left this sentence, but Steps to reproduce still says "two live traces", and reader answer 1 still read it as a live test, so no fact needs restoring. The cut brought in "`sys-net`'s", which style-check flags as W12. I kept it; the reason is in NOTES.md.
3. "This breaks Qubes OS stub-domain containment for HVM qubes.": accepted, then the sentence was deleted after reader answer 6.
4. "See the [advisory]": accepted.
5. "two live traces from Qubes OS 4.3.2 under KVM": accepted. It keeps "live" and "KVM".
6. Expected behavior, "The HVM qube loses the mapping when Xen frees the legacy ioreq page.": accepted. Same observable.
7. "As of 21 Dec 2026, Xen has no fix or XSA for this bug (latest XSA: XSA-552, 15 Dec).": accepted. The date and the XSA reference stay.
8. "without checking whether it's still allocated.": accepted.
9. "on an already enabled server.": accepted.
10. "Affected revisions: staging 4d908c5ec8 (18 Dec), ...": accepted. All four branch heads stay.
11. "See xen.git staging, `AGENTS.md` section 5.1.": accepted. The source of the quoted rule stays.
12. "because it lacks a real person's Signed-off-by": accepted.
13. "As of 21 Dec, neither has replied.": accepted. It still covers both the security team and xen-devel.

## Cuts on title.txt

None. The title stays the priority judge's corrected title.

## Reader on body.md

1. Accepted as written. The reader names the effect and both limits: the QEMU compromise wasn't shown, and dom0 code execution needed help.
2. Accepted as written. R4.3 users, the default `sys-net` and `sys-usb`, and R4.4 having the same code all came across.
3. "How the patch prevents the stale mapping" isn't stated, on purpose. This is the tracking issue, not a fix PR. Qubes OS waits for the official Xen fix, and Xen can't take this patch (fact sheet item 3: state these as facts and don't argue for carrying our patch). So the text links the patch and doesn't explain it. No change.
4. Same reason as 3. No change.
5. The reader's checks: the after run is linked as trace 33. The fact sheet gives no after-run observable and no normal-use check, so the text claims neither. The current R4.3 package is named under Qubes OS release. Who will pursue the upstream fix is a decision for the Qubes team, so the text gives the report status and Xen's position as facts. No change.
6. The sentences the reader would skip:
   - "This breaks Qubes OS stub-domain containment for HVM qubes." Deleted. The summary's second sentence already gives the boundary: another qube's page can be read and written. Reader answer 1 shows the point came across without this sentence.
   - "The traces run `m501_remote` and `test_11325`." Kept. The brief requires the names of the commands the proof runs under Steps to reproduce, and they let a maintainer find the run in the traces.
   - "Affected revisions: ..." Kept. It is the upstream status with its refs, which the Qubes team needs to see whether a later fix lands past these heads.
   - "Commit 1c07278d90 ..." and "Commit fefe9682f9 ...". Kept. They are the two recent Xen commits near this code that a maintainer could take for the fix, and the sentences say what they cover instead.
   - "See xen.git staging, `AGENTS.md` section 5.1." Kept. It is the source of the quoted Xen rule (D3.6).
   - The disclosure sentence. Kept: always required.
7. A "Testing and verification" fold belongs to PR bodies (D2.6). An issue uses only the six template headings (D3.2), and the traces are linked under Steps to reproduce. There is no trace fold either: the fact sheet holds no verbatim trace lines, and this lane may not read the traces (noted for the judge). No change.

## Reader on title.txt

1. Accepted as written.
2. "The affected configurations are not stated": a title names the symptom. The body gives R4.3, R4.4 and the default stub domains. No change.
3. and 4. A title states neither. No change.
5. The body answers all three questions: versions under Qubes OS release, the cross-qube read and write in the summary's second paragraph, and the after run in trace 33. No change.
6. None.
7. The summary's second paragraph gives the demonstrated cross-qube access, on Qubes OS 4.3.2 with the shipped Xen. No change.
