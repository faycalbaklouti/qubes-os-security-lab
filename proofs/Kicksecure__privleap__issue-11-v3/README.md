# privleap: `StreamStdin` carries over to the next action, and duplicate keys are accepted

Evidence for [Kicksecure/privleap#11](https://github.com/Kicksecure/privleap/issues/11).

## Run of 16 Dec 2026 ([`rerun-16dec.log`](rerun-16dec.log))

Where it ran: a throwaway qube from the `whonix-workstation-18` template on Qubes OS 4.3.2, with no net qube, and `privleap` 3:7.2-1 built as a Debian package from master `f78dcfdd` (`.deb` SHA-256 `f700d81057b7ef30477302c2200a7a04964715d41175b3b5468101ccdb962c1a`), using the packaged `privleapd` service and the `leaprun` client.

Configuration, as root:

```
# /etc/privleap/conf.d/stdin-test.conf
[action:first]
Command=/usr/bin/true
AuthorizedUsers=user
StreamStdin=true

[action:second]
Command=/usr/bin/cat
AuthorizedUsers=user

# /etc/privleap/conf.d/dup-test.conf
[action:dup]
Command=/usr/bin/cat
AuthorizedUsers=user
StreamStdin=false
StreamStdin=true
```

`privleapd` restarted and stayed `active`. Then, as `user`:

| Command | Output | Exit |
|---|---|---|
| `printf 'hello from stdin\n' \| leaprun second` | `hello from stdin` | 0 |
| `printf 'hello from stdin\n' \| leaprun dup` | `hello from stdin` | 0 |

`second` doesn't set `StreamStdin`, but its `cat` received the caller's stdin, because the value from `first` carried over. `dup` sets the key twice; `privleapd` accepted the file and used the last value. In the log, stdout and the shell trace on stderr are interleaved, so an `exit 0` line can appear before the output line it belongs to.

## Earlier run ([`before-base.log`](before-base.log))

The same two cases with other action names, from 13 Dec on a `whonix-workstation-18` clone with the same package, copied byte for byte from `proofs/Kicksecure__privleap__12/logs/before-base.log` (it shows `leaprun l5-second rc=0 output=[L5-STDIN-BLEED-MARKER]` and `leaprun l5-dup rc=0 output=[L5-DUP-STDIN-MARKER]`).

<!-- models: Kicksecure/privleap#11 -->
## Models used for each step of Kicksecure/privleap#11

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | unknown (attribution.json) |
| verification | earlier verification unknown (attribution.json); 16 Dec re-run on the built package in a throwaway Whonix-Workstation 18 qube by Claude Opus 5.5 (this lane) |
| review | earlier review by Claude Opus 5.5 (judge JQ-COMMENTS-20261214, attribution.json); this rework: plan and prose critique by GPT 6.3 Astra (council.py), rounds 1-4 |
| text | original body: Gemini 4 Neon, edited by Claude Opus 5.5 (attribution.json); this rewrite: Claude Fable 5.1 (prose_writer.py, clean context; writer gate, Fable 5.2 access constrained) with factual and restoration edits by Claude Opus 5.5 (this lane), cut-only critique by GPT 6.3 Astra; proof README by Claude Opus 5.5 |
| kind judgement | unknown for the original tag (no record in attribution.json); [bug:low] kept unchanged in this rework by Claude Opus 5.5, not re-judged |
<!-- /models: Kicksecure/privleap#11 -->
