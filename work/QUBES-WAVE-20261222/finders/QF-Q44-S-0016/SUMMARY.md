# Audit Summary: Q44-S-0016

- Chunk: `Q44-S-0016` (`qubes-vmm-xen-stubdom-linux/rootfs/gen:1-149`, tree `r44`, class `S`, identical to `r43`)
- Model run: `ai-gateway/gemini/gemini-4-neon` (reasoning level: `xhigh`)

## Counts

| Category | Count |
|---|---:|
| Functions | 2 |
| Clean | 2 |
| Lead | 0 |
| Unreachable | 0 |
| Not-built | 0 |

## Leads by confidence

- High: 0 (none)
- Medium: 0 (none)
- Low: 0 (none)

## Verification

- Every line (1-149) and both functions (`<script-main>` at 3-149, `inst` at 19-22) were inspected in source order alongside build callers (`Makefile.stubdom`, `rpm_spec/xen-hvm-stubdom-linux.spec.in`), runtime consumers (`rootfs/init`, `helpers/qusb.sh`, `rootfs/qubes.SetAudioVM`, `qubes.USBAttach`, `usb-import`, `qubes-rpc-multiplexer`, `qrexec-agent.c`), `history.tsv`, `r43-delta.tsv`, and `qubesidx.py`.
- `bash -n` and `shellcheck` on `qubes-vmm-xen-stubdom-linux/rootfs/gen` both exited 0.
- `python3 /srv/lanes/qubeswave/ledger_check.py Q44-S-0016 LEDGER.tsv` passed with `OK` (exit 0).
