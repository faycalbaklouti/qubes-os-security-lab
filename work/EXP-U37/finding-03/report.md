# EXP-U37-03: dom0 policy lets sd-gpg write to sd-log

sd-gpg holds the submission private key. It runs with `service.securedrop-logging-disabled`, so its own log forwarding is off. dom0 policy still allows it to call `securedrop.Log` on sd-log, because `31-securedrop-journalist.policy` allows that service for every `@tag:sd-journalist` qube and only denies sd-log calling itself. So the "no logging from sd-gpg" decision is enforced only inside the qube it is meant to constrain.

## Attacker and impact

- Attacker: code execution in sd-gpg. No path to that was found or claimed; sd-gpg's only input is split-GPG from sd-app.
- Gained: a write channel from sd-gpg into sd-log, whose contents a journalist may export for support. That is a second way out of an already compromised key qube.
- Suggested tag `[bug:low]` (defence in depth).

## Evidence and patch verification (live, nested lab u37, `poc/verify-finding-03.log`)

`patch/03-deny-sd-gpg-to-sd-log.patch` adds one line, `securedrop.Log * sd-gpg sd-log deny notify=no`, plus a policy test.

| Arm | sd-gpg -> sd-log `securedrop.Log` | marker in sd-log |
|---|---|---|
| before (stock) | rc=0 | found, `QubesIncomingLogs/sd-gpg/syslog.log:2` |
| patched | rc=126 `Request refused` | not found |
| reverted | rc=0 | found, `QubesIncomingLogs/sd-gpg/syslog.log:3` |

Must keep working with the patch: sd-app -> sd-log still logs (`QubesIncomingLogs/sd-app/syslog.log:3616`), and sd-gpg still gets its keys from dom0 over `securedrop.GetSecretKeys` (output starts `-----BEGIN PGP PRIVATE KEY BLOCK-----`; throwaway lab key).

## Reporting

Hardening, tracker-only. The patch was written in this lane by Gemini 4 Neon and Claude Opus 5.5, not by Fable, and needs a Fable rewrite.
