# EXP-U58-03: negative or huge server-supplied item.size causes RangeError in child_process.spawn timeout

`SubmissionMetadataSchema` accepts any JavaScript number for `size`, and `TokenResponseSchema` accepts any number for `hints.sources` and `hints.items`. When a hostile server sends a negative `item.size`, `getRealisticTimeout()` returns a negative millisecond value, and `child_process.spawn` throws `RangeError [ERR_OUT_OF_RANGE]` inside `proxyStreamRequestInner`.

## Root cause

In `freedomofpress/securedrop-client` (`72630be6f5`):

1. `app/src/schemas.ts` validates `size: z.number()` without `.int().nonnegative()` (and `hints.sources`/`hints.items` without `.nonnegative()`).
2. `app/src/main/timeouts.ts` computes `Math.ceil((size / 50_000) * 1.5 * 1000) + 25_000` with no lower or upper clamp. For `size = -1_000_000_000`, this yields `-29975000` ms. For `size = 1e12`, this yields `30000025000` ms, which exceeds Node's 32-bit signed timer limit (`2147483647` ms) and overflows to 1 ms.

## Threat model and priority

Proposed tag: `[bug:low]`.

This is a reliability and server-triggered denial-of-service bug only. A compromised server can already refuse to serve submissions, so this does not meet the security claim bar.

## Verification

1. Live in nested lab `u58` (`dom0` `boot_id` `0d7a7263-cea7-42e8-817b-716e9a0669dd`, KSM on at L0, KSM off in dom0, `poc/01-client-sync-hostile-api.log`): stand-in server returned item `22222222-2222-4222-8222-222222222209` with `size: -1000000000`. The download worker threw `RangeError: The value of "timeout" is out of range. It must be an unsigned integer. Received -29975000` and failed the item (`status: 7`).
2. Local Bun verification on `aws2` against `app/src/main/timeouts.ts` confirmed `size = -1_000_000_000 -> -29975000` (`ERR_OUT_OF_RANGE` in `spawn`) and `size = 1e12 -> 30000025000`.

## Duplicates and routing

No existing upstream issue found. Tracker-only note with `PATCH-SPEC.md` for a Claude Fable 5.2 writer.
