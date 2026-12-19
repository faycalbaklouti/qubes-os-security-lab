# Facts for the revised PR body of QubesOS/qubes-core-admin#1047 (draft, "Speed up PCI and block device listings [perf:low]")

Reader: ben-grande, the maintainer who reviews this PR. He asked (19 Dec): squash four commits into one with a
message covering all of them; "some of the timings are slow just on first run right? Can you make a table that
includes column of 'creating cache' and 'with cache'?"; try 10, 20 and 30 running qubes ("It doesn't need to be full
OSes"); close QubesOS/qubes-issues#10569 and #9902 from the commit message.

## What to write (only these pieces; the rest of the body stays word for word)

PIECE A replaces this part of the visible body, from "Ben's "Cache libvirt device nodes" ..." through the "Before
merging:" list (both items):

    Ben's "Cache libvirt device nodes" and "Cache PCI devices" are rebased onto main. qubesd caches dom0's PCI device list and node data for its lifetime, plus each running qube's attached PCI devices. Ben's commit assumes PCI hotplug is unsupported. Our changes:

    - device-attach, device-detach and domain-shutdown drop the qube's attachment cache. The next listing reads any assignments changed while the qube was halted from libvirt ([Marek's review on #819](https://github.com/QubesOS/qubes-core-admin/pull/819#discussion_r3537672500)).
    - qubesd caches only complete lists and clears both caches on qubes-close.
    - Drop the PVH check: `virt_mode` reports the configured mode, not the running mode.
    - Devices cache the node XML string, not the libvirt object.
    - Block devices share one `get_device_attachments()` pass per listing. Ben asked to omit his two block commits.
    - AdminVM gets a read-only `virt_mode`, as Ben asked. It returns the mode dom0's kernel reports in `/sys/hypervisor/guest_type` ("pv" or "pvh"). Like `start_time`, it caches the first successful read so qubesd reads the file once per process. A failed read returns an empty string and the next read retries.

    Domain XML is not cached.

    Before merging:

    - At "Cache PCI devices", four existing PCI unit tests fail until the next commit.
    - As in other device extensions, changes outside qubesd (virsh, xl) don't invalidate the PCI caches. Ben accepts this.

  Facts for piece A:
  - The PCI caching is now one commit, "ext/pci: cache PCI devices and their attachments", based on Ben's two commits
    in #855 ("Cache libvirt device nodes" and "Cache PCI devices"), with Ben as co-author. Our two follow-up commits are
    in it (keeping the caches in step with qubes, keeping only the node XML).
  - What qubesd caches: dom0's PCI device list and each device's node XML string, for the life of the qubesd process
    (PCI hotplug is unsupported); each running qube's attached PCI devices.
  - device-attach, device-detach and domain-shutdown drop that qube's attachment cache, so the next listing reads
    from libvirt, including assignments changed while the qube was halted (keep the link to Marek's review on #819).
  - Only complete lists are cached; qubes-close clears both caches.
  - No PVH skip: `virt_mode` is the configured mode, not the running mode.
  - Block devices: one `get_device_attachments()` pass per listing (keep "Ben asked to omit his two block commits").
  - AdminVM `virt_mode` bullet: keep exactly as is.
  - "Domain XML is not cached." stays.
  - The intermediate-commit failure note goes away: every commit passes the device and adminvm unit tests now.
  - The limitation stays visible, one sentence: changes outside qubesd (virsh, xl) don't invalidate the PCI caches, as
    in other device extensions; Ben accepts this. No "Before merging:" heading is needed for one item.
  - Keep the list form for the separate changes; plain words; no "Our changes:" (there is no longer a split between
    Ben's commits and ours in the history).

PIECE B goes inside the bold Testing and verification spoiler, right after ben's quoted table (which stays exactly
as it is, headings included) and before "I tested qubes-core-dom0 builds ...". Give it:
  1. One or two sentences: the first table's numbers are later listings (its benchmark ran one untimed listing and
     three warm-ups after each restart before the timed runs). The table below comes from a new run on 19 Dec on
     the same lab with more qubes and a busier host, so compare within one table, not across them.
  2. Then the table (I insert it myself where you write TABLE1).
  3. Then the notes for it, short sentences:
     - "Creating cache" is the first listing after a qubesd restart (20 restarts per build and qube count, 5 s after
       the Admin API answered); "with cache" is 20 later listings after each of two restarts, 40 in all. Medians,
       min-max in brackets.
     - Each block listing builds its own attachment map, and main has no PCI cache, so in those cases the two columns
       just compare the first listing with later ones.
     - Main result: on this branch, creating the PCI cache costs 60-130 ms on the first listing; on main, first and
       later listings take the same time. `qvm-block ls` on main grows from 1.96 s with 8 running qubes to 7.6 s
       with 30; on this branch from 0.37 s to 0.89 s. `qvm-pci ls` grows less (main 1.0 -> 1.4 s, this branch
       0.77 -> 0.88 s with cache).
     - The extra running qubes are standalone HVM qubes without an OS (128 MiB, no net qube) that wait at the
       firmware screen. 38 qubes are defined at every count. Counts include dom0; the device-model stubdomains are
       not counted. Host KSM off, as before.
     - All 16 runs per build gave the same `qvm-block ls` and `qvm-pci ls` output on both builds.
  4. Then the restart table (I insert it where you write TABLE2) with one lead sentence: qubesd restart until the
     Admin API answers, 42 restarts per build and qube count.
  5. Then one short paragraph on the attach check, at 30 running qubes: `qvm-block attach` and `qvm-block detach`
     of a USB storage device of sys-usb to a qube, 6 cycles per build (3 per start, two starts per build). Attach:
     main 2558 ms (2398-2832), this branch 745 ms (606-934). Detach: main 4200 ms (3148-5326), this branch 2647 ms
     (1701-3540). I compared the longest concurrent `qvm-ls` call during attach and detach with idle calls on the
     same build: idle at most 165 ms on both; during attach and detach at most 3335 ms on main and 3209 ms on this
     branch. So this check doesn't show a shorter stall for other clients. `qvm-usb attach` and GUI responsiveness
     were not tested: the USB proxy listed no devices in this boot. Longer attach series crashed the qube's kernel
     (a `xen-blkfront` BUG) on main, so each build got only short series.
  Write in first person singular where it says what I tested ("I tested", "I compared"); no lab, host or lane names.

PIECE C: the trailer, last lines of the body, below all folds:
  - "Builds on QubesOS/qubes-core-admin#855." stays.
  - add the two lines exactly: `Fixes QubesOS/qubes-issues#10569` and `Fixes QubesOS/qubes-issues#9902`
  - then the disclosure sentence, one sentence, starting "Written with AI assistance:". Facts: Ben Grande wrote the
    first version of the PCI caching in #855; Claude Opus 5.5 rebased and extended it and squashed it into one commit
    with him as co-author; Claude Fable 5.1 wrote the block commit and its tests (16 Dec); Claude Opus 5.5 wrote the
    other commits, the commit messages of this revision, and ran the tests and benchmarks; the writer model of this
    run drafted the changed parts of this text and Claude Opus 5.5 wrote the rest; GPT 6.3 Astra reviewed the plan,
    the patches and the commit series' shape, and edited this text; nothing was checked by hand. Name the writer as
    WRITER_MODEL; I fill it from the log.

## Fixed numbers for the tables (I insert them, don't retype)
TABLE1 rows: running qubes 8, 10, 20, 30, for qvm-block ls and qvm-pci ls; columns main (creating cache, with cache)
and this PR (creating cache, with cache).
TABLE2 rows: running qubes 8, 10, 20, 30; columns main, this PR.

## Style
Repository guide: plain paragraphs, short sentences, no headings, no bold labels, contractions fine, the maintainer
is the reader. Facts only from this sheet. Output the three pieces, each under a line "PIECE A", "PIECE B", "PIECE C".
