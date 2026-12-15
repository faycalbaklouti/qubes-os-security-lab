# Planned retitle and security grounds: Whonix/qubes-whonix#11

- **Target URL:** https://github.com/Whonix/qubes-whonix/pull/11
- **Target ref:** `Whonix/qubes-whonix#11`
- **Old title:** `replace-ips: open /home config paths with O_NOFOLLOW [bug:low]`
- **New title:** `replace-ips: open /home config paths with O_NOFOLLOW [sec:low]`
- **Tag change:** `[bug:low]` -> `[sec:low]`
- **Proof permalink:** https://github.com/faycalbaklouti/qubes-os-security-lab/blob/6231894643f731e1e3cd2fb5de27dd07f67bfc32/proofs/Whonix__qubes-whonix__11/README.md
- **Root cause category:** `R3-low-prio-default`

## Body insertion (insert only; do not modify any existing or human-quoted sentence)

**Insert as a new paragraph right after:** Paragraph 1 ("At boot, qubes-whonix-postinit.service runs /usr/lib/qubes-whonix/replace-ips as root...")

```markdown
Security grounds: under user-sysmaint-split, unprivileged user can symlink ~/.xchat2/xchat.conf to a root-owned 0600 file so root's replace-ips rewrites tracked IP strings in that file at boot, crossing the user-to-root integrity boundary. Priority is low because only IP substitution was shown. Shown: on Qubes-Whonix 18, stock f4176a73 rewrote a root-owned 0600 file under /rw; this PR refuses the symlink.
```

## Judge notes

Fixes Whonix/qubes-whonix#10. 0 comments. Insert paragraph after paragraph 1.
