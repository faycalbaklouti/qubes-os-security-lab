# PROSE-SPEC: EXP-U73-01 (for Claude writer after EXP-U73-ver verification)

- Target: `Kicksecure/sdwdate` (issue + PR once verified by `EXP-U73-ver` and written by a Claude model).
- Proposed title tag: `[sec:low]` (let priority judge confirm).
- Lead paragraph must state the four security grounds upfront: attacker (`sys-net` clockvm), boundary (`sys-net` -> `dom0`/Xen wallclock -> `anon-whonix` anonymity/clock sync), precondition (default Qubes 4.3.2 + Whonix 18, backward skew > 1h inside Tor's consensus window), and demonstrated result (`sys-whonix` Tor enters `circuit-established=0`/`dormant=1` after forward jump, stalling `anon-whonix` `sdwdate` while `anon-whonix` sends Tor traffic at the skewed clock).
- Include honest caveats: first workstation Tor stream wakes Tor and lets `anon-whonix` `sdwdate` recover ~10-25s later; testbed used local 3h-consensus Tor network (`TestingTorNetwork=0` verified on `-12h`); `-2h` with `TestingTorNetwork=0` set `dormant=1` with `circ=1` in one run while `-12h` set both `circ=0` and `dormant=1`.
- Disclose all models per step from transcripts (finder: Gemini 4 Neon; verifier/writer: Claude Opus 5.5 / Fable 5.1).
