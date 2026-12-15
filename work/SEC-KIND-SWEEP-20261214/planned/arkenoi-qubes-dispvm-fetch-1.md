# Planned retitle and security grounds: arkenoi/qubes-dispvm-fetch#1

- **Target URL:** https://github.com/arkenoi/qubes-dispvm-fetch/issues/1
- **Target ref:** `arkenoi/qubes-dispvm-fetch#1`
- **Old title:** `--file / --sha256 mode extracts extra unverified tar members into dom0 [bug:low]`
- **New title:** `--file / --sha256 mode extracts extra unverified tar members into dom0 [sec:low]`
- **Tag change:** `[bug:low]` -> `[sec:low]`
- **Proof permalink:** https://github.com/faycalbaklouti/qubes-os-security-lab/blob/253190c1563b1b819f3cdf50124fae7fa1fb88b9/proofs/arkenoi__qubes-dispvm-fetch__2/README.md
- **Root cause category:** `R3-low-prio-default`

## Body insertion (insert only; do not modify any existing or human-quoted sentence)

**Insert as a new paragraph right after:** Paragraph 1 ("In --file / --sha256 mode (1cb87db8), receive() extracts extra tar entries...")

```markdown
Security grounds: a compromised disposable can append extra unverified tar entries in --file --sha256 mode so dom0 writes attacker-chosen files into the output directory while reporting SHA-256 verified in dom0, crossing the disposable-to-dom0 boundary. Priority is low because this is a community tool and files stay mode 0644 there. Shown: on Qubes OS 4.3.2 dom0 (arkenoi/qubes-dispvm-fetch#2), stock wrote planted-extra.txt into dom0.
```

## Judge notes

SFX blindly defaulted `[low priority]` to `bug:low`. 0 comments. Insert paragraph after paragraph 1.
