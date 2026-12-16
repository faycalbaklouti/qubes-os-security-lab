# FINDINGS-EXP-11352-ORDER lane notes

skills loaded: qubes-description-quality clear-human-communication qubes-code-quality qubes-submission-council 2026-12-15T22:52Z (read again for D0/D4/D6 before writing, 2026-12-15T23:21Z)
session model: anthropic/claude-opus-5-5 (PI_MODEL), reasoning max. The writer gate moved this lane from Claude Fable 5.2 to Claude Opus 5.5 at 22:50:40Z (family.note: "Fable unavailable at start"). The retry engine moved the session to the ai-gateway-anthropic route of the same model at about 23:16Z. Pages name Claude Opus 5.5 as writer; council runs use --author anthropic/claude-opus-5-5.
machines: aws2 boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636 (hostname qubes-lab-aws2); lab host reached as `ssh aws`.
tracker base: see BASE.txt (2d2c97ae, 2026-12-15T22:54:43Z).

## Checks done against raw files (not lane summaries)

- Verifier raw logs (EXP-11352-ORDER-ver/raw/perf2bm/11352ov): recounted every phase from events.log + arrivals.log (script in this session).
  S1 3 starts 0/0/0; S2 9 forced stops, poweroffs, kills 0/0/0; S3 5/5 "Got empty response from qubesd", 0 arrivals, qubesd active;
  S4a 3 pure-IP switches 0/0/0 after the switch; S5-restart 9/9/2; S5-sigkill 0/0/0; logs2 F2 attempts carried no traffic (inconclusive);
  logs3 4b-stale 120/120/24, 4c 464/464/92, 4d 300/300/60; logs4 F2-1 0/0/0, F2-2 121/121/24, F2-3 127/127/26, F2-4 254/254/50 + 32/32/7 after `end`, F2-5 237/237/48. All agree with the verifier's SUMMARY.md.
- Verifier summary error: #6733 was closed by the EOL bot on 2023-08-05 (API closed_at), not 2025-01-18 (updated_at).
- First-pass A4/A4b events: 3 empty-response failures (A4-d1 Dying, A4b-d0.6 and d0.9 Transient), 3 libxl failures (A4-d0, A4b-d0, A4b-d0.3), 1 start after dom0 restarted the firewall qube (A4b-d1.2).
- E1 "6 vs 7 rule changes": 6 while the stress ran, 7 including the final strict step; README and ANSWER.md both right.
- Three-arm counts of the stale-rules proof match traces/*/f2/counts.txt, ipv6 and debian counts.
- Code lines at v4.3.53 (16d5a733) and v4.3.48 (e1cf5585) read with git show on the lab host clones; upstream main of qubes-core-admin fb2b66d8.
- Duplicate-rules-after-kill -9 observation is already published (proofs/QubesOS__qubes-issues__11352/README.md line 34, advisory 05).
- Same unshown claim also in proofs/QubesOS__qubes-core-agent-linux__forwarding-waits-for-firewall/README.md ("No qube behind the net qube can cause this").
