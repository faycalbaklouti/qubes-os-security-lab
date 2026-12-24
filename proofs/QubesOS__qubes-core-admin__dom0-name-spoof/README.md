# qvm-create on Qubes OS 4.3.2 accepts Dom0, DOM0, and domain-0 as qube names

On Qubes OS 4.3.2 with `qubes-core-dom0-4.3.51-1.fc41.noarch`, `qvm-create --label black` succeeded for the names `Dom0`, `DOM0`, and `domain-0`. Each resulting AppVM was listed with the `black` label in the `Halted` state.

The relevant name check is `qubes.vm.validate_name()` in `qubes-core-admin` (`qubes/vm/__init__.py`). Based on the source, the exact lowercase name `dom0` is rejected elsewhere, but these variants are not.

## Live output

```text
=== CREATE Dom0 ===
RC=0
Dom0  Halted  AppVM  black  fedora-44-xfce  sys-firewall
=== CREATE DOM0 ===
RC=0
DOM0  Halted  AppVM  black  fedora-44-xfce  sys-firewall
=== CREATE domain-0 ===
RC=0
domain-0  Halted  AppVM  black  fedora-44-xfce  sys-firewall
```

All three throwaway qubes were removed immediately with `qvm-remove -f`.

## Scope and limits

No end-to-end security impact was demonstrated. None of the qubes were started, and no GUI window or menu was captured, so the test does not show that a user could mistake one of these qubes for `dom0`.

Paranoid-mode backup restore and direct Admin API calls from another qube were not tested. `DoM0` was not part of the live test.

Qubes OS 4.4 was not boot-tested. The same validation check was noted in the `r44` source, but its runtime behavior was not observed.

Written with AI assistance: Gemini 4 Neon discovered and ranked the lead, Gemini Helium ran the live Qubes OS 4.3.2 test and wrote the original proof note, Claude Sonnet 5.6 rewrote this proof note, and no human checked it by hand.
