# freedomofpress/securedrop-client: VERDICT

Recommendation: DO_NOT_SEND (reason: no real impact; and the project's SECURITY.md routes security
reports to Bugcrowd/security@freedom.press, while our rule is public-only). `[low priority]`: n/a.

- Upstream https://github.com/freedomofpress/securedrop-client `main` HEAD
  `72630be6f5c6b82df7a14c21273e08b33e7db009` (2026-12-07), same as the audit base. Very active.
- The tracker patch (`c1-top-community/freedomofpress__securedrop-client.patch`, 12 files, 243+/138-)
  is a hardening bundle: case-insensitive/duplicate `X-Request-ID` handling and a 10 MB JSON cap in the
  Rust proxy, `qdb_read()` null/free handling, `filter="data"` tar extraction in `securedrop-export`,
  VM-name/realpath checks in `sd-log`, `--` terminators and gzip caps in the Electron app.
- None of these has a demonstrated impact: the inputs come from the SecureDrop client itself (always sends
  lower-case `x-request-id`), the SecureDrop server, dom0-written QubesDB, or qrexec-authenticated VM
  names; export tarballs are built by `sd-app`. Each item would need its own PR and justification, and
  the maintainers' time is better spent on the open, accepted `securedrop-workstation` items (#2070,
  #2071, where legoktm asked for a PR on 2026-12-11).
- Policy: `CONTRIBUTING.md` has no AI rule; `SECURITY.md` says "please DO NOT file a public issue" for
  vulnerabilities. Since nothing here is a demonstrated vulnerability, that policy doesn't block a
  hardening PR, but it is another reason not to frame any of it as security.
- Tracker note: "Not sent upstream: hardening without demonstrated impact."
