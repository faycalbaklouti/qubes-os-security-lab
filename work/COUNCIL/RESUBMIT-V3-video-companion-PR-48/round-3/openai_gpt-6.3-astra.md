BLOCKING: none

NON-BLOCKING:
- Smallest fix | Exit with status 1 after reporting an unsupported webcam port. The diff does only that.
- State ownership | `Webcam.__init__` owns the port ID. `sender/webcam.py:39` checks it, line 42 exits on rejection, and line 43 stores the accepted ID. No duplicate validation or scheduling.
- Existing code | Searched for `dev-video0`, `untrusted_port_id`, `Unsupported webcam port` and `sys.exit(1)`. The fix follows the argument errors at `sender/webcam.py:52,59,65`. No shared port validator exists.
- Removals and tests | Nothing to delete. No tests added or changed. `tests/qvctests/integ.py:159,210,256` exercises webcam streaming, not just guards. None covers unsupported ports.
- Scope | Only unsupported port requests now stop before `Service.main` at `sender/webcam.py:77`. The comparison, default port, supported requests and resolution handling remain unchanged.

CHOICE: n/a
VERDICT: ship
