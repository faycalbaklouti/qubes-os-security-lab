# Planned retitle and security grounds: Whonix/qubes-whonix#10

- **Target URL:** https://github.com/Whonix/qubes-whonix/issues/10
- **Target ref:** `Whonix/qubes-whonix#10`
- **Old title:** `replace-ips follows user-controlled symlinks under /home as root [bug:low]`
- **New title:** `replace-ips follows user-controlled symlinks under /home as root [sec:low]`
- **Tag change:** `[bug:low]` -> `[sec:low]`
- **Proof permalink:** https://github.com/faycalbaklouti/qubes-os-security-lab/blob/6231894643f731e1e3cd2fb5de27dd07f67bfc32/proofs/Whonix__qubes-whonix__11/README.md
- **Root cause category:** `R3-low-prio-default`

## Body insertion (insert only; do not modify any existing or human-quoted sentence)

**Insert as a new paragraph right after:** Paragraph 1 ("replace-ips runs as root from qubes-whonix-postinit.service...")

```markdown
Security grounds: under user-sysmaint-split, unprivileged user can plant a symlink under /home/user so root's boot-time replace-ips rewrites tracked IP strings inside a root-owned 0600 file, crossing the user-to-root integrity boundary. Priority is low because only IP-string replacement, not arbitrary content write, was shown. Shown: on Qubes-Whonix 18 (Whonix/qubes-whonix#11), replace-ips rewrote a root-owned 0600 file under /rw.
```

## Judge notes

SFX blindly defaulted `[low priority]` to `bug:low`. 0 comments. Insert paragraph after paragraph 1.
