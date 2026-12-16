Each qube's qubesdb daemon in dom0 stores every forwarded write without a size limit. Root in a qube can keep growing this process's memory use by adding keys.

dom0's daemon now refuses writes from the qube that would grow its database copy past 16 MiB. The limit counts each entry plus its value, even when the value is empty. Replacing a value frees its old size from the count. The daemon discards refused writes, returns an error and keeps the connection open. Writes from dom0 always succeed under this limit but count toward it. By the same measure, normal qubes use 1.7 to 11 KB, less than a thousandth of the limit.

Only dom0's copy stops growing. Inside the qube, `qubesdb-write` still reports success and the local copy keeps every entry.

Please check that only `qubesdb_write()` and `qubesdb_remove()` add or free entries.

<details><summary><strong>Testing and verification</strong></summary>

I ran this on bare-metal Qubes OS 4.3.2 with Fedora 44 qubes. One qube ran `main`, the other this branch, each with the matching daemon in dom0. As root in each qube, I wrote 40,000 entries of 3,000 bytes. With `main`, dom0's daemon grew from 2,196 to 124,072 KiB RSS and kept all 40,000 entries. With this branch, it stopped at 5,418 entries and 18,716 KiB. Both builds behaved alike before and after the flood: start, a dom0 write reaching the qube, `qubesdb-rm`, watches, `systemctl restart qubes-db` in the qube, and shutdown. I neither built the Windows target nor demonstrated a dom0 out-of-memory failure. Full logs: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/13126cebda215952d9f80cde9cb8b9cdf37c2e55/proofs/QubesOS__qubes-core-qubesdb__88-rev2/README.md

</details>

<details><summary>Decisive lines</summary>

```text
main: dom0 daemon RSS 2196 -> 124072 KiB, entries under /l3/ in dom0's copy: 40000, 168 s
  dom0 daemon log: 0 x ''
this PR: dom0 daemon RSS 2208 -> 18716 KiB, entries under /l3/ in dom0's copy: 5418, 168 s
  dom0 daemon log: 34582 x 'database size limit reached, refusing write from VM'
```

Build labels replace qube names here. The proof page has the original log.

</details>

Written with AI assistance: AI models found the problem, wrote the patch and this text, and ran the builds and the bare-metal tests. No step was checked by hand.
