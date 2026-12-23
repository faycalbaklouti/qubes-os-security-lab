# Audit Summary — Chunk Q44-S-0015

- **Chunk:** `Q44-S-0015` (tree `r44`, class `S`, priority `S06 qubes-linux-utils`)
- **Files audited (515 lines total):**
  - `qubes-linux-utils/kernel-modules/genfs.c:1-367` (11 functions)
  - `qubes-linux-utils/kernel-modules/qubes-prepare-vm-kernel:1-148` (4 functions)
- **Comparison vs `r43`:** Both files are byte-for-byte identical in `r43` and `r44` (`diff -u` empty; confirmed in `r43-delta.tsv`).
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (reasoning level: `xhigh`)

## Function Verdict Counts

| Category | Count |
| --- | ---: |
| Total functions | 15 |
| `clean` | 15 |
| `lead` | 0 |
| `unreachable` | 0 |
| `not-built` | 0 |

## Leads Grouped by Confidence

- **High:** 0
- **Medium:** 0
- **Low:** 0
- **Total leads:** 0 (see `FINDINGS.md` and `CHECKLIST.md`)

## Key Conclusions

1. **No cross-boundary security defects found.** Both `/usr/sbin/qubes-prepare-vm-kernel` and `/usr/lib/qubes/vm-modules-genfs` are dom0/RPM-build-only utilities that package dom0-provided VM kernels into `/var/lib/qubes/vm-kernels/<kver>/{vmlinuz,initramfs,modules.img}` (`modules.img` is attached read-only to guests by `qubes-core-admin/qubes/storage/kernels.py`). No guest, stubdom, USBVM, NetVM, or peer qube can invoke them or supply inputs to them, and `build_initramfs`/`vm-modules-genfs` actively prevent dom0 host config and metadata leakage into guest artifacts.
2. **Minor non-security correctness/reliability notes documented in `CHECKLIST.md`:**
   - `genfs.c:120-133`: `strncmp(..., name_len)` matches prefixes of allowlisted root names instead of exact names.
   - `genfs.c:151,184`: `assert(name_len >= 0 && name_len < EXT2_NAME_LEN)` is off by one for 255-byte ext2 filenames (`EXT2_NAME_LEN == 255`).
   - `genfs.c:339-343`: `real_main` writes the pre-`set_label` stack copy of `inode` after `set_label` (unlike `process_dirent:208-214`), which would clobber `i_extra_isize`/`i_file_acl`/`i_blocks` if an xattr ever spilled outside inline tail space.
   - `qubes-prepare-vm-kernel:35,38,42,60,74`: unquoted `$kver`/`$output_file` expansions, missing `--` before `dracut` positional arguments, `rm -f` on `$kver/build` (fails if directory), bashisms under `#!/bin/sh`, and no `EXIT` trap cleaning up `$tmpdir` on failure.

## Verification Gate

- `python3 /srv/lanes/qubeswave/ledger_check.py Q44-S-0015 LEDGER.tsv`: `OK Q44-S-0015 rows=15` (exit 0)
