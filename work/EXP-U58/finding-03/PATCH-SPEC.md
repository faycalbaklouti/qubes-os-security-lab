# PATCH-SPEC for EXP-U58-03 (for Claude Fable 5.2 writer)

Target repository: `freedomofpress/securedrop-client` (`main` head checked: `72630be6f5c6b82df7a14c21273e08b33e7db009`).
Target files: `app/src/schemas.ts`, `app/src/main/timeouts.ts`.

## Required fix

1. Constrain `size` in `SubmissionMetadataSchema` (and `hints.sources`/`hints.items` in `TokenResponseSchema`) to `z.number().int().nonnegative()`.
2. Clamp `getRealisticTimeout()` and `estimateTimeout()` in `app/src/main/timeouts.ts` to `[25_000, MAX_TIMEOUT_MS]` (with `MAX_TIMEOUT_MS <= 2_147_483_647`, e.g. `3_600_000` or the existing upper bound if one is preferred).
3. Add unit tests in `app/src/main/timeouts.test.ts` covering negative, zero, and huge sizes.
