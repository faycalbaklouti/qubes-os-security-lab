# FACTS: edit of Whonix/onion-grater#15 (our issue, no comments by anyone)

Title stays: `Opt-in profiles let a workstation see other workstations' onion services [sec:mid]`

Why the edit: the current body lists four bugs and says a workstation can list or delete other workstations' onion services (`GETINFO onions/current`, `DEL_ONION`). The listing claim is wrong (tor answers `onions/current` per control connection, and onion-grater gives each client its own tor connection), the `DEL_ONION` part was never shown, and the regex-anchor, `DisableNetwork` and merger items are not security issues and are no longer part of #16. The PR now fixes only the `HS_DESC` problem and says `Fixes #15`, so the issue must describe that problem only. No one has quoted or commented on the issue.

## What the new body says (facts, in order)

- Security grounds: a compromised Whonix-Workstation can learn which onion services the other workstations behind the same Whonix-Gateway (sys-whonix on Qubes-Whonix) publish and look up, including onions they visit over SOCKS. It only needs its own control-port connection, which onion-grater filters. Precondition: two or more workstations on one gateway and one of the opt-in profiles that allow `HS_DESC` (40_bisq, 40_cwtch, 40_haveno, 40_onionshare); the default profile allows neither `HS_DESC` nor `HSFETCH`.
- Cause, one sentence: tor sends every `HS_DESC` event to every control connection that subscribed, and onion-grater passes them all on.
- Shown: on Qubes-Whonix 18 (Qubes OS 4.3.2) with the shipped onion-grater 3:14.4-1 and the Bisq profile, workstation A received all 39 `HS_DESC` events caused by workstation B's onion service and lookups (record: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d6b9a4618e18182c8dc6d745dcd107cac27d72a1/proofs/Whonix__onion-grater__16/qubes-whonix/README.md). The same happens on a Whonix 18 KVM gateway with the shipped package and with `master` (PROOF_URL).
- Fix: #16.
- Last line: `Written with AI assistance: AI agents found the bug, wrote this text and ran the tests, with nothing checked by hand.`
