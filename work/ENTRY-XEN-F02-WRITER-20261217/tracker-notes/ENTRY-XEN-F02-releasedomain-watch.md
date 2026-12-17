# Any qube can see when other qubes stop, on R4.4 development builds

Any qube can learn when other qubes shut down, and which domid each had, on Qubes OS R4.4 development builds. This is a privacy and design question for R4.4 (`bug:low`). No security impact was shown. Nothing was sent to Xen or Qubes OS.

## What holds

- Xen 4.22 xenstored gives the special node `@releaseDomain` read access for every domain (upstream commit `258263a4fb`). It sends the node's watch events to every domain that can read it, once when a domain shuts down and once when it is destroyed. Xen 4.19, and so R4.3, keeps the node dom0-only.
- The normal user of a qube can watch `@releaseDomain/<domid>` for domids that don't exist yet. Qubes OS never reuses a domid (qubes-vmm-xen patch 1011). So a watcher that covers a range of future domids learns when each qube in that range stops. xenstored allows 128 watches per domain by default, so one range covers fewer than 128 domids at a time.
- On a live R4.4 system, a watcher running as uid 1000 got an event naming the domid of each qube that stopped: 11 for `vault`, 12 for `work` and 6 for a disposable. The system ran 4.4.1 (Rdevel) in a nested VM. Its `xen` 4.22.0-1.18 package was built from qubes-vmm-xen `9b0525d`, with the stock xenstored.
- On R4.3.2 on bare metal, with Xen 4.19.6-9, the watcher's permission read failed with `EACCES`, and it got no event.
- Setting `n0` from dom0 at run time stopped the events, and qrexec into two qubes still worked.
- Only domids and times cross. `@introduceDomain` stays dom0-only, so a qube can't see other qubes start.

## Why it isn't rated a security issue

- The April 2026 xen-devel cover letter (message 01410) says letting guests receive these events "doesn't open a security hole". Its reason: "the only knowledge which can by gathered from that change is that a domain is gone". It also says the series waited for the watch depth feature, so that a guest can "handle the death of a specific domain in a sane way".
- The data is lifecycle metadata. When XSA-115 restricted these watches in 2020, Xen called it "non-sensitive domain and device lifecycle events", and QSB-063 quotes that.
- No released Qubes OS version is affected. That lowers the priority, not the kind.
- Against this: the Qubes XSA table lists XSA-115 as affecting Qubes (QSB-063), and R4.4 undoes the `@releaseDomain` half of that fix. If reclassified as `sec`, report it to QubesOS/qubes-issues, not the Xen security team. Qubes maintainers decide whether R4.4 keeps the R4.3 permission.

## What a hardening change would do (not written, not sent)

Keep `@releaseDomain` dom0-only in the R4.4 build. A qubes-vmm-xen patch could create the node with `manual_node()` again, or dom0 could set `n0` after xenstored starts. That dom0 step must not write a `DOMID_ANY` entry over the socket. Putting the stock permission back with `xenstore-chmod` crashed xenstored 4.22, a bug that our RFC of 11 December to xen-devel covers.

Xen added the events for a guest that grants xenstore access to another guest and needs to know when that guest dies. That problem requires domid reuse, which patch 1011 prevents. Qubes code outside dom0 also sets watches on the node: the client setup of libvchan and the socket proxy in stubdomains. With `n0`, those watches get no events, as on R4.3. Only qrexec was checked at run time after the change.

## Evidence

`proofs/xen__xenstored__r44-releasedomain-watch/README.md` lists the model of each step and links the logs and scripts of both runs.

Written with AI assistance: AI models found the behaviour, ran the tests and wrote this note, with no step done by hand.
