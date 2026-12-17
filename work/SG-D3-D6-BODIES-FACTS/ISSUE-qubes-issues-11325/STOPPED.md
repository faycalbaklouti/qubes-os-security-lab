# QubesOS/qubes-issues#11325: no text, stopped at the writer step (17 Dec 2026)

The writer, /srv/lanes/prose_writer.py, ran twice with the corrected fact sheet (work/ISSUE-11325/FACTS.md on aws2: the new title, the xen-devel report as the pointer for cause and fix, one bold Testing and verification fold, and PROOF_URL for a proof page) and the task in work/ISSUE-11325/writer2.cmd.json. The writer gate named Claude Opus 5.5, so every attempt ran on Opus 5.5.

| run (UTC) | attempts | result |
|---|---|---|
| 02:41:33-02:44:19 | 4 (anthropic and ai-gateway-anthropic routes, two each) | each read the files, then the generation call got 404 "Publisher model ... was not found"; exit 3 (writer2.out) |
| 02:45:06-02:48:40 | 4 (same routes) | the same 404 from other cloud projects; exit 3 (writer3.out) |

Transcripts: /srv/lanes/writer-agent/sessions/--srv-prose-writer-SG-D3-D6-BODIES-FACTS-11325--/ (8 sessions, 02:41 to 02:48).

This is a provider error, not a recorded decline. But it is the same result as the three 16 Dec runs in RESUBMIT-V3-ISSUES-qi-1 (runs 5 to 7, all 404), and the #11413 writer got text on the same routes at 02:42, during the first run. So another blind retry is unlikely to help. I didn't change the facts to get around it, and no other model family wrote the text. Nothing was queued, and the live body stays as it is (sha256 0a94212cd108c361e928b2a2d5cec25619be5801f011ea8474e6fd8ca65c1007).

What a later run needs: one prose_writer.py run that returns text, then one cut-only round. The item also needs a proof page with a README: the current proof is a raw trace file, which models_step.py skips. I didn't create that page, because no body exists yet to link it.
