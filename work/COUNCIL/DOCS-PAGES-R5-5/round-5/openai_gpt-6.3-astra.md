BLOCKING:
- B3, partly resolved (T7). “A `qubes.OpenURL` request from another qube started Calculator and an Administrator `cmd.exe`.” | The [Windows test record](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/078ae753/proofs/QubesOS__qubes-core-agent-windows__20/README.md#L23-L26) shows separate requests. The distinction between the Linux model and the later live tests is otherwise correct. | “Separate `qubes.OpenURL` requests from another qube started Calculator and an Administrator `cmd.exe`.”
- N6, partly resolved (W1, W9). “The graph check `lane-27`” remains in `reproducers/pc-control-proofs/README.md:11`. | This is prose, not the directory name. [DOCS.md §7](https://github.com/QubesOS/qubes-doc/pull/1728) favors terminology readers understand. | “The graph check in suite 27”.

NON-BLOCKING:
- B1, resolved | The corrected packet counts match [Trace 65](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/078ae753/traces/65-baremetal-openbsd76-hvm-mirage-v2full-flip.txt#L409-L411).
- B2, resolved | Including ARP matches [Trace 63](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/078ae753/traces/63-baremetal-qcwg-v2-raw-mac-ipv6-attribution.txt#L131-L147).
- B4, resolved | All six replacement advisory links resolve. The [retraction index](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/078ae753/advisories/retracted/README.md) confirms the three historical records.
- N1, resolved | The lead gives the reader condition and the synthetic audio source, consistent with [Trace 57](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/078ae753/traces/57-baremetal-pacat-simple-vchan-mic-detach-eavesdropping-pre-and-post.txt#L6).
- N2, resolved | “Followed up” leaves room for the untested case and the later comparison, as [DOCS.md §7](https://github.com/QubesOS/qubes-posts/pull/146) recommends.
- N3, resolved | The summary and detail distinguish write privileges from the [metadata exception](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/078ae753/docs/community-forum-audio-qube-policy-audit.md#stale-audiovm-sys-audio-tag-on-disposables).
- N4, resolved | The status key covers issue-only reports. The [mail manifest](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/078ae753/docs/audit-completion-and-submission-manifest-2026-12-11.md#patches-mailed-to-mailing-lists) and both Whonix references identify the submissions.
- N5, resolved | The technical reasons replace the review narrative. For brevity, remove “the failure is local” before “a local `setup_blkring` failure” (T3; [PRS.md §4](https://github.com/QubesOS/qubes-core-admin/pull/905)).
- N7, resolved | The explicit anchor preserves the old title fragment without changing the visible heading.

CHOICE: Keep the round-4 layout and evidence links. Prefer precise test conditions over shorter claims, and familiar terminology in prose while preserving literal paths, commands and bookmarks. [DOCS.md §§2–3](https://github.com/QubesOS/qubes-doc/pull/1677) supports that trade-off.

VERDICT: blocks submission
