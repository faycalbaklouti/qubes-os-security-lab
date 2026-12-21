# Round 1 responses: XEN-QI-2-issue (issue, QubesOS/qubes-issues)

Author: anthropic/claude-opus-5-5. Critic and reader: openai/gpt-6.3-astra. RESULT: clean (0 open reader points).

Final text: /srv/lanes/XEN-QI-W-2/body.md, sha256 d1d22eb2e74db7bbd57ddc417458b9274a195e7f6cf27704a617eb0ba2909e23 (lab host copy: /srv/qubes-lab/runs/completion-20261212/XEN-QI-W-2/planned/body.md). It is cut-body.md with one deleted sentence restored and two skimmed sentences deleted. Each of its 43 sentences appears word for word in inputs/body.md or cut-body.md, so it carries no wording this round didn't review. style-check --kind issue --sec on it: 0 failures, 0 warnings.

## Cuts

1. REPLACE "The precondition is a QEMU compromise first, which isn't demonstrated." Accepted. "The initial QEMU compromise" still says the compromise comes first and wasn't shown; the next sentence keeps how common such stub domains are.
2. REPLACE "Reuse of the freed page wasn't tried for this path." Accepted: the same limit in fewer words.
3. REPLACE the #11325 sentence. Accepted. It keeps the same freed but still mapped condition, the cross-qube read and write, and the live Qubes OS 4.3.2 run, which FACTS.md ("Why sec:high") requires.
4. DELETE "So once a qube compromises QEMU in its stub domain, it keeps read-write access to a freed page that Xen may give to another domain." Rejected; the sentence is restored word for word as the last paragraph of Brief summary. The brief requires the Brief summary to end with what breaks for the user in one plain sentence, and this is that sentence (FACTS.md "What breaks for the user"). Without it the effect on the user is only implied by the boundary sentence.
5. REPLACE the sentence about the staging runs. Superseded: the reader skimmed the replacement and it holds no required fact, so it is deleted (see answer 6 below). "On upstream Xen staging" in Brief summary keeps where it was shown, and the proof page has the commits.
6. REPLACE the Expected sentence. Accepted.
7. DELETE " in the guest". Accepted as applied. The script removed the first occurrence, in Expected, probably not the one in Actual the critic meant. Expected still reads correctly because Brief summary and Actual name the guest, and no required fact is lost.
8. REPLACE the R4.3 evidence sentence. Accepted; it keeps the one limitation (not a live Qubes OS run).
9. REPLACE the two XSA-status sentences. Accepted for the first one; the second ("The latest is XSA-552 (15 December).") is deleted after the reader skimmed it.
10. REPLACE the sentence about the Xen security report. Accepted. The date (16 December) and the security team's acknowledgment the same day stay, and "acknowledged receipt" names who got the report.
11. REPLACE the XSA consequence. Accepted; it keeps the point of FACTS.md that an XSA may not come.
12. REPLACE the #11325 pointer. Accepted.

## Reader, answer 6 (sentences it would skim)

- "Tests used upstream Xen staging at fd1959f8f6 (release and debug) and e1b61f9f54 (release)." Deleted: no required fact (where it was shown stays in Brief summary, the commits are on the proof page), and it had two parentheticals (S11).
- "The same code is in stable-4.19 f671f965a5, stable-4.20 fd2ecf4e2b and stable-4.22 59e7e39179." Kept: the brief asks for the upstream status with its refs, and stable-4.19 is the line R4.3 ships.
- "Neither qubes-vmm-xen branch carries an ioreq patch (release4.3 at 60777e8, main at 9b0525d)." Kept: it is the evidence for the two affected releases named under Qubes OS release (D3.7, affected releases).
- "The latest is XSA-552 (15 December)." Deleted: the sentence before it already says there is no fix or XSA as of 21 December.
- The disclosure sentence. Kept; it always stays.

## Reader, answer 5 (what it would check or ask)

- Whether a real Qubes stub domain has the same rights as the test domain: the text answers it (Xen allows both calls to a device model; the test domain got device-model rights through XEN_DOMCTL_set_target; FACTS.md: XSM_DM_PRIV). No change.
- Whether it reproduces on a shipped Qubes build: the text states the limit (source and disassembly of the 4.19.6 build, not a live run). No change; the fact sheet has nothing more.
- Whether a fix for #11325 would cover both paths: not in the fact sheet; left to the maintainers. No change.
- Numbered reproduction steps: rejected. The brief allows only the proof link and the command names under Steps to reproduce, with no exploit steps; the proof page has the procedure.

## Reader, answer 7

No Testing and verification fold: an issue carries none (the fold belongs to PR bodies, D2.6). No change.
