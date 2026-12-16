Each qube's qubesdb daemon in dom0 stores every forwarded write without a size limit. Root in a qube can keep growing this process's memory use by adding keys.

dom0's daemon now refuses writes from the qube that would grow its database copy past 16 MiB. The limit counts each entry plus its value, even when the value is empty. Replacing a value frees its old size from the count. The daemon discards refused writes, returns an error and keeps the connection open. Writes from dom0 always succeed under this limit but count toward it. By the same measure, normal qubes use 1.7 to 11 KB, less than a thousandth of the limit.

Only dom0's copy stops growing. Inside the qube, `qubesdb-write` still reports success and the local copy keeps every entry.

Please check that only `qubesdb_write()` and `qubesdb_remove()` add or free entries. The counter depends on it.

[collapsed: Testing and verification]

[collapsed: Decisive lines]

Written with AI assistance: AI models found the problem, wrote the patch and this text, and ran the builds and the bare-metal tests. No step was checked by hand.
