# EXP-U15-03 verdict: downgraded (known limitation class; audit patch dropped), tracker-only

Claim: the uwt curl wrapper misses attached and clustered proxy options and SOCKS options, so its
`<torS0X>0:curl-wrapper_...` credentials reach a third-party proxy, and `-K<file>` bypasses the wrapper's refusal.
Rated LOW (security/privacy) by the audit lane, with a 117-line option parser as the fix.

Checked
- Live on real Whonix 18 qubes with real Tor (wrapper byte-identical in shipped 3:10.2-1 and stable 3:10.4-1): for
  `-xURL`, `-sxURL` and `-K/path` the caller's proxy receives the credentials. `--proxy1.0` could not be shown with
  a loopback stand-in on these versions (their loopback rule turns stream isolation off). Master 5f430370 keeps the
  same word-by-word matching (read, not run).
- Impact: a fingerprint ("uwt curl wrapper") towards a proxy the user chose, only with these spellings. Nothing
  leaves outside Tor; the random part changes per call.
- Upstream position: Whonix forum topic 23643 (Oct 2026) about `--next` and `-q` in the same wrapper. arraybolt3:
  covering all cases "would require a full parser re-implementation"; Patrick: "Definitely shouldn't invent a full
  curl parser". The audit lane's patch is exactly that, so it was dropped. Raw copy: `finding-03/duplicate/`.
- No user report of this symptom.

Smaller alternative, tested as an edit of the installed wrapper: put the credentials into the proxy URL
(`socks5h://%3CtorS0X%3E0:curl-wrapper_...@127.0.0.1:9050/`) instead of a separate `--proxy-user`. Then any later
proxy option replaces them. Result: no credentials at the caller's proxy for the three forms, fetches through Tor
still work, and Tor on the gateway still shows `SOCKS_USERNAME="<torS0X>0"` with the wrapper's password on new
circuits. `finding-03/variant-on-master.diff` (3 changed lines, not run on master).

Decision: bug:low. Path: tracker-only (rule 7g: code analysis only, no user report of this symptom).
Follow-up for the orchestrator: the variant could go into a later uwt PR that deals with the user-reported
`--next`/`-q` problems of topic 23643; that needs its own lane and package-level tests.
Proof: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/1b359fb7b4123a7fe3eb0223c7219b8274ba3536/proofs/Whonix__uwt__curl-wrapper-proxy-options/README.md
