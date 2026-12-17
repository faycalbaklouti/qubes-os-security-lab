# Lead: freedomofpress/securedrop-client app runtime dependency <email> vulnerable to OOM DoS (GHSA-mrhx-c7xc-m3w5) on untrusted server responses

- **Plausible severity:** Low-Medium (availability DoS in `sd-app` triggered by a compromised SecureDrop server or `sd-proxy`)
- **Detected by:** `osv-scanner` (`GHSA-mrhx-c7xc-m3w5` / `CVE-2023-54404`)
- **Known-finding check:** 0 matches in `/srv/qubes-lab/tracker/advisories/` or existing lane leads.

## Code reference

- Repository: `freedomofpress/securedrop-client` (`main` `72630be6f5c6`)
- Runtime dependency manifest: `app/package.json` (`dependencies.zod`) and `app/pnpm-lock.yaml` (`<email>`)
- Boundary schema parsers: `app/src/schemas.ts:68-87`
  - Line 75: `seen_by: z.array(UUIDSchema)` (`ReplyMetadataSchema`)
  - Line 85: `seen_by: z.array(UUIDSchema)` (`SubmissionMetadataSchema`)
  Both are `z.array(...)` schemas with no `.max()` length bound used to validate untrusted Journalist API JSON responses received via `sd-proxy`.

## Data path from the other qube / remote server

1. `securedrop-app` runs inside the journalist workstation qube (`sd-app`) and receives JSON responses from the SecureDrop server through `sd-proxy` over qrexec.
2. `app/src/schemas.ts` parses those responses with `<email>`.
3. Per `GHSA-mrhx-c7xc-m3w5` (`CVE-2023-54404`, affecting `zod <= 4.6.5`), `$ZodArray`'s `handleArrayResult` accumulates a separate validation-issue object for every failing element without any cap or early termination, allowing a compact JSON response containing a large array of invalid values (e.g., `[0,0,0,...]` in `seen_by`) to amplify memory allocation and trigger an OOM crash of the Electron process in `sd-app`.
4. Note: `<email>` is also a runtime dependency in `app/package.json`, but we confirmed `app/src/main/export.ts:317` only invokes `tar.create()` and never extracts untrusted archives, so the 19 `node-tar` extraction CVEs are not reachable there.

## Threat-model placement

- **Attacker & controlled input:** Compromised SecureDrop server (or compromised `sd-proxy`) returning a crafted JSON metadata payload containing a large array of non-UUID elements.
- **Boundary crossed:** Remote server / `sd-proxy` -> `sd-app` Electron workstation process.
- **Precondition:** `securedrop-app` built with `<email>` from `app/pnpm-lock.yaml`.

## Minimal defensive reproduction idea

1. In an isolated Node.js harness importing `SubmissionMetadataSchema` from `app/src/schemas.ts` with `<email>`, call `safeParse` on a JSON object whose `seen_by` array contains a large number of invalid elements (e.g., `100_000` short invalid entries) under a memory limit and measure heap growth.
2. Verify that upgrading `zod` beyond the fixed version (and adding a sensible `.max()` bound on `seen_by` in `schemas.ts`) bounds memory usage and prevents OOM.
