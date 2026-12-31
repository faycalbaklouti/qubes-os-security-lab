# Wave 38: console, stubdomain, desktop menu, firewall and YubiKey fixes

This wave audited six Qubes OS and Whonix hypervisor, stubdomain, desktop-menu, firewall, and hardware-token repositories. It found no QSB-eligible security boundary break and published 22 tracker-only defensive commits in two verified proof bundles.

The areas were the hypervisor console and block hotplug scripts, the stubdomain helpers, the app menus, the Whonix firewall rules, and the YubiKey login. Nothing was submitted upstream.

## Bundle 1: console, block hotplug and stubdomain

| Repository | Commits | Fixes |
|---|---|---|
| `qubes-vmm-xen` | 2 | The ESC filter of the console client stays on with `--escape`. The block hotplug script deletes stored loop device state on remove. |
| `qubes-vmm-xen-stubdom-linux` | 3 | The `add-fd` helper rejects long socket paths and waits for the real QEMU reply. The USB rule in `mdev.conf` matches every device address. |

Proof bundle: [qubes-defensive-xenconsole-blockhotplug-stubdom-addfd-20261231](../../proofs/qubes-defensive-xenconsole-blockhotplug-stubdom-addfd-20261231/README.md). It holds 5 commits, the patches, the harnesses and the verification log.

## Bundle 2: app menu, appmenus, Whonix firewall and YubiKey

| Repository | Commits | Fixes |
|---|---|---|
| `qubes-desktop-linux-menu` | 5 | Recent applications setting, settings app exit, "Start qube" favorites, and network indicator refresh. One commit adds tests. |
| `qubes-desktop-linux-common` | 5 | The template option of `qvm-appmenus`, empty whitelists, empty groups, and long line parsing. One commit adds tests. |
| `whonix-firewall` | 3 | IPv4 CIDR entries no longer open an IPv6 block, the ruleset stays valid with IPv6 entries, and the loader works in a TemplateVM. One commit adds tests. |
| `qubes-app-yubikey` | 4 | Key and password files are limited to root and the qubes group. Counter saving and secret padding are handled. |

Proof bundle: [qubes-defensive-appmenus-menusettings-whonixcidr-yubikey-20261231](../../proofs/qubes-defensive-appmenus-menusettings-whonixcidr-yubikey-20261231/README.md). It holds 17 commits, the patches, the harnesses and the verification log.

## Result

No exploit was run and no security impact is claimed. Each commit is a functional or hardening fix. Every series was applied to a clean clone and checked by the proof scripts.

<details>
<summary>Models used</summary>

| Step | Models |
|---|---|
| Bug finding | Gemini 4 Neon and Gemini 4 Carbon |
| Patches and docs | Claude Sonnet 5.5 |
| Review | Gemini 4 Carbon and Gemini 4 Neon |

</details>

Written with AI assistance: Gemini 4 Neon and Carbon found the bugs, Claude Sonnet 5.5 wrote the patches and docs, and Carbon and Neon reviewed them, without hand checks.
