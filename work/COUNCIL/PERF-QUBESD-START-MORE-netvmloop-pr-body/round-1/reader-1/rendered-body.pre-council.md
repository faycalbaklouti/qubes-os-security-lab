At load, qubesd checks each qube with a netvm for loops by looking for its netvm in `get_vms_connected_to()`. It collects all downstream qubes, reading every qube's netvm at each step. This makes the check quadratic. With 316 qubes (300 behind sys-firewall), qubesd reads the netvm default 187,270 times per start. After #1046, only the block extension's handler (#1047) costs more at startup.

Instead, follow the netvm chain from the netvm back toward the qube, tracking visited qubes in a set as the guivm loop checks do. The load check and the netvm and default_netvm setters all replace the same membership test with this walk. Like the old search, the walk stops at a loop that excludes the qube.  This saves about 0.3 s of a 2.9 s restart with 316 qubes and nothing with 16.

[collapsed: Testing and verification]

[collapsed: Restart, R4.4 lab, 316 qubes]

[collapsed: Call counts, one qubesd start with 316 qubes]

[collapsed: Loop at load]

[collapsed: Unit tests]

Asked for in https://github.com/QubesOS/qubes-core-admin/pull/1046#issuecomment-7837353740.

Written with AI assistance: Claude Opus 5.5 wrote the code, the tests and this text and ran the benchmarks and the tests; GPT 6.3 Astra reviewed the plan and the shape of the tree and cut this text; nothing was checked by hand.
