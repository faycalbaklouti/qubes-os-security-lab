# Clarity judgement: robur-coop/qubes-miragevpn#25

**Opening.** The point isn't clear yet. Line 1 describes the code change (`_packet`, `Nat.of_ipv4`) before saying what breaks. A maintainer needs to read first that large UDP replies coming back through the tunnel never reach the client qube. The second commit, which updates `qubes-miragevpn.sha256`, isn't mentioned anywhere in the visible text. It only shows up as `CI_CHECK: SHA256 MATCHES` at the bottom of a fold. Fix: open with the user-visible effect, give the one-line cause, and add one sentence saying the second commit sets `qubes-miragevpn.sha256` to the hash of the reproducible build. Present tense only, no history of the edits.

**Visible evidence.** The code block above the folds is a hand-made summary (`main 0/3 delivered   PR 3/3 intact`), not output. The planning note says the same thing. Swap it for the real lines from `raw/out/{base,head}/run.txt`: the two `5_udp_*_fragmented_reply` lines from each run, and one ping line from each as the regression marker. Add one sentence saying the server's `tun0` capture shows the fragments leaving the server on `main`, so they're lost inside the unikernel.

**Folds.**
- Before and After: keep both. In Before, the `srv-tun0` lines show the fragments leaving the server and `client-eth0` shows nothing coming back. That's the proof, so leave it whole.
- After: the `srv-tun0` half repeats Before exactly. It can be cut, but it's short, so this is optional.
- Docker build block: about 25 lines of Zarith `configure` noise around the 3 lines that matter. Use `cut_at` to keep only the tail from `Your unikernel binary is now ready`, ending at `CI_CHECK: SHA256 MATCHES`. Rename the summary to say what it proves: "Reproducible build: head hash matches `qubes-miragevpn.sha256`".

**Other.**
- The `e2e-l6-vpn-base/-head` names don't appear in the visible prose, which is fine. They're still inside the folds, though, while the fold intro says "lab host names removed". Either rename them to `vpn-base`/`vpn-head` in the traces or drop "lab host names removed".
- The `PASS: base` header on a run that fails the fragment test reads like a result. Note that "PASS" here is a run label, or rename it to `RUN:`.
- "KSM off" means nothing to a reviewer here. It's kept short because the proof rule requires it.
- The untested-scope line is good and stays.
- No chatbot tells.
