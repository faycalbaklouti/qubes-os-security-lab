# Arch Linux template update still fails on Qubes OS R4.3 (20 Dec 2026)

This page backs a comment on [QubesOS/qubes-issues#11425](https://github.com/QubesOS/qubes-issues/issues/11425). On 20 December the fix was on `main`, but `pacman -Syu` in an Arch Linux template on R4.3 still stopped on the qubes-vm-gui dependencies.

Later that day marmarek applied [#282](https://github.com/QubesOS/qubes-gui-agent-linux/pull/282) to `release4.3` as version 4.3.22, and qubes-vm-gui 4.3.22-1 reached R4.3 `current-testing` at 23:28 UTC. These results predate the upload. No update was tested with 4.3.22-1.

## What changed and what didn't

| Part | State on 20 Dec 2026 |
|---|---|
| Arch `xorg-server` | Provides fixed in 26.1.0-2 (18 Dec). 26.1.0-4 provides `X-ABI-VIDEODRV_VERSION=28.0`, `X-ABI-XINPUT_VERSION=26.0`, `X-ABI-EXTENSION_VERSION=11.0`. |
| qubes-gui-agent-linux `main` | [#282](https://github.com/QubesOS/qubes-gui-agent-linux/pull/282) merged on 20 Dec (version 4.4.2). |
| qubes-gui-agent-linux `release4.3` | Unchanged, version 4.3.21 (commit a7528d1). |
| R4.3 Arch repositories | `current` and `current-testing` both have qubes-vm-gui 4.3.21-1, which depends on `X-ABI-VIDEODRV_VERSION<=25.2`, `X-ABI-XINPUT_VERSION<=24.4` and `X-ABI-EXTENSION_VERSION=10.0`. |

## The failing update

The update ran on Qubes OS 4.3.2 on bare metal, in a throwaway clone of an Arch Linux template with qubes-vm-gui 4.3.19-1 and xorg-server 21.1.24-1 installed. pacman read copies of the Arch and R4.3 package databases taken on 20 Dec at 20:30 UTC. I removed the clone afterwards.

```
# pacman -Syu --noconfirm
:: Starting full system upgrade...
resolving dependencies...
looking for conflicting packages...
:: unable to satisfy dependency 'X-ABI-VIDEODRV_VERSION<=25.2' required by qubes-vm-gui
:: unable to satisfy dependency 'X-ABI-XINPUT_VERSION<=24.4' required by qubes-vm-gui
:: unable to satisfy dependency 'X-ABI-EXTENSION_VERSION=10.0' required by qubes-vm-gui
error: failed to prepare transaction (could not satisfy dependencies)
pacman rc=1
```

The same three lines come from a clean Arch container that uses the same databases, with and without `qubes-r4.3-current-testing` added (`repo-check.log`).

## Files

- `update-in-template.log`: the full run in the template clone (versions before and after, the update, cleanup).
- `repo-check.log`: package metadata from the databases and the container check.
- `update-in-template.sh`: the script that ran it.

Written with AI assistance: Claude Opus 5.5 checked the repositories and branches, ran the update, wrote this page and later added the note on the evening of 20 December, and GPT 6.3 Astra reviewed the reply that links here and that note.
