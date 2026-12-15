# EXP-U7-ver: Cross-Provider Sceptical Verification & Built-RPM E2E Summary

Verifier model: Gemini 4 Carbon (`gemini/gemini-4-carbon`) verifying Fable 5.2's `EXP-U7`.

| Finding | Verdict | Action / Queue | Proof / Record |
|---|---|---|---|
| `EXP-U7-01` (`qubes.FeaturesRequest` unbounded entries -> `qubesd` stall & `qubes.xml` bloat) | **CONFIRMED & FIXED** (`[bug:low]`, fixed `black -l 80` formatting issue in `EXP-U7` patch, PGP-signed `84dc557e1c4a3e7ceb7ba451f08e3c1ab5da38dd`, built & tested real `qubes-core-dom0` RPMs before/after/boundary/regression, restored stock `4.3.53-1.fc41` with `rpm -V` clean) | Queued PR-only manifest: `JUDGE-QUEUE/items/EXP-U7-ver-core-admin-features-request-limit.json` | https://github.com/faycalbaklouti/qubes-os-security-lab/blob/ad8449b9b08116d13cde1e12920967a89034e66d/proofs/QubesOS__qubes-core-admin__features-request-limit/README.md |
| `EXP-U7-02` (preloaded disposables keep stale features & `default_dispvm`) | **BUG CONFIRMED, PATCH REJECTED (LIVE THRASHING / PRELOAD INVALIDATION)** — **HELD TRACKER-ONLY** | None queued (`#1015` already touches `is_preload_outdated()` with 0 maintainer comments yet; strict all-features patch permanently invalidates preloads on Whonix `gui-events-max-delay` unset and `qvm-appmenus` `default-menu-items` cases, confirmed live on `aws4-lab-dom0`) | `EXP-U7-ver/VERDICT-02.md`, `EXP-U7-ver/logs/part-a-u7-02.log` |
