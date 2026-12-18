# RESPONSES, PERF-855-BEN-qubespr round 3 (shape on tree f549f1bb), critic openai/gpt-6.3-astra: shrink

All three blocking points are removals and all three are applied, fixed in the owner (no new branch), on branch
perf855-qpr3: head d86d2794536ac64a31e65bbd007aed19adc15981, tree d6eadb989b99e0d3e7f2784daaeaf1605f21d5c7.
git diff --shortstat origin/main: before 7 files changed, 312 insertions(+), 54 deletions(-); after 7 files changed, 293 insertions(+), 54 deletions(-).

1. Node object kept beside its XML. Applied as its own commit after Ben's two, "ext/pci: keep only the node XML of a
   PCI device": hostdev_details_xmldesc() keeps the XML string only; the lookup and the XML read happen once per device
   as before (test_000 checks one lookup over two listings).
2. HVM fixture and test_008. Both dropped: the commit "tests: run the PCI test qube in HVM mode" is gone and the test
   qube keeps its PVH default. The existing test_001_list_attached (default mode, three attached devices) is the
   regression test for dropping the PVH check: it fails at Ben's "Cache PCI devices" and passes after our PCI commit.
3. Identity check. Replaced by comparing the serialized forms; the two libvirt call counts stay.

Non-blocking points: no change. The standalone block lookup scanning every running qube and taking the last match
is stated in the block commit message ("A device looked up on its own still reads libvirt on every access, through the
same pass over all running qubes"); a device attached to two frontends at once can't happen through qubesd.

Round 3 was the last round council.py allows (MAX_ROUND 3). The new tree needs its own shape review: held for the
orchestrator to grant round 4 (GRANT-ROUND-4 in /srv/lanes/council/PERF-855-BEN-qubespr/), then run
python3 /srv/lanes/council.py --item PERF-855-BEN-qubespr --round 4 --kind shape ... on tree d6eadb989b99e0d3e7f2784daaeaf1605f21d5c7.
