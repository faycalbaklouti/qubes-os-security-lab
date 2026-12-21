# Summary: XF44-0183 (Chunk X44-0183)

- **Chunk:** `X44-0183` | tree `r44` (Xen 4.22.0 + qubes-vmm-xen `main`) | class `G` | `xen/arch/x86/indirect-thunk.S:1-88`
- **Deliverable directory:** `aws:/srv/qubes-lab/runs/completion-20261212/XF44-0183/`

## Function Counts

| Category | Count |
|---|---:|
| Total functions | 16 |
| `clean` | 16 |
| `lead` | 0 |
| `unreachable` | 0 |
| `not-built` | 0 |

## Leads by Confidence

- High: 0
- Medium: 0
- Low: 0
- Total leads: 0

## `scope.tsv` Reachability Check

`scope.tsv` assigns class `G` to `xen/arch/x86/indirect-thunk.S` with the shared G10 note covering core services, speculation thunks, and console code. Class `G` and the speculation-thunk reachability are accurate for HVM/PVH qubes, PV64 stub domains, and driver domains under Qubes defaults (`CONFIG_INDIRECT_THUNK=y`, `CONFIG_RETURN_THUNK=y`); the trailing console-code clause in the shared G10 note does not apply to this file.

## Verification

- `python3 /srv/lanes/xenwave/ledger_check.py X44-0183 LEDGER.tsv`: `OK X44-0183 rows=16`
- `LEDGER.times`: 16 rows recorded incrementally in source order (`__x86_indirect_thunk_{rax,rcx,rdx,rbx,rbp,rsi,rdi,r8..r15}`, `__x86_return_thunk`).
- GNU `as` + `objdump` + `readelf` verified exact encodings, `sh_addralign=64`, symbol offset `0x20`, and symbol sizes (`12` for all 15 indirect thunks, `2` for `__x86_return_thunk`, matching `meta/r44/build/asm-functions.tsv`).
- `diff -u` confirmed `xen/arch/x86/indirect-thunk.S` is identical across `r44`, `r43`, and upstream `dev-qubes` (`/srv/qubes-lab/repos/xen`, HEAD commit for file `afcb4a06c7`).

## Model Record (from session transcript)

- Full source audit, per-function ledger, assembly/section verification, bug-class checklist, duplicate/variant checks, and summary: `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`). No refusal fallback or other model answered any turn.
