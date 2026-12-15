# EXP-U42 finding 05: qubes-builderv2 `rpc/qubesbuilder.PESign` truncates payloads at 100,000,000 bytes, so its 100 MiB abort never fires

Internal lane report (ai-gateway/gemini/gemini-4-neon, refusal fallback). Public text and any patch go through the Fable/Opus writer lane.

Verdict: CONFIRMED (harness with a stub `pesign`, 3 arms). Kind/priority proposal: `bug:low` (build infrastructure, no security impact shown). Route: tracker note.

## Code (qubes-builderv2 `12fc331`, `rpc/qubesbuilder.PESign`)

```
33  # Limit stdin size
34  head --bytes=100MB > "$payload"
36  # We don't allow payload being at least 100MiB
37  if [ "$(stat --format=%s "$payload")" -ge $((100 * 1024 * 1024)) ]; then
38      echo "Input size is at least 100MiB. Aborting."
39      exit 1
40  fi
42  pesign -s "${PESIGN_ARGS[@]}" -c "${CERTIFICATE}" -i "$payload" -o "$payload".signed
```

GNU `head` reads `100MB` as 100,000,000 bytes, so `$payload` is never 104,857,600 bytes or more and the check on line 37 can't be true. Anything larger than 100,000,000 bytes is cut to 100,000,000 bytes and handed to `pesign` without a message.

## Test (`poc/pesign-verify.log`, host aws2, boot_id `e8ad5338-df7d-4ce8-b79d-67546ebeb636`)

The shipped script was run unchanged, with `pesign` replaced by a stub that reports the size it received and copies input to output.

| Arm | Input | Exit | Bytes reaching pesign / stdout |
|---|---|---|---|
| before (shipped) | 105 MiB (110,100,480 B) | 0 | 100,000,000 / 100,000,000 |
| before (shipped) | 50 MiB | 0 | 52,428,800 / 52,428,800 |
| after (`head --bytes=$((100 * 1024 * 1024))`) | 105 MiB | 1 | none; stdout `Input size is at least 100MiB. Aborting.` |
| after | 50 MiB | 0 | 52,428,800 / 52,428,800 |
| reverted | 105 MiB | 0 | 100,000,000 / 100,000,000 |

Prototype patch (Opus 5.5, earlier run; must be rewritten by Fable before any submission): `patch/qubes-builderv2-pesign-size-guard.patch`.

## Why it matters, and limits

- The UKI from `qubes-vmm-xen-unified` is signed through this service (`socat ... UNIX:/var/run/qubes-pesign` in `vmm-xen-unified.spec.in`). Its initramfs is built with `dracut --no-hostonly`; an earlier run in this lane measured such a UKI at about 269 MiB, far above the limit, so the service would pass a truncated image to pesign. The UKIs built in this lane from dom0's hostonly initramfs were 81.75 MB and stay under it.
- Not tested: what the real `pesign` does with a truncated PE (it may refuse it or sign it). Only the dead check and the silent truncation are shown.
- Side note, not a finding: the abort message goes to stdout, which is the channel the signed image is returned on.
