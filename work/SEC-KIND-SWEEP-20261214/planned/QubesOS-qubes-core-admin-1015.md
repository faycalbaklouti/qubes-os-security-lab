# Planned retitle and security grounds: QubesOS/qubes-core-admin#1015

- **Target URL:** https://github.com/QubesOS/qubes-core-admin/pull/1015
- **Target ref:** `QubesOS/qubes-core-admin#1015`
- **Old title:** `dispvm: refresh preloads on template firewall or tag change [bug:mid]`
- **New title:** `dispvm: refresh preloads on template firewall or tag change [sec:mid]`
- **Tag change:** `[bug:mid]` -> `[sec:mid]`
- **Proof permalink:** https://github.com/faycalbaklouti/qubes-os-security-lab/blob/746360e143b384d4eac136cd1883124e0c865d82/proofs/QubesOS__qubes-core-admin__1015/README.md
- **Root cause category:** `R2-folder02-proxy`

## Body insertion (insert only; do not modify any existing or human-quoted sentence)

**Insert as a new paragraph right after:** Paragraph 1 ("Updating a disposable template's firewall rules or tags does not mark already-preloaded disposables outdated...")

```markdown
Security grounds: untrusted code in a disposable started after its template's firewall is tightened to drop still gets network access from waiting preloaded disposables, bypassing the updated firewall policy until they are used. Affects opt-in preloaded disposables (preload-dispvm-max >= 1). Shown: on Qubes OS 4.3.2 (4.3.53), 3/3 pings left the NetVM from the stale preload; this PR replaces it and drops all 3.
```

## Judge notes

Fixes QubesOS/qubes-issues#11372. Only codecov comment. Insert paragraph after paragraph 1.
