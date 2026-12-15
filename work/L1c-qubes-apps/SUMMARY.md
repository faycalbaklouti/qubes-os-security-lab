# Lane L1c: QubesOS app repositories (input-proxy, pdf-converter, split-ssh, u2f)

Nothing was posted. Kits are in `/srv/qubes-lab/runs/completion-20261212/L1c-qubes-apps/kits/`.
Clones and worktrees used for patches and tests are in `src/` (lane-owned). The live lab dom0 transport
timed out (`dom0-exec.py`: TIMEOUT waiting for marker), so no live run was possible and package
versions in the lab were not checked. All new evidence is harness/container tier.

## Proposed for submission (3 issues + 3 PRs, 1 issue-only)

| Kit | Bug | Who is affected | Tier | Recommendation |
|---|---|---|---|---|
| `u2f-ctap2-multi-credential` | NEW in this pass. Since 2.0.8 (0df9e9b) only the key holding the first credential of the allow list can sign in over CTAP2; a backup key gets NO_CREDENTIALS. Still present on PR #43's head. | CTAP proxy users with more than one registered key | harness: real python-fido2 2.2.1 client + real proxy + real sys-usb handler and mux + software key | SUBMIT, no low-priority tag |
| `pdf-converter-archive-exdev` | converting a PDF from a USB drive or tmpfs is reported as failed and the original isn't archived (`Path.rename` EXDEV) | default package; files outside the home filesystem | container: real client + real server | SUBMIT `[low priority]` |
| `pdf-converter-pages-metadata` | a PDF with "Pages:" in its title/subject/keywords can't be converted at all | default package; rare benign PDFs | container: real client + real server | SUBMIT `[low priority]` (or ISSUE_ONLY if only one pdf PR is wanted) |
| `split-ssh-agent-filter` | a client of a shared agent can remove/lock/add keys for all clients of that agent | opt-in split-ssh with several clients on one agent | container: real `qubes.SshAgent` + OpenSSH 10.2p1 | ISSUE_ONLY `[low priority]` as a design question; PR prepared, open only on request |

## Not sent, with reasons
- input-proxy (frontiers 5 commits, p5 main/r43, s4): none gives a compromised sys-usb anything beyond
  the design; fuzz-harness, OOM and dom0-local `--name` fixes; the p5 bits have no effect (kernel drops
  the codes); the sudoers event10+ pattern only matters without passwordless root and overlaps open
  input-proxy#43. `kits/input-proxy/VERDICT.md`.
- pdf-converter (rest of frontiers and s6): hardening against a compromised disposable, which already
  holds the document and password by design, or robustness without user-visible effect.
  `kits/pdf-converter-other/VERDICT.md`.
- split-ssh `-P ""` (breaks vault PKCS#11 users), root-vs-user dir creation (same qube).
- u2f: CBOR framing = qubes-issues#10981 / app-u2f#42 (duplicate); ClientPIN keys 9/10 = #42;
  SET_PIN/CHANGE_PIN = #44 / qubes-issues#11131; the rest is same-qube or sys-usb-controlled input
  within the design. `kits/u2f-ctap2-multi-credential/VERDICT.md`.

Machine-readable: `L1c-summary.json`.
