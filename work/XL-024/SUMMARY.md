# XL-024 Summary

## Verdict overview

- `X44-0179-01` (and duplicate `X44-0137-01`): **reproduced** 3/3 on `xen44 debug` and `xen43 debug`.
- `X44-0180-01`: **reproduced** 3/3 on `xen44 debug` and `xen43 debug` under `invpcid=0` (with 3/3 `MATCH` negative control under default `use_invpcid=1`).
- `X44-0180-02`: **reproduced** 3/3 on `xen44 release` and `xen43 release` on Intel eIBRS hardware (`100%` of idle exits returned `MSR_SPEC_CTRL=0x0` vs expected `0x3`).
- `X44-0181-01`: **not-reproduced** in shipped release `xen-syms` (`0/72` in `r44`, `0/73` in `r43` across Fedora 41 GCC 14.3.1 and Debian 13 GCC 14.2.0; latent compiler-barrier omission confirmed on a standalone GCC `-O2 -S` C unit -> hardening note).

No fix code was written, no PR/issue/mail/Matrix post was queued or sent, and all 5 `xenlab` VMs started by this lane were stopped and removed (`logs/cleanup.log`).

## Model disclosure (from session transcript)

Every assistant turn in this lane session (`PI_SESSION_FILE`: `2026-12-21T13-47-14-012Z_01a298db-3adc-7bd6-bc6e-4b260423d39f.jsonl`) ran on `ai-gateway/gemini/gemini-4-neon` (no refusal-fallback model switches occurred):

| Step | Model |
|---|---|
| Source and verifier note review (`XV-019/VERIFY.md`, `XF44-0179/0180/0181/0137`, `r44`/`r43` trees) | `ai-gateway/gemini/gemini-4-neon` |
| `X44-0181-01` exhaustive `xen-syms` codegen audit & standalone GCC `-O2` check | `ai-gateway/gemini/gemini-4-neon` |
| `X44-0180-02` diagnostic instrumentation & live `xen44`/`xen43` 3-run verification | `ai-gateway/gemini/gemini-4-neon` |
| `X44-0179-01` diagnostic instrumentation, benign balloon fixture (`xl024-memcycle`), & live `xen44`/`xen43` 3-run verification | `ai-gateway/gemini/gemini-4-neon` |
| `X44-0180-01` self-repairing diagnostic instrumentation & live `xen44`/`xen43` `invpcid=0` 3-run verification + `use_invpcid=1` control | `ai-gateway/gemini/gemini-4-neon` |
| Cleanup and internal lane deliverables (`LAB.md`, `SUMMARY.md`, `STATUS`) | `ai-gateway/gemini/gemini-4-neon` |

Note on Gemini session rule: no submitted code, fix patch, or user-facing documentation was written; only internal lab verification scripts, diagnostic harnesses, logs, and internal lane notes were produced.
