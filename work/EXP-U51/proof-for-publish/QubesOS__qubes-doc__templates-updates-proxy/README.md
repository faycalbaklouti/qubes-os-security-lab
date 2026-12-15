# Finding 04: templates.rst says templates can reach only the Fedora repositories, "enforced ... at the firewall qube level"; the updates proxy lets them reach any web server

**Page:** `user/templates/templates.rst`, section "Trusting your templates", first bullet (QubesOS/qubes-doc `main` at `43dfee9c`).
**Tested on:** private nested Qubes OS 4.3.2 lab, dom0 boot_id `c23bb9db-a6e7-4fe0-ac53-279b693b9ebc`, template `fedora-44-xfce` (`qubes-core-agent-networking-4.3.48`), updates proxy in `sys-net`. Nested lab, KSM on at L0.

No security impact is claimed: the text overstates a restriction; nothing new is exposed. The same documentation set already says the opposite in `how-to-install-software.rst` ("The http proxy (tinyproxy) does not filter traffic").

## What the page says

"Only install packages from trusted sources – e.g. from the pre-configured Fedora repositories. ... This is enforced by default (at the firewall qube level), by not allowing any networking connectivity in the default template, except for access to the Fedora repos."

## What happens on 4.3.2

Templates have no netvm, so no firewall qube is involved. Package managers reach the network through the updates proxy (`qubes.UpdatesProxy` to `sys-net`, `proxy=http://127.0.0.1:8082/` in `dnf.conf`), and the proxy forwards to any host. `logs/50-template-proxy.log`:

```
direct https://example.com/: failed (exit 6)
via updates proxy https://example.com/: 200
via updates proxy https://github.com/: 200
via updates proxy https://www.torproject.org/: 200
via updates proxy http://neverssl.com/: 200
via updates proxy https://mirrors.fedoraproject.org/: 302
```

| Claim | Page as written | Patched text | Observed |
|---|---|---|---|
| no network for templates by default | yes | yes | direct connection fails (curl exit 6) |
| only the Fedora repositories reachable | yes | no | any host returns 200 through the proxy |
| enforced at the firewall qube level | yes | no (updates proxy) | templates have no netvm; access is the `qubes.UpdatesProxy` qrexec policy |

## Fix

Patch `patch/0003-templates-the-updates-proxy-does-not-limit-templates.patch` (qubes-doc branch `templates-proxy`, commit `ef45b238`, author faycalbaklouti, unsigned), 1 line changed: say that templates have no network access by default, that the package manager downloads through the updates proxy (linked), and that the proxy does not limit which servers can be reached. A doc change cannot change behaviour, so its "arms" are the claim checks in the table, run once; reverting the text brings back the claims the run refutes.

## Status

Tracker-only: doc accuracy, no security impact. Duplicate check (14 Dec): no report found. The qubes-issues search for "firewall qube level" finds only #1906 and #7614, both unrelated; qubes-doc has no issue or PR with the phrase; the qubes-issues search for templates and "updates proxy" finds #7026 (closed, the proxy in non-template qubes), nothing about this sentence.

---

Lab host names, internal paths and test-qube names in this folder were replaced with neutral ones (`test-...`, `<workdir>`, `other-lab-qube`); nothing else in the logs was changed.
