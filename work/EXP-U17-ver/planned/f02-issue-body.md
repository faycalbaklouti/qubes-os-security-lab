### Qubes OS release

Qubes OS 4.3.2 (`qubes-core-qrexec-4.3.15-1.fc41.x86_64`; same code on `qubes-core-qrexec` `main` `af105736`).

### Brief summary

`ValidateParser` (used by `PolicyAdmin`) does not enforce directory bounds on `!include`, `!include-service`, or `!include-dir` directives, letting an opt-in Policy Admin client open `dom0` files readable by the `dom0` user (`user`, group `qubes`) and leak tokens through `PolicySyntaxError` messages on stderr, or include directories outside `/etc/qubes/policy.d`.

### Steps to reproduce

1. Delegate `policy.include.Replace +demo` to an AppVM for a service file `!include-service my.Svc * include/demo`.
2. From the AppVM, send `printf 'any\n!include /home/user/secret.txt\n' | qrexec-client-vm dom0 policy.include.Replace+demo`.

### Expected behavior

Validation rejects any `!include*` path resolving outside `/etc/qubes/policy.d` and `/etc/qubes/policy.d/include` without opening the target file.

### Actual behavior

`qubes-policy-admin` opens `/home/user/secret.txt` and returns `Policy change validation failed: /home/user/secret.txt:1: invalid action: <token>` on stderr; `!include-dir /tmp/...` succeeds with exit 0.

### Additional information

Fix PR: `<PR_URL>` (carries the full explanation, unit tests, and live before/after traces). Raw proof logs: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/3ac0e35601d502d59558ab0469e4da1c856d4dc9/proofs/QubesOS__qubes-core-qrexec__validateparser-include-bounds/README.md

Written with AI assistance.
