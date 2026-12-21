# PLAN: XEN-QI-55-edit, issue-edit of QubesOS/qubes-issues#11420 [sec:mid], hold fix

Problem. The pre-judge held the first edit because it was rewritten from the fact sheet alone and lost parts of the live body that FACTS-55 item 5 says to keep: the nine command-level steps, the image-scan output with its legend, the shipped-driver log fold, the win-pv-devel archive URL, and the caveats that the storage qube can't choose which pages it gets and that the victim buffer was never changed. The new body must be the live body with only the four FACTS updates added.

What the reader must learn first. Unchanged from the live body: the Brief summary opens with the security grounds (the compromised storage qube, the `sector-size` entry it controls, memory crossing to that qube, the Windows-qube precondition, what was shown on Windows 11).

Options.
- A. Take the live body (`live-body.md`, from the GitHub snapshot) byte for byte and change only the sentences the four updates need. Write the edit by hand in this lane (Claude Opus 5.5), not with prose_writer.py, which writes from the fact sheet only and would drop the kept parts again.
- B. Run prose_writer.py again with the live body as an extra fact source.
- C. Leave the body and post a comment with the four updates.

Trade-offs. A keeps every kept part exact and makes the diff against the live body easy to check: the judge asked for exactly this. B risks the writer paraphrasing the verbatim parts again. C leaves an outdated release line in the body and notifies every watcher; maintainers prefer edits in place with no "EDIT:" notes (qubes-description-quality D3.8 and D2.9, AGENTS.md "Edit existing posts in place").

Decision: A.

The four updates, all from FACTS.md, and where they go.
1. Qubes OS release: name 4.3.0-1 as the `current-testing` package and say 4.2.2-1 in `current` wasn't tested. Additional information: 4.2.2-1 uses the older `xenvbd` commit `054c2e534d01`, which also re-reads the sector size while the disk is connected, so whether it leaks is unknown; the R4.4 development branch pins the same commit as 4.3.0-1.
2. Additional information: a fixed driver can ship before 4.3.0-1 reaches `current`, stated as a fact about versions, not a request.
3. Additional information: on 21 Dec `xenvbd` master is still `df4cd2c55715` (11 Nov), and the win-pv-devel report of 16 Dec has no reply. The archive URL stays.
4. Steps to reproduce: the Advisory 67 permalink (commit 583df300) next to the proof link. The proof and log links stay at c37a852b, which FACTS.md allows.

One addition beyond the four, open for the critic. D4.1 requires the precondition with how common it is, and the live body doesn't say it: "Windows qubes aren't created by default, and a Windows qube's own disks are backed by dom0" (FACTS.md, Security grounds). It is one sentence in the Brief summary, after the sentence on which qubes are affected.

Disclosure. Keep the live sentence's facts and add who changed the text now, as one sentence: Claude Opus 5.5 added the release and upstream status on 21 Dec, reviewed by the council critic of the prose round.

What stays out. Everything the live body doesn't already have, other than the above: no new versions of the rebuild or reference builds, no Driver Verifier, no source line numbers.

Decision after round 2 (critic openai/gpt-6.3-astra chose A; answers in COUNCIL/XEN-QI-55-edit/round-2/RESPONSES.md): FACTS.md goes to round 3 as context; the fix-before-current fact is worded as a possibility from the package channel ("could"); "the shipped driver" becomes "the driver from 4.3.0-1"; the R4.4 pin names `db1af4dede92`; the untested 4.2.2-1 sentence is split from the source observation; "no public reply" replaces "no reply"; the disclosure names GPT 6.3 Astra as the reviewer of the update.

Council. Round 2 is this plan (`--kind plan`, live body as context). Round 3 is the body (`--kind issue`, live body as context), so the critic can check that only the planned sentences changed. Round 1 was the first, held version.
