At load, the netvm loop check takes time proportional to the square of the qube count. For each qube with a netvm, qubesd searches all downstream qubes for that netvm, reading every qube's netvm at each step. With 316 qubes (300 behind sys-firewall), qubesd reads the netvm default 187,270 times per start.

At load and in the netvm and default_netvm setters, the check now follows the netvm chain back towards the qube. It tracks visited qubes in a set, as the guivm loop checks do. The walk still stops at a loop that excludes the qube. With 316 qubes, this saves about 0.3 s of a 2.9 s restart. With 16 qubes, qubes.xml loads no faster.

[collapsed: Testing and verification]

[collapsed: Restart, R4.4 lab, 316 qubes]

[collapsed: Call counts, one qubesd start with 316 qubes]

[collapsed: Loop at load]

[collapsed: Unit tests]

Asked for in https://github.com/QubesOS/qubes-core-admin/pull/1046#issuecomment-7837353740.

Written with AI assistance: Claude Opus 5.5 wrote the code, the tests and this text and ran the benchmarks and the tests, GPT 6.3 Astra reviewed the plan and the shape of the tree and cut this text, and nothing was checked by hand.
