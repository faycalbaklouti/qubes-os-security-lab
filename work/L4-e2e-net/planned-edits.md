# L4 planned PR body edits (for the clarity judge; nothing posted by L4)

For each PR: insert `tested-paragraph.md` (replace `<PROOF_URL>` with the README permalink) and the blocks of
`traces.md` from the proof folder at the given tracker commit. Replace the stale sentences listed.

- QubesOS/qubes-core-admin#999: proof at ff0aa22 `proofs/QubesOS__qubes-core-admin__999`. No test section in the body yet.
- QubesOS/qubes-core-admin#1000: proof at f6515d3 `proofs/QubesOS__qubes-core-admin__1000`. No test section yet.
- QubesOS/qubes-core-admin#1011: proof at 3b7df68 `proofs/QubesOS__qubes-core-admin__1011`. The existing "Live Qubes OS 4.3.2 dom0" bullet describes an older manual run; the new paragraph supersedes it (installed RPM, packet observable).
- QubesOS/qubes-core-admin#1015: proof at 746360e `proofs/QubesOS__qubes-core-admin__1015`. Replace "Not run live for this exact commit (bug observed live in Trace 09)." Mention the discarded-preload traceback (in the paragraph already).
- QubesOS/qubes-core-admin#997: proof at 96ebb97 `proofs/QubesOS__qubes-core-admin__997`. The "Live ... (policy evaluation only; qubes.ConnectUDP from #703 was not installed)" bullet is superseded: now tested with the real service.
- QubesOS/qubes-core-agent-linux#703: proof at eceb210 `proofs/QubesOS__qubes-core-agent-linux__703`. Replace "Not tested with a real protocol such as QUIC or WireGuard." (WireGuard now tested; QUIC not).
- QubesOS/qubes-core-agent-linux#704: proof at d476536 `proofs/QubesOS__qubes-core-agent-linux__704`. No test section yet.
- QubesOS/qubes-core-agent-linux#705: proof at 2f62d35 `proofs/QubesOS__qubes-core-agent-linux__705`. No test section yet.
- QubesOS/qubes-core-agent-linux#706: proof at 0b76d74 `proofs/QubesOS__qubes-core-agent-linux__706`. NEEDS_ATTENTION: the headline "2.0-2.6 times as fast" is not reproduced end to end (~0-17 %). Do not just append; the summary sentence and the Verification bullets need rewriting, or the PR closed. Orchestrator/maintainer-view decision first.
- QubesOS/qubes-core-agent-linux#709: proof at 50e99ad `proofs/QubesOS__qubes-core-agent-linux__709`. The existing "On Qubes 4.3 with Debian 13 and Fedora 44 test qubes ..." paragraph stays (Debian part is from the earlier run); add the RPM run.
- QubesOS/qubes-core-agent-linux#710: proof at 93dc0d1 `proofs/QubesOS__qubes-core-agent-linux__710`. "Tested with ... Linux network namespaces" stays as unit/harness evidence; add the live paragraph.
- QubesOS/qubes-core-agent-linux#711: proof at 45bb8ff `proofs/QubesOS__qubes-core-agent-linux__711`. Same; the live TCP/53 result is new (Trace 66 covered UDP only).
- QubesOS/qubes-app-linux-usb-proxy#65: already edited by lane JQ5-B2B (proof 3804572). No edit needed; the L4 rerun (7dca3f8 `proofs/QubesOS__qubes-app-linux-usb-proxy__65-rerun-l4`) can be linked as a second run if the judge wants.
