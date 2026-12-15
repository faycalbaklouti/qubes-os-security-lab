# Planned retitle and security grounds: Whonix/onion-grater#16

- **Target URL:** https://github.com/Whonix/onion-grater/pull/16
- **Target ref:** `Whonix/onion-grater#16`
- **Old title:** `Group regex anchors, isolate opt-in profiles, fix merger [bug:mid]`
- **New title:** `Group regex anchors, isolate opt-in profiles, fix merger [sec:mid]`
- **Tag change:** `[bug:mid]` -> `[sec:mid]`
- **Proof permalink:** https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d6b9a4618e18182c8dc6d745dcd107cac27d72a1/proofs/Whonix__onion-grater__16/qubes-whonix/README.md
- **Root cause category:** `R4-stale-pre-e2e`

## Body insertion (insert only; do not modify any existing or human-quoted sentence)

**Insert as a new paragraph right after:** Paragraph 1 ("Fixes the issues reported in #15. With any opt-in profile enabled...")

```markdown
Security grounds: a compromised Whonix-Workstation sharing a gateway under an opt-in profile (Bisq, OnionShare, Cwtch or Haveno) can see other workstations' onions via HS_DESC, list or delete their onions and disable Tor, breaking cross-workstation isolation. Affects opt-in profiles on shared gateways. Shown: on Whonix 18 KVM and Qubes-Whonix 18, workstation A saw 32 to 39 events about B's onions before and 0 after.
```

## Judge notes

Fixes Whonix/onion-grater#15. 0 comments. Insert paragraph after paragraph 1.
