# sdwdate suspend-pre fails to enable timesync-fail-closed on Qubes resume

A compromised clock qube can push the system clock forward during suspend so that resumed Whonix qubes wake on an attacker-chosen clock with full Tor access open before time sync completes. The attacker controls the timestamp returned by the clock qube to dom0, which Xen resume applies to both the Whonix Gateway and the Whonix Workstation. That clock jump breaks the post-resume `timesync-fail-closed` boundary that the suspend hook tries to enforce. Live bare-metal tests on Qubes OS 4.3.2 with Whonix 18 showed both qubes staying in full firewall mode across suspend and resume while Xen resume snapped their clocks forward by two hours and three days.

## Security grounds and priority

- Attacker and control: a compromised net qube acting as the default clock qube, controlling the timestamp sent to dom0 before resume.
- Boundary crossed: untrusted net qube through dom0 and Xen resume wallclock into the post-resume `timesync-fail-closed` boundary of Whonix Gateway and Whonix Workstation.
- Precondition: default Qubes OS 4.3.2 with Whonix 18 (`sdwdate` 3:28.5-1 and `whonix-firewall` 3:18.9-1, unchanged on upstream heads) across a normal Qubes suspend and resume.
- Shown live: `suspend-pre` logs that it entered fail-closed mode, yet both firewall scripts log full mode and leave ports 5300, 9040, and 9150 open. Real Xen suspend and resume snap both qubes forward to the steered dom0 clock (`+7196.3s` and `+259196.3s`), so running workstation applications can send Tor traffic before post-resume time sync finishes.

Priority is `low` (`sec:low`). A reviewer may also weigh `bug:low` because Whonix 18 defaults to full firewall mode on normal boot for usability. On suspend and resume, however, `suspend-pre` removes the time-sync success markers and explicitly invokes the firewall to close Tor access until time sync recovers.

## Root cause

`/usr/libexec/sdwdate/suspend-pre` (line 77 on upstream head, line 79 in shipped 3:28.5-1) invokes:

```bash
firewall_mode="timesync-fail-closed" whonix_firewall
```

In `whonix-firewall` (commit `29e36b6`), the main entry point sources the firewall config directory before checking the mode. Both default gateway and workstation config files unconditionally assign `firewall_mode=full`, overwriting the environment variable. Only passing `--mode timesync-fail-closed` on the command line takes precedence over config files.

## Live bare-metal verification

We ran four real Xen suspend and resume tests on bare-metal Qubes OS 4.3.2 using the real Qubes suspend hooks, `virsh dompmsuspend`, `qvm-sync-clock`, and `virsh dompmwakeup`.

- In all four arms (`+2h`, `+3d`, `-3d`, `-2h`), `suspend-pre` logged fail-closed mode while both gateway and workstation firewalls logged `OK: Running in full mode.` and kept `vif*` accept rules on ports 5300, 9040, and 9150.
- Forward dom0 skew snapped both resumed qubes forward by `+7196.3s` (`+2h` arm) and `+259196.3s` (`+3d` arm). Backward dom0 skew did not step the resumed qubes backward because Linux `timekeeping_resume()` ignores negative sleep deltas.
- Live dry-runs on both qubes confirmed that passing the environment variable selects full mode, while passing `--mode timesync-fail-closed` selects fail-closed mode and blocks all internal TCP ports except 9108.

Written with AI assistance: an AI model audited the code, ran the bare-metal tests, and drafted this internal note with no manual checks yet.
