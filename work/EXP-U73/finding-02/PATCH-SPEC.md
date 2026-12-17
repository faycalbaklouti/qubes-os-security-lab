# PATCH-SPEC: EXP-U73-02 (for Claude writer after EXP-U73-ver verification)

Note: Authored by Gemini 4 Neon (analysis only; no fix code written per 16 Dec rule).

## Problem
In `Kicksecure/sdwdate` (`HEAD` `8bc75a5fcfb5`, shipped `3:28.5-1`), `usr/libexec/sdwdate/suspend-pre:77` runs `firewall_mode="timesync-fail-closed" whonix_firewall`, which is overwritten by `firewall_mode=full` in `/etc/whonix_firewall.d/30_whonix_{gateway,workstation}_default.conf`.

## Recommended Fix Design (`Kicksecure/sdwdate`)
1. Change `usr/libexec/sdwdate/suspend-pre:77` from:
   `firewall_mode="timesync-fail-closed" whonix_firewall`
   to:
   `whonix_firewall --mode timesync-fail-closed`
2. Check dependency version in `debian/control` (if `whonix-firewall` is in Suggests/Breaks, note `--mode` was added in `whonix-firewall` `29e36b6`, already shipped in Whonix 18 `3:18.9-1`).
3. Verify live in 3 arms (stock, fixed, reverted) on bare-metal Qubes-Whonix 18:
   - After `qubes.SuspendPreAll`, `whonix-gateway-firewall` and `whonix-workstation-firewall` load `timesync-fail-closed` mode and reject workstation `9150`/`9040`/`5300` traffic while permitting `sdwdate` on `9108`.
   - After `qubes.SuspendPostAll` and `sdwdate` creating `/run/sdwdate/first_success`, `whonix-firewall-restarter` automatically reloads `whonix-firewall` into `full` mode and workstation `curl` on `9150` succeeds again!
   - Also check `whonix-firewall` regression when `firewall_mode=timesync-fail-closed` is configured in `/etc/whonix_firewall.d/` vs default `firewall_mode=full`.
