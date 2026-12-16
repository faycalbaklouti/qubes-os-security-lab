# Templates can reach any web server through the updates proxy, not only the Fedora repositories

The templates page says the firewall qube restricts templates to Fedora repositories by default. On Qubes OS 4.3.2, templates have no net qube, so no firewall qube is involved. Their package managers use the updates proxy, which forwards to any web server. No security impact is claimed: the text overstates a restriction, and the software installation page already says that the proxy doesn't filter.

## What the pages say

[templates.rst, line 232](https://github.com/QubesOS/qubes-doc/blob/43dfee9c459220c6460312505deecd9e7cc1e681/user/templates/templates.rst#L232), under "Trusting your templates":

> This is enforced by default (at the firewall qube level), by not allowing any networking connectivity in the default template, except for access to the Fedora repos.

[how-to-install-software.rst, line 254](https://github.com/QubesOS/qubes-doc/blob/43dfee9c459220c6460312505deecd9e7cc1e681/user/how-to-guides/how-to-install-software.rst#L254), about the updates proxy:

> The http proxy (tinyproxy) does not filter traffic because it is hard to list all the repository mirrors and keep that list up to date).

## Result

From `fedora-44-xfce`, a direct connection fails, and every host tried answers through the proxy ([50-template-proxy.log](50-template-proxy.log)):

```text
proxy=http://127.0.0.1:8082/
direct https://example.com/: 000
direct https://example.com/: failed (exit 6)
via updates proxy https://example.com/: 200
via updates proxy https://github.com/: 200
via updates proxy https://www.torproject.org/: 200
via updates proxy http://neverssl.com/: 200
via updates proxy https://mirrors.fedoraproject.org/: 302
```

The same log shows the default policy: `qubes.UpdatesProxy` from any template goes to `sys-net`. The verifier repeated the check independently. The template had no net qube, a direct connection failed with exit code 6, and `example.com` answered 200 through the proxy (part 3 of [second-lab-2.log](../QubesOS__qubes-doc__recipe-verification-runs/second-lab-2.log)).

| What the page claims | Observed |
|---|---|
| No network for templates by default | holds: a direct connection fails |
| Only the Fedora repositories can be reached | doesn't hold: any host answers through the proxy |
| Enforced at the firewall qube | doesn't hold: templates have no net qube, and access goes through the `qubes.UpdatesProxy` policy |

## The patch

[0003-templates-the-updates-proxy-does-not-limit-templates.patch](0003-templates-the-updates-proxy-does-not-limit-templates.patch) changes the one line. It distinguishes the default lack of direct network access from unrestricted downloads through the updates proxy. The patch applies to qubes-doc `43dfee9c` and builds without new warnings ([sphinx-check.log](../QubesOS__qubes-doc__recipes-that-held/sphinx-check.log)). It stayed in the tracker because the documentation error has no security impact.

## Setup

A private Qubes OS 4.3.2 system in a KVM virtual machine, dom0 boot_id `c23bb9db-a6e7-4fe0-ac53-279b693b9ebc`. The template `fedora-44-xfce` had `qubes-core-agent-networking` 4.3.48, and the updates proxy ran in the net qube. The verifier's lab was a second private Qubes OS 4.3.2 system. KSM was on at the host of both, and nothing here depends on timing or memory.

## Files

- [50-template-proxy.sh](50-template-proxy.sh), [50-template-proxy.log](50-template-proxy.log): the check.

Models used: finding and patch by Claude Opus 5.5, verification by Gemini 4 Neon, text by Claude Opus 5.5, review of the text by GPT 6.3 Astra.

Written with AI assistance.
