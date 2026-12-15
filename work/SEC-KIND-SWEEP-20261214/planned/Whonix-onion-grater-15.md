# Planned retitle and security grounds: Whonix/onion-grater#15

- **Target URL:** https://github.com/Whonix/onion-grater/issues/15
- **Target ref:** `Whonix/onion-grater#15`
- **Old title:** `Regexes with a top-level `|` bypass the `$` anchor, opt-in profiles allow cross-VM onion control and DisableNetwork, and the merger crashes on empty events [bug:mid]`
- **New title:** `Regexes with a top-level `|` bypass the `$` anchor, opt-in profiles allow cross-VM onion control and DisableNetwork, and the merger crashes on empty events [sec:mid]`
- **Tag change:** `[bug:mid]` -> `[sec:mid]`
- **Proof permalink:** https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d6b9a4618e18182c8dc6d745dcd107cac27d72a1/proofs/Whonix__onion-grater__16/qubes-whonix/README.md
- **Root cause category:** `R4-stale-pre-e2e`

## Body insertion (insert only; do not modify any existing or human-quoted sentence)

**Insert as a new paragraph right after:** Paragraph 1 ("Four bugs in onion-grater (347c8f0a) affect Qubes-Whonix sys-whonix deployments with opt-in profiles:")

```markdown
Security grounds: a compromised Whonix-Workstation sharing a gateway under an opt-in profile (Bisq, OnionShare, Cwtch or Haveno) can watch other workstations' onions via HS_DESC, list or delete their onions and disable Tor, breaking cross-workstation isolation. Affects shared gateways using those opt-in profiles. Shown: on Whonix 18 KVM and Qubes-Whonix 18 (Whonix/onion-grater#16), workstation A captured 32 to 39 HS_DESC events from workstation B.
```

## Judge notes

SFX ran before the real-Tor Whonix 18 KVM and Qubes-Whonix 18 proofs landed in #16. 0 comments. Insert paragraph after paragraph 1.
