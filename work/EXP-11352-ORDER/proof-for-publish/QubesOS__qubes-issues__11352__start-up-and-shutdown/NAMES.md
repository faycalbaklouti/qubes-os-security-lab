# Names used in these logs

The test ran on a shared bare-metal Qubes OS 4.3.2 machine, so the qubes had
unique names there. In this folder they carry role names:

| Role name | What it is |
|---|---|
| `client` | the qube whose rules allow one UDP destination and drop the rest; it sends the probe traffic |
| `firewall` | the firewall qube (the role of sys-firewall): an app qube that provides network |
| `firewall-2` | a second firewall qube, for the netvm-change cases |
| `disp-firewall` | a named disposable firewall qube (how sys-firewall is often set up) |
| `disp-template` | its disposable template |
| `upstream` | the firewall qubes' net qube (the role of sys-net); it records what got through |
| `test-template` | a clone of fedora-44-xfce with the probe unit added; every test qube uses it |
| `bare-metal-host` | the test machine's dom0 |

Test files carry plain names here as well: the probe unit `probe.service`, the slow-start hook
`50-slow-start`, and the start-failure injector's flag `/rw/config/fail-flag` (the injector comes
from the earlier proof linked in the README and names it `earlier-proof` in its error message).
