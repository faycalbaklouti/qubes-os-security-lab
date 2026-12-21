No leads

## Review basis

All 13 functions and all 257 lines of chunk `X44-0315` (`xen/lib/sha2-256.c:1-257`, tree `r44`) were audited line by line for both attacker reachability under the Qubes OS threat model and dom0-only memory-safety defects:

- **Reachability (class check):** All 12 built functions remain `D0` (0 functions moved to `G`) and `test_sha2_256` is `not-built` (`CONFIG_SELF_TESTS` disabled in Qubes `xen/.config`). The only compiled external caller in `xen/` is `check_digest()` at `xen/arch/x86/cpu/microcode/amd.c:144`, reached solely during host boot (`early_microcode_init` / `microcode_init_cache`) or via dom0-only `do_platform_op(XENPF_microcode_update / XENPF_microcode_update2)` gated by `xsm_platform_op(XSM_PRIV)` (`xen/arch/x86/platform_hypercall.c:254` -> `xen/include/xsm/dummy.h:606,98` -> `is_control_domain`). No HVM/PVH qube, PV64 stub domain, or PCI-passthrough driver domain can invoke this code or supply data to it.
- **Memory-safety and correctness check (dom0-only `code-note` bar):** No memory-safety bug was found.
  - All 64 round constants in `K[]` (`sha2-256.c:52-69`) and all 8 initial state words in `sha2_256_init()` (`sha2-256.c:130-141`) match FIPS 180-4 exactly.
  - Every `ror32()` shift in `e0`, `e1`, `s0`, `s1` uses compile-time constants in `[2, 25]`, avoiding shift UB in `xen/include/xen/bitops.h:435`.
  - `blend()` masks every `W[16]` index with `& 15`, keeping all accesses strictly in bounds.
  - `sha2_256_transform()` uses `get_unaligned_be32()` (packed struct load in `xen/include/xen/unaligned.h:37-40`) over 16 words and bounds loops to `K[0..63]`, `W[0..15]`, and `state[0..7]`.
  - `sha2_256_update()` and `sha2_256_final()` keep every `memcpy`/`memset` inside `s->buf[64]` and `digest[32]` across all block-alignment boundaries (verified against `hashlib.sha256` on boundary lengths `0, 1, 2, 54, 55, 56, 57, 62, 63, 64, 65, 119, 120, 127, 128, 129, 3200, 15296` in both single-shot and streaming splits). When `s->count % 64 == 63`, `sha2_256_final()` increments `partial` to `64` and passes `s->buf + 64` with length `0` to `memset()`, which is a valid one-past-end pointer and executes zero iterations in `xen/lib/memset.c:17-24`.
  - `amd_ucode_parse()` (`xen/arch/x86/cpu/microcode/amd.c:478-492`) validates `size - sizeof(*mc) >= mc->len`, `mc->len >= sizeof(struct microcode_patch)`, and `verify_patch_size(mc->len)` (`mc->len <= 15296`) before calling `check_digest(mc)` -> `sha2_256(digest, patch, mc->len)`.
  - `test_sha2_256` (`sha2-256.c:239-256`, `not-built`) uses verified NIST SHA-256 test vectors (`"abc"` and `"abcdbcdecdefdefgefghfghighijhijkijkljklmklmnlmnomnopnopq"`).

## Duplicate and upstream history check

- `xsa-history.tsv`: no historical XSAs touch `xen/lib/sha2-256.c` (`-`).
- `r43` vs `r44`: `r43` (Xen 4.19.6) keeps `sha2_256_init`/`update`/`final` static and names the single exported function `sha2_256_digest`; `r44` incorporates upstream commits `aea52ce607` (`xen/sha2: Export additional sha256 functions`) and `674409fc64` (`xen/lib: Misc SHA2 cleanup`). Algorithm, bounds, and sole caller (`amd.c:check_digest`) are unchanged.
- Upstream `/srv/qubes-lab/repos/xen` (`HEAD` `119f9b8f47a2a5288d2d83219c70ad7c9f48ebbd`): both `xen/lib/sha2-256.c` (`sha256: be352ae0dd673f4098dc222587377e3154a3632e549b5522410ff667e8bd8067`) and `xen/include/xen/sha2.h` (`sha256: 14bbf1fba2774c97c7d190764539b5afad28045a57ceeb14c6cd25a6a69f5394`) are byte-identical to `r44`, and `amd.c:check_digest` remains the sole caller.
- Tracker (`/srv/qubes-lab/tracker`): prior chunks `XF44-0209` (`unaligned.h`) and `XF43-0059` (`bitops.h`) independently noted that `sha2-256.c` is reachable only from boot/dom0 AMD microcode verification; no findings target `xen/lib/sha2-256.c`.

## Non-lead hardening observations

The following theoretical points do not meet either lead criterion (not attacker-reachable and not clear memory-safety bugs in Xen):

1. `sha2_256_update()` (`xen/lib/sha2-256.c:150`) tests `if ( (partial + len) >= 64 )`. If a future streaming caller ever passed `partial > 0` together with an impossible length `len > SIZE_MAX - partial` (`>= 2^64 - 63` on x86_64), `partial + len` would wrap in `size_t` to `< 63` and fall through to `memcpy(s->buf + partial, msg, len)`. No valid memory object can have such a length, and the sole current caller (`sha2_256`) always enters with `partial == 0` and `mc->len <= 15296`; checking `len >= 64 - partial` would eliminate the theoretical wrap.
2. `sha2_256_final()` (`xen/lib/sha2-256.c:192`) encodes the bit length via `(uint64_t)s->count << 3`, silently truncating the upper 3 bits if more than `2^61 - 1` bytes (2 EiB) were ever streamed through `sha2_256_update()`. This matches FIPS 180-4's `< 2^64` bit input domain and has no memory-safety impact.
3. Neither `sha2_256_transform()` (`W[16]`) nor `sha2_256()` (`struct sha2_256_state s`) wipes stack buffers before returning. Because the only caller (`amd.c:check_digest`) hashes public CPU microcode blobs rather than secret keys, this leaks no secrets today; future callers hashing sensitive material would need explicit zeroization.
