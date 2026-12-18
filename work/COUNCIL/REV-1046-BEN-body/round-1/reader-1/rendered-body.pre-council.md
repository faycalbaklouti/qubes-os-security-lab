Loading qubes.xml gets slow with many qubes. Each name lookup and `in` check iterates over the collection, sorting all qubes first. The loader makes about ten lookups per qube, including dom0 for the default guivm and audiovm. With 316 qubes, one load in qubesd sorted all qubes 4,089 times and called `QubesVM.__lt__` 1,187,865 times. Every Admin API call also looks up its source and destination qube by name.

Name lookups and `in` checks now scan the dict directly. `add()` rejects duplicate names, and `in` doesn't depend on order. `app.domains` still iterates over dom0 first, then by name.

UUID and qube object lookups still use sorted order. `add()` allows duplicate UUIDs, so changing the order could return a different qube.

[collapsed: Testing and verification]

[collapsed: Restart and load in qubesd, nested Qubes OS 4.4]

[collapsed: Restart and load in qubesd, nested Qubes OS 4.3.2]

[collapsed: Load of qubes.xml, bare metal Qubes OS 4.3.2]

[collapsed: Load of qubes.xml, nested Qubes OS 4.4]

[collapsed: Unit tests, CI container]

Asked for in https://github.com/QubesOS/qubes-core-admin/pull/855#issuecomment-7802603899.

Written with AI assistance: Claude Opus 5.5 wrote the code, the tests and this text and ran the benchmarks and the tests, GPT 6.3 Astra reviewed the plan and the tree's shape and cut this text, and nothing was checked by hand.
