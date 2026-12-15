# Planned retitle and security grounds: arkenoi/qubes-dispvm-fetch#2

- **Target URL:** https://github.com/arkenoi/qubes-dispvm-fetch/pull/2
- **Target ref:** `arkenoi/qubes-dispvm-fetch#2`
- **Old title:** `Restrict --file/--sha256 receive() to requested member [bug:low]`
- **New title:** `Restrict --file/--sha256 receive() to requested member [sec:low]`
- **Tag change:** `[bug:low]` -> `[sec:low]`
- **Proof permalink:** https://github.com/faycalbaklouti/qubes-os-security-lab/blob/253190c1563b1b819f3cdf50124fae7fa1fb88b9/proofs/arkenoi__qubes-dispvm-fetch__2/README.md
- **Root cause category:** `R3-low-prio-default`

## Body insertion (insert only; do not modify any existing or human-quoted sentence)

**Insert as a new paragraph right after:** Paragraph 1 ("In --file --sha256 mode, qubes-dispvm-fetch checks the hash of the requested file...")

```markdown
Security grounds: a compromised disposable can add extra unverified tar members alongside the hash-checked file so dom0 writes attacker-supplied files into its output directory while logging SHA-256 verified in dom0, crossing the disposable-to-dom0 boundary. Priority is low because this is a community tool and files stay mode 0644 there. Shown: on Qubes OS 4.3.2 dom0, stock 1cb87db wrote planted-extra.txt into dom0; this PR rejects it.
```

## Judge notes

Fixes arkenoi/qubes-dispvm-fetch#1. 0 comments. Insert paragraph after paragraph 1.
