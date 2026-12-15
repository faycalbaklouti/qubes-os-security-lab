### Qubes OS release

Qubes OS 4.3.2 (`qubes-core-qrexec-4.3.15-1.fc41.x86_64`; same code on `qubes-core-qrexec` `main` `af105736`).

### Brief summary

`ValidateParser` (used by `PolicyAdmin`) does not check that `!include`, `!include-service`, and `!include-dir` targets inside newly submitted overrides resolve inside `policy_path`. Under a custom manual policy delegating `policy.include.Replace +<name>` to a qube, validation can open files outside `/etc/qubes/policy.d` readable by the `dom0` desktop user (`user`, group `qubes`) and echo invalid tokens in `PolicySyntaxError` messages, or accept `!include-dir .` recursion. No default or common Qubes OS configuration delegates policy-write RPCs to a qube, so this is a defense-in-depth hardening bug with no demonstrated security impact.

### Steps to reproduce

1. Under a custom test policy, delegate `policy.include.Replace +demo` to an AppVM for a file included via `!include-service my.Svc * include/demo`.
2. From the AppVM, send `printf 'any\n!include /home/user/secret.txt\n' | qrexec-client-vm dom0 policy.include.Replace+demo`.

### Expected behavior

Validation rejects any `!include*` directive in a submitted override whose resolved target lies outside `/etc/qubes/policy.d` (or points at `/etc/qubes/policy.d` itself) without opening the file, while leaving pre-existing local `dom0` policy files intact.

### Actual behavior

`qubes-policy-admin` opens `/home/user/secret.txt` and returns `Policy change validation failed: /home/user/secret.txt:1: invalid action: <token>` on stderr; `!include-dir /tmp/...` succeeds with exit `0`.

### Additional information

Fix PR: `<PR_URL>` (carries the full explanation, unit tests, and live before/after/regression traces). Raw proof logs: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/41a231e59c671c1d23ae08b9bae6ea69cb06e7b2/proofs/QubesOS__qubes-core-qrexec__validateparser-include-bounds/README.md

Written with AI assistance.
