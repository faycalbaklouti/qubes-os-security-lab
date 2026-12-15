# Lane D4: onion-grater HS_DESC fix, end-to-end on a real Whonix gateway

Status: FULL for the HS_DESC fix on a real Whonix 18 gateway with two real Whonix 18 workstations (KVM).
Not run in Qubes-Whonix: both nested Qubes labs could not start a networked qube today (logs in proof/).
Nothing was pushed or posted.

Code tested: PR #16 head `9a658c5451b4` + `corrected-d3.diff` + `nit-hold-timeout.diff` (hold 1 s),
committed as `og/` commit `2e04319` (unsigned, author faycalbaklouti noreply), `/usr/lib/onion-grater`
sha256 `cc7588b1...ba4a`. Before = PR #16 head. Also the image's shipped onion-grater 3:14.4-1.

| Case | Before (PR #16 head) | After (fix, 1 s hold) |
|---|---|---|
| 40_bisq: A sees B's onion / B's lookups | 16 UPLOAD + 16 UPLOADED / RECEIVED + 6 FAILED | 0 / 0 |
| 40_bisq: B's own UPLOAD/UPLOADED/RECEIVED/FAILED | all | all |
| 40_onionshare: A sees B's onion | 32 events | 0 |
| 40_onionshare: stem await_publication (OnionShare call) | completed 3.6 s | completed 3.5 s |
| B SOCKS visit of an onion A never asked for | A sees RECEIVED | A sees nothing |
| Known limit: A HSFETCH X + SIGNAL NEWNYM, B visits X | A sees RECEIVED X | A sees RECEIVED X (reproduced) |
| --complain | A sees all 39 | A sees all 39 (unchanged) |
| Browsing from A and B | IsTor true, HTTP 200 | IsTor true, HTTP 200 |
| onion-grater-tests / -e2e (container) | | 96/96, 15/15 |

Two full runs, same results. Evidence tier: live (real Whonix gateway + workstations, real Tor network),
not Qubes-Whonix, no real Bisq/OnionShare apps (same control commands via stem).

Outputs (`/srv/qubes-lab/runs/completion-20261212/D4-og-whonix-e2e/`):
- `commit-msg.txt` (paragraph 3 describes the 1 s hold; last paragraph states the NEWNYM limit)
- `pr-body.md` (whole body for PR #16, ~58k chars with folded traces; `<PROOF_URL>` = public URL of `proof/`)
- `pr-body-head.md` (the same without the trace blocks)
- `og/` (clone, branch `fix/regex-anchor-isolation-and-merger`, commit `2e04319` on `9a658c5`), `0001-*.patch`, `final.diff`
- `proof/README.md`, `proof/run2/` (main), `proof/run1/`, `proof/unit/`, `proof/scripts/`, `proof/qubes-whonix-attempt.log`

Open items for the orchestrator:
- Independent clarity review of `pr-body.md` (rule 6b) before posting; then publish `proof/`, replace `<PROOF_URL>`
  (body stays under 65,536 chars only if the URL is short: ~9 occurrences), sign the commit, push (fast-forward).
- Qubes-Whonix run once a lab can start sys-net again (`run-d4.sh` in `/root/completion-20261212/D4/` on the
  main lab dom0 does the whole thing: `bash run-d4.sh all`, then `bash run-d4.sh cleanup`).
- The first commit of PR #16 is only covered indirectly (ADD_ONION/HSFETCH/DEL_ONION/merging/browsing work).
