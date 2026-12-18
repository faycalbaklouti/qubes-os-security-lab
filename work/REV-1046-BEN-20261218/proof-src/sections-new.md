### Installed packages in the R4.3 lab

A new Qubes OS 4.3.2 lab ran the same A/B as the R4.4 lab, nested on the same host. `method/r43/build-core-dom0-r43.sh`
built qubes-core-dom0 with the repository's spec from release4.3 at d092db8b, and from the same commit with the fix
cherry-picked onto it. Its `qubes/app.py` is the one of the bare-metal arms below. `method/r43/setup-r43.sh` updated dom0
from current and security-testing, created halted AppVMs up to 316 qubes and defined every qube in libvirt, as in the
R4.4 lab. dom0 then rebooted into the updated Xen and kernel. The four sessions are the ones of the R4.4 lab
(`method/r43/ab-run.sh`, `method/r43/session-ab.sh`), with this lab's packages. Each session put the original package
back at the end, qubes-core-dom0 4.3.53-1 from the update, and `rpm -V` showed only the changed mode of
`/var/run/qubes`, as before the first session. Then `method/r43/to116.sh` removed 200 qubes and ran the same four
sessions with 116 qubes.

Medians in ms, with the range in brackets. Each arm had 40 restarts and 20 loads, from its two sessions. The counts
are for one load, and they were the same in every load of an arm.

R43_LAB_TABLE

R43_SPREAD_PARAGRAPH

A restart takes much longer on R4.3, and most of it isn't sorting. Under cProfile, one load of the release4.3 arm with
316 qubes took 30.6 s (`profile_top25` in `results/lab-r43/inproc-stock-a.json`). 20.9 s of it went to the block
extension's `domain-load` handler. For every qube, `get_device_attachments()` checks whether each qube is running. On
release4.3 each check asks libvirt: one load made 100,489 such checks, which spent 18.8 s in libvirt. main caches that
answer since bec21370 ("Cache libvirt domain state"). Sorting took 3.5 s of the profile.

### Load of qubes.xml in the R4.4 lab

The R4.4 lab ran the bare-metal A/B again, with the same scripts, sizes and rounds (`method/bm-ab.sh`). One arm ran
main at fb2b66d8, and the other arm ran the head of the pull request, f191e17f, both from `PYTHONPATH`. Each copy is
the lab's qubes.xml plus clones of `vault`. Two other nested VMs ran on the host at the same time, with a load average
of 12-15 on 32 CPUs (`results/lab-r44-load/host-load.log`). That affects both arms alike.

Medians in ms, with the range in brackets, of 50 loads per arm and size:

| qubes | arm | load | sorts per load | `QubesVM.__lt__` calls per load |
|---|---|---|---|---|
| 16 | main | 18 (16-24) | 171 | 2295 |
| 16 | this branch | 17 (15-23) | 21 | 315 |
| 116 | main | 161 (134-233) | 1371 | 144095 |
| 116 | this branch | 100 (83-135) | 321 | 36915 |
| 316 | main | 935 (845-1203) | 3771 | 1087695 |
| 316 | this branch | 472 (432-625) | 921 | 290115 |

In offline mode, release4.3 with the fix sorts the qubes twice per load, in the two loops of `load()` itself. main with
the change still sorts them 921 times with 316 qubes. The change is the same on both, so main loops over all qubes, or
looks qubes up by UUID or by qube object, more often during a load, and those still sort.
