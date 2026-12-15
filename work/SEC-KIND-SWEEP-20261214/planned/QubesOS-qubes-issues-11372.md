# Planned retitle and security grounds: QubesOS/qubes-issues#11372

- **Target URL:** https://github.com/QubesOS/qubes-issues/issues/11372
- **Target ref:** `QubesOS/qubes-issues#11372`
- **Old title:** `Preloaded disposables keep stale firewall rules and tags after template changes [bug:mid]`
- **New title:** `Preloaded disposables keep stale firewall rules and tags after template changes [sec:mid]`
- **Tag change:** `[bug:mid]` -> `[sec:mid]`
- **Proof permalink:** https://github.com/faycalbaklouti/qubes-os-security-lab/blob/746360e143b384d4eac136cd1883124e0c865d82/proofs/QubesOS__qubes-core-admin__1015/README.md
- **Root cause category:** `R2-folder02-proxy`

## Body insertion (insert only; do not modify any existing or human-quoted sentence)

**Insert as a new paragraph right after:** ### Brief summary (after the existing paragraph, before ### Steps to reproduce)

```markdown
Security grounds: untrusted code in a newly started disposable can still make outbound connections after its disposable template's firewall is tightened to drop, bypassing dom0's updated firewall policy until waiting preloads are used up. Affects opt-in preloaded disposables (preload-dispvm-max >= 1). Shown: on Qubes OS 4.3.2 (4.3.53) with preload-dispvm-max=2, the first two disposables after setting drop still got HTTP 200.
```

## Judge notes

Parallel to #11318 [sec:high] and #11319 [sec:mid]; SFX demoted it solely for "folder 02 MEDIUM". 0 comments. Insert paragraph at end of Brief summary.
