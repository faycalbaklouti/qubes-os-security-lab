# qubesd start: look up qubes by name without sorting them

ben-grande asked on [QubesOS/qubes-core-admin#855](https://github.com/QubesOS/qubes-core-admin/pull/855#issuecomment-7802603899)
why a qubesd restart takes so long. He asked for a pull request that speeds up the start, and whether the `__lt__` of
the qube classes is slow when looping `app.domains`. This page holds the measurements, the change and its tests.

The pull request is [QubesOS/qubes-core-admin#1046](https://github.com/QubesOS/qubes-core-admin/pull/1046). In his
[review](https://github.com/QubesOS/qubes-core-admin/pull/1046#issuecomment-7837353740), ben-grande asked for numbers
from R4.4 next to the R4.3 ones. So this page also has the load of qubes.xml on R4.4 and the qubesd restart on R4.3.

## Result

`__lt__` itself is cheap, but qubesd calls it far too often. Every lookup of a qube by name sorts all qubes first, and
so does every `in` check on `app.domains`. Loading qubes.xml makes about ten such lookups per qube. With 316 qubes, one
load in qubesd on R4.4 called `QubesVM.__lt__` 1,187,865 times. The change scans the collection's dict in these two
cases. That leaves 390,285 calls, from loops over all qubes and from lookups by qube object.

{{RESULT_TABLE}}

The values are medians, with the minimum and maximum in brackets. Each arm had 40 restarts or 50 loads. The restarts
ran with the packages installed, nested in QEMU/KVM on both releases. The loads ran the code in a new process for each
run, on bare metal for R4.3 and nested for R4.4. KSM was off everywhere. The machines and the copies of qubes.xml
differ between the releases, so compare the two columns of one release, not the releases with each other. The change
matters with many qubes: with 16 qubes, it saves 1-2 ms. On R4.3 a restart isn't measurably faster with the change,
because most of its time goes to libvirt calls from the block extension, which main caches (see the R4.3 lab below).

## The change

Three commits on `main` fb2b66d8. The head is `2e8bd66073a801a0364441485155b39d954ec2c1`, and its tree is
`12a7c7a700e7b0fb700ef17fb63f81c75d287e11`. The series is in `review/round-2/series.patch`. On the pull request the
commits are signed, so their hashes differ: there the head is `f191e17f304bcb18e9dd80d31a338938b06d11e4`, with the same
tree.
