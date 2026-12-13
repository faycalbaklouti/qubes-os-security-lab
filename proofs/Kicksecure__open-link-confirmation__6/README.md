# Kicksecure/open-link-confirmation#6 end-to-end test

I built `open-link-confirmation` (`3:9.5-1`) as Debian packages from base `064fb33c` and PR head `8342bc55`, installed each into a Qubes `whonix-workstation-18` template clone (with upstream `helper-scripts` `3:55.8-1` and `msgcollector` `3:18.2-1`) on Qubes OS 4.3.2, and invoked `/usr/bin/x-www-browser` (`-> /usr/libexec/open-link-confirmation/open-link-confirmation`) with both option-like `-CreateProfile` arguments and normal `https://check.torproject.org/` URLs.

On the base package, invoking `/usr/bin/x-www-browser -CreateProfile l5inject_base` with `link_confirmation_for_links=0` (matching first-link DispVM behavior or user confirmation) passed `-- -CreateProfile l5inject_base` to Tor Browser (`firefox.real`), which still parsed `-CreateProfile` after `--` and injected `[Profile1] Name=l5inject_base` into `~/.tb/tor-browser/Browser/TorBrowser/Data/Browser/profiles.ini`. With PR #6, `-CreateProfile l5inject_head` was rejected upfront (`rc=1`, `NO_INJECTED_PROFILE` in `profiles.ini`) with a `Link Confirm Open ERROR` dialog, TemplateVM redirection passed `--` before normal URLs while rejecting `--option-like`, and opening `https://check.torproject.org/` showed the normal `Confirm Open` prompt and launched Tor Browser on dom0 `:0`.

## What was tested

PR: [Kicksecure/open-link-confirmation#6](https://github.com/Kicksecure/open-link-confirmation/pull/6)

| Revision | Commit SHA |
|---|---|
| Base (`master`) | `064fb33cfbbfd9559f4fcdc9e07a482280eff0c3` |
| PR #6 head | `8342bc5541e3d5b89f6940d4abe7a580aac7bc37` |

## Environment and versions

| Component | Version / Details |
|---|---|
| Host environment | Nested Qubes OS 4.3.2 lab under QEMU/KVM (`boot_id` `4d6f005e-c18b-4773-b40e-82a531d9513a`, Xen `4.19.6`, dom0 Xorg `:0` `1280x800`) |
| Workstation OS | Whonix-Workstation 18 (Debian 13.5, VM kernel `6.18.64-1.qubes.fc41.x86_64`) |
| `helper-scripts` / `msgcollector` | `3:55.8-1` / `3:18.2-1` |
| Browser | Tor Browser (`~/.tb/tor-browser/Browser/firefox.real`, `/usr/bin/torbrowser`) |
| `open-link-confirmation` | `3:9.5-1` `.deb` built from base and PR head |

KSM was enabled on the outer KVM host (`mem-merge=on`) for test capacity and disabled inside dom0. All checks here are functional argument-handling and GUI checks.

| Build | `.deb` SHA-256 | `/usr/libexec/open-link-confirmation/open-link-confirmation` SHA-256 |
|---|---|---|
| Base `064fb33c` | `e032a191ae540e8f6ddbf9b77146a0c4a5555d1a6f2f03ef33b4acfb9741697c` | `8fe2ef95634428be94187dbbfdc05dee21ab1c17f56118ceb6d4edf470ab5587` |
| PR #6 `8342bc55` | `f35c7d459d94ad83e74d00067174e885b6c4f6f1315c9185d118d66748d3c657` | `dc882341686cc2020c35132b3a13071b6dbe85fb4ba0ad8023a33b02769ab01a` |

## Results

| Scenario | Base `064fb33c` DEB | PR #6 `8342bc55` DEB |
|---|---|---|
| `/usr/bin/x-www-browser -CreateProfile l5inject` (GUI) | Does not reject leading `-` before confirmation/browser path | Shows `Link Confirm Open ERROR` dialog and exits `1` |
| `link_confirmation_for_links=0 /usr/bin/x-www-browser -CreateProfile l5inject` | Exits `0` and writes `[Profile1] Name=l5inject_base` into Tor Browser `profiles.ini` | Exits `1`; `NO_INJECTED_PROFILE` in Tor Browser `profiles.ini` |
| TemplateVM `qubes_redirect` (`this-is-templatevm`) | Passes argument without `--` | Passes `-- https://check.torproject.org/` (`rc=0`) and rejects `--option-like` upfront |
| Normal URL `/usr/bin/x-www-browser https://check.torproject.org/` | Opens Tor Browser | Shows `Confirm Open` prompt and launches Tor Browser (`firefox.real --allow-remote https://check.torproject.org/`) |

## Screenshots (full-screen dom0 `:0` captures)

Leading-`-` argument (`-CreateProfile l5inject_head`) blocked with `Link Confirm Open ERROR`:

![Link Confirm Open ERROR dialog blocking -CreateProfile l5inject_head](screens/olc6-head-1-option-dialog.png)

Normal URL (`https://check.torproject.org/`) showing `Confirm Open` dialog:

![Confirm Open dialog for https://check.torproject.org/](screens/olc6-head-2-normal-confirm-dialog.png)

Tor Browser launched in `e2e-l5-olc` opening `https://check.torproject.org/`:

![Tor Browser opening https://check.torproject.org/ on dom0 :0](screens/olc6-head-3-torbrowser-opened.png)

## What was not covered

- On the base run, Step A ran before `msgcollector` `3:18.2-1` was installed in the workstation clone (so Step A logged `generic_gui_message.py: No such file or directory`), while Step B (`link_confirmation_for_links=0`) executed the full Tor Browser invocation on base and demonstrated real `profiles.ini` injection (`Name=l5inject_base`). Both `helper-scripts` `3:55.8-1` and `msgcollector` `3:18.2-1` were installed for the PR #6 head GUI and regression checks.

## Files

- [`logs/before-base.log`](logs/before-base.log): base `064fb33c` DEB run demonstrating `Name=l5inject_base` created in Tor Browser `profiles.ini`.
- [`logs/after-head.log`](logs/after-head.log): PR #6 `8342bc55` DEB run demonstrating `Link Confirm Open ERROR` (`rc=1`) and `NO_INJECTED_PROFILE`.
- [`logs/regression-template-and-torbrowser.log`](logs/regression-template-and-torbrowser.log): TemplateVM `qubes_redirect` `--` check and normal `https://check.torproject.org/` Tor Browser launch.
- [`logs/unit-ci.log`](logs/unit-ci.log): `bash -n` and `shellcheck -S error` output.
- [`screens/olc6-head-1-option-dialog.png`](screens/olc6-head-1-option-dialog.png), [`screens/olc6-head-2-normal-confirm-dialog.png`](screens/olc6-head-2-normal-confirm-dialog.png), [`screens/olc6-head-3-torbrowser-opened.png`](screens/olc6-head-3-torbrowser-opened.png): full-screen `1280x800` dom0 `:0` PNG screenshots.
