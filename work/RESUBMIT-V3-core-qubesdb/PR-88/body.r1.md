dom0 runs one qubesdb daemon per qube, and that daemon keeps every write the qube forwards, with no limit on how much it stores. Root in a qube can make this dom0 process use more and more memory just by writing new keys.

With this change, dom0's daemon refuses a write from the qube if the write would grow its copy of that qube's database past 16 MiB. The size counts each entry plus its value, so entries with empty values also count toward the limit. When a write replaces a value, the old value counts as freed. A refused write is dropped with `discard_data_and_send_error()` and answered with an error, and the connection stays open. Writes from dom0 are never refused, but dom0's own entries count toward the size. Normal qubes use 1.7 to 11 KB, counted the same way, so the limit is more than 1,000 times that.

One limitation: inside the qube, `qubesdb-write` still reports success, and the qube's own copy keeps every entry. Only dom0's copy stops growing.

Please check that `qubesdb_write()` and `qubesdb_remove()` are the only places where entries are added or freed, because the size counter depends on that.

<details><summary><strong>Testing and verification</strong></summary>

I ran this on bare-metal Qubes OS 4.3.2 with Fedora 44 qubes. One qube used a build of `main` and one used this branch, both inside the qube and as dom0's daemon for it. As root in each qube, I wrote 40,000 entries of 3,000 bytes. With `main`, dom0's daemon grew from 2,196 to 124,072 KiB RSS and kept all 40,000 entries. With this branch, it stopped at 5,418 entries and 18,716 KiB. Before and after the flood, normal use behaved the same on both builds: start, a dom0 write reaching the qube, `qubesdb-rm`, watches, `systemctl restart qubes-db` in the qube, and shutdown. I did not build the Windows target, and I did not show a dom0 out-of-memory failure. Full logs: PROOF_URL

</details>

<details><summary>Decisive lines</summary>

```text
main: dom0 daemon RSS 2196 -> 124072 KiB, entries under /l3/ in dom0's copy: 40000, 168 s
  dom0 daemon log: 0 x ''
this PR: dom0 daemon RSS 2208 -> 18716 KiB, entries under /l3/ in dom0's copy: 5418, 168 s
  dom0 daemon log: 34582 x 'database size limit reached, refusing write from VM'
```

Each line starts with the build the qube ran. The proof page has the log with the qube names.

</details>

Written with AI assistance: AI models found the problem, wrote the patch and this text, and ran the builds and the bare-metal tests. No step was checked by hand.
