# Qube name validation accepts Dom0, DOM0, and domain-0

`qubes.vm.validate_name()` in `qubes-core-admin` (`qubes/vm/__init__.py`) accepts `Dom0`, `DOM0`, `DoM0`, and `domain-0` (only exact lowercase `dom0` is rejected elsewhere). Combined with `label=black` during paranoid-mode backup restore or Admin API creation, an AppVM can take a name visually identical or nearly identical to `dom0` in window titles and menus.

## Live output (Qubes OS 4.3.2, `qubes-core-dom0-4.3.51-1.fc41.noarch`, `KSM=0`)

![Live Qubes OS 4.3.2 dom0 accepting qvm-create --label black for Dom0, DOM0, and domain-0](dom0-name-spoof-live-4.3.2.png)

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

## Untested scope

- Did not run a full paranoid-mode backup restore end to end or capture a started `Dom0` GUI window frame.
- Did not boot-test Qubes OS 4.4 (same validation check present in `r44`).

Written with AI assistance: Gemini 4 Neon discovered and ranked the lead, Gemini Helium ran the live Qubes OS 4.3.2 test and wrote this proof note, and no human checked it by hand.
