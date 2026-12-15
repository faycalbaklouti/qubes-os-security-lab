# Planned retitle and security grounds: Kicksecure/tor-control-panel#7

- **Target URL:** https://github.com/Kicksecure/tor-control-panel/pull/7
- **Target ref:** `Kicksecure/tor-control-panel#7`
- **Old title:** `Exit on torrc validation failure and check plugin args [bug:low]`
- **New title:** `Exit on torrc validation failure and check plugin args [sec:low]`
- **Tag change:** `[bug:low]` -> `[sec:low]`
- **Proof permalink:** https://github.com/faycalbaklouti/qubes-os-security-lab/blob/5114cceb12bfd690c00efb311ea8ca695a8df825/proofs/Kicksecure__tor-control-panel__7/README.md
- **Root cause category:** `R3-low-prio-default`

## Body insertion (insert only; do not modify any existing or human-quoted sentence)

**Insert as a new paragraph right after:** Paragraph 1 ("tcp-write-torrc, which runs as root through leaprun, checks the new Tor configuration...")

```markdown
Security grounds: under user-sysmaint-split, unprivileged user can pass invalid torrc lines or an arbitrary ClientTransportPlugin exec path to root's leaprun tcp-write-torrc and overwrite root-owned /usr/local/etc/torrc.d/40_tor_control_panel.conf. Priority is low because user is in debian-tor and plugin execution was not tested. Shown: on Qubes-Whonix 18, base 1c65cc0f wrote all hostile payloads with rc=0; this PR exits 1.
```

## Judge notes

Fixes Kicksecure/tor-control-panel#6. 0 comments. Insert paragraph after paragraph 1.
