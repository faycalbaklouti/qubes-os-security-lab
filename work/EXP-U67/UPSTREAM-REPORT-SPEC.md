# Internal Upstream Bug-Report & Proof Specification (EXP-U67)

**INTERNAL SPEC ONLY (authored by Gemini 4 Neon / Gemini 4 Carbon).** Do NOT post or publish verbatim. Any user-facing proof README (`proof-for-publish/xenproject__xen__<topic>/README.md`) or `security@xenproject.org` report must be authored by a Claude model (Fable 5.1/5.2 or Opus 5.5) after independent verification by `EXP-U67-ver` (Claude Opus 5.5), then checked with `qubes-submission-council` and `style-check`.

**Routing rule (user decision, 2026-12-17; Stefano Stabellini on `xen-devel`, 2026-12-15):**
- Verified Xen security findings go to **`security@xenproject.org` alone** (no `Cc:` line), with **no patch** (plain bug report describing what breaks, security grounds, affected versions/lines, reproduction/verification summary, what a fix must do in words, and a link to the public proof page), stating clearly that **there is no embargo and the finding and tracker repository are public**.
- Non-security items stay as tracker notes only (2026-12-14 stop on non-security submissions).
- Do NOT mail `11327-02`: confirmed identical to published `XSA-552` (QSB-131), already withdrawn in `JUDGE-QUEUE/held/XKe2e2-xen-02-vcpu-time-remote-update.md`.

See `finding-01/PROSE-SPEC.md` and `finding-02/PROSE-SPEC.md` (plus `finding-01/PATCH-SPEC.md` and `finding-02/PATCH-SPEC.md`) for per-finding details.
