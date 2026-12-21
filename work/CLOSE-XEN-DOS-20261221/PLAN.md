# CLOSE-XEN-DOS-20261221 plan

skills loaded: clear-human-communication, qubes-description-quality, qubes-maintainer-review, qubes-submission-council 2026-12-21T13:20Z (writer: Claude Opus 5.5, anthropic/claude-opus-5-5, from PI_MODEL)

Problem: we filed QubesOS/qubes-issues#11433 (stime2tsc timer overflow) and #11438 (vPIC race host panic) today as [bug:mid]. Both are guest-triggered host DoS in upstream Xen, which the Qubes OS threat model doesn't count as a security issue; the user decided on 21 Dec to close them ("Host crashes: Close them") to keep regular Xen bugs off the Qubes tracker.

Facts (checked):
- Neither issue has a comment or a non-us timeline event (anonymous API, 21 Dec ~13:20Z; snapshot 12:59Z).
- Both reported to security@xenproject.org on 2026-12-16 18:55 UTC (ACTIONS.md lines 858-859), patchless, public from the start.
- Proof pages already cited: #11433 stime2tsc-overflow README (primary) and kits README; #11438 kits README.

Options:
A. Close silently (state_reason not_planned). Cheapest, but leaves maintainers wondering why an issue filed hours ago vanished.
B. One or two plain sentences: why it's closed (DoS in upstream Xen, not a Qubes security issue), where it lives on (Xen security team since 16 Dec, our proof page), then the disclosure. Chosen.
C. Longer note with the Xen XSA outlook and a promise to reopen if an XSA comes. Adds a commitment and words maintainers didn't ask for.

Maintainers' preference: D5.1 says replies maintainers approve have a median of 13 words; one reference, no recap. marmarek on qubes-devel asked us to keep non-user-reported, non-security bugs off the tracker; this comment states that reason in plain words. CLOSE-11414 (posted) is the shape reference: one sentence plus the disclosure.

Choice: B, the same text for both issues apart from the proof link (#11433 links the stime2tsc-overflow page, the one that covers this bug alone; #11438 links the kits page, its only proof link). State reason not_planned.
