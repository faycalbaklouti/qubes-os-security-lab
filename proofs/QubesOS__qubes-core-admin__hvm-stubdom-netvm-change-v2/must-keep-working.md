# Must keep working (written 2026-12-13 before the patched runs)

The change touches two code paths: the `property-pre-set:netvm` handler that runs for every qube's netvm change, and the `default_netvm` pre-set handler that runs for every qube on the default netvm. These are the user-visible behaviours those paths also serve, and the run that checks each one after the patch.

| # | Behaviour that must keep working | Checked by |
|---|---|---|
| 1 | A running PVH qube switches netvm (A → B → none → A) and its traffic follows each change | `06-regress.sh`, qube `a-pvh` |
| 2 | The same for a running PV qube | `06-regress.sh`, qube `b-pv` |
| 3 | The same for a running HVM with the Xen PV network driver, whose emulated card is unplugged | `06-regress.sh`, qube `hvmpv` |
| 4 | An HVM that uses its emulated card can get a new netvm while halted, and its traffic goes through the new one after start | `05-repro.sh`, last step |
| 5 | `qubes-prefs default_netvm` changes while PVH, PV and PV-driver HVM qubes run on the default netvm: all of them move to the new netvm and keep their network, and changing it back works the same way | `09-default.sh`, part 1 |
| 6 | When a `default_netvm` change is refused because an emulated-card HVM runs on the default netvm, every other running qube on it stays connected: its vif stays on the old netvm, its traffic keeps arriving there after the refusal, and `default_netvm` is unchanged | `09-default.sh`, part 2 |
| 7 | Setting the netvm an emulated-card HVM already uses is accepted, and so is resetting it to the same default | `09-default.sh`, part 3 |
| 8 | The existing unit tests of the touched modules keep passing | `unit.sh`, wider suites on main and with the fix |
