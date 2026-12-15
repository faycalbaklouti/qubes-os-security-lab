# Planned retitle and security grounds: Kicksecure/tor-control-panel#6

- **Target URL:** https://github.com/Kicksecure/tor-control-panel/issues/6
- **Target ref:** `Kicksecure/tor-control-panel#6`
- **Old title:** `tcp-write-torrc omits exit 1 on validation failure and unicode-show -- fails every call [bug:low]`
- **New title:** `tcp-write-torrc omits exit 1 on validation failure and unicode-show -- fails every call [sec:low]`
- **Tag change:** `[bug:low]` -> `[sec:low]`
- **Proof permalink:** https://github.com/faycalbaklouti/qubes-os-security-lab/blob/5114cceb12bfd690c00efb311ea8ca695a8df825/proofs/Kicksecure__tor-control-panel__7/README.md
- **Root cause category:** `R3-low-prio-default`

## Body insertion (insert only; do not modify any existing or human-quoted sentence)

**Insert as a new paragraph right after:** Paragraph 1 ("In tcp-write-torrc (1c65cc0f), validation failures in tcp-validate-torrc or unicode-show...")

```markdown
Security grounds: under user-sysmaint-split, unprivileged user can invoke root's leaprun tcp-write-torrc to bypass validation and write arbitrary torrc lines or a ClientTransportPlugin exec path into root-owned /usr/local/etc/torrc.d/40_tor_control_panel.conf. Priority is low because user is in debian-tor and plugin execution was not run. Shown: on Qubes-Whonix 18 (Kicksecure/tor-control-panel#7), leaprun wrote arbitrary options and an exec path with rc=0.
```

## Judge notes

SFX blindly defaulted `[low priority]` to `bug:low`. 0 comments. Insert paragraph after paragraph 1.
