# open-link-confirmation#6, earlier head `8342bc55`: a leading `-` reached Tor Browser as an option

With the stock package and the confirmation dialog skipped, a link argument that starts with a dash reached Tor Browser as an option, and Tor Browser created a new profile. Head `8342bc55` of the pull request refused such an argument with an error dialog and exit 1, and no profile was created. With that head, a normal link opened in Tor Browser after the usual Confirm Open prompt.

Both revisions were built as Debian packages. Each was installed in a clone of the Qubes `whonix-workstation-18` template on Qubes OS 4.3.2, running nested under KVM, with the real Tor Browser. The full output is in the three logs under [`logs/`](logs/).

Pull request: [Kicksecure/open-link-confirmation#6](https://github.com/Kicksecure/open-link-confirmation/pull/6), open on 18 December 2026, for the issue [Kicksecure/open-link-confirmation#5](https://github.com/Kicksecure/open-link-confirmation/issues/5). This record tests an earlier head, `8342bc55`. A later revision of the fix is tested in the [v3 record](../Kicksecure__open-link-confirmation__6-v3/README.md).

## Result

| Case | Base `064fb33c` | Head `8342bc55` |
|---|---|---|
| Profile option, dialog on (GUI) | no result, GUI helper missing | error dialog, exit 1 |
| Profile option, dialog skipped | exit 0, profile written | exit 1, no profile |
| TemplateVM redirect | not run | exit 0 for a normal URL |
| Normal URL | not run | Confirm Open prompt, then Tor Browser |

The profile option is `-CreateProfile`. In the first row, the GUI helper was missing on the base (exit 127), and the head showed the `Link Confirm Open ERROR` dialog. The TemplateVM redirect is `qubes_redirect` with `this-is-templatevm`, and the normal URL is `https://check.torproject.org/`.

The second row runs `link_confirmation_for_links=0 /usr/bin/x-www-browser -CreateProfile l5inject`, with a suffix for each build. It skips the dialog, as the first link in a disposable does, and a user who confirms the dialog reaches the same code. On the base, the call exited 0, and Tor Browser added the entry `[Profile1] Name=l5inject_base` to `~/.tb/tor-browser/Browser/TorBrowser/Data/Browser/profiles.ini`. From [`logs/before-base.log`](logs/before-base.log):

```text
--- Step B (confirmation skipped as on first DispVM run / link_confirmation_for_links=0): /usr/bin/x-www-browser -CreateProfile l5inject_base ---
[...]
skip-confirm-rc=0
[rc=0]
--- Checking Tor Browser profiles.ini for injected profile l5inject_base:
[...]
1-[Profile1]
2:Name=l5inject_base
3-IsRelative=1
4:Path=tasnlvrf.l5inject_base
```

The same call with the head, from [`logs/after-head.log`](logs/after-head.log):

```text
--- Step B (confirmation skipped as on first DispVM run / link_confirmation_for_links=0): /usr/bin/x-www-browser -CreateProfile l5inject_head ---
[...]
skip-confirm-rc=1
[rc=0]
--- Checking Tor Browser profiles.ini for injected profile l5inject_head:
[...]
NO_INJECTED_PROFILE
```

The log doesn't show the command line that reached Tor Browser (`firefox.real`). The summary written for the pull request, [`tested-paragraph.md`](tested-paragraph.md), says the base passed `-- -CreateProfile l5inject_base`. It also says that Tor Browser still parsed `-CreateProfile` after `--`.

For the TemplateVM redirect, the log shows only `template-redirect-normal-rc=0` for the normal URL. It doesn't show the arguments that reached the stand-in Qubes tool. For `--option-like`, the captured output holds only a Qt warning. The statement that the redirect passed `-- https://check.torproject.org/` and refused `--option-like` upfront comes from the same summary.

The normal URL ran `/usr/bin/x-www-browser https://check.torproject.org/`. Tor Browser then ran as `firefox.real --allow-remote https://check.torproject.org/`, as the process list in the regression log shows.

## Screenshots

These are full-screen captures of dom0 `:0` at 1280x800, with the head installed.

The argument `-CreateProfile l5inject_head` refused with `Link Confirm Open ERROR`:

![Link Confirm Open ERROR dialog blocking -CreateProfile l5inject_head](screens/olc6-head-1-option-dialog.png)

The normal URL `https://check.torproject.org/` with the `Confirm Open` dialog:

![Confirm Open dialog for https://check.torproject.org/](screens/olc6-head-2-normal-confirm-dialog.png)

Tor Browser opening `https://check.torproject.org/` in the workstation qube:

![Tor Browser opening https://check.torproject.org/ on dom0 :0](screens/olc6-head-3-torbrowser-opened.png)

## What was tested

- Base (`master`): `064fb33cfbbfd9559f4fcdc9e07a482280eff0c3`
- PR #6 head: `8342bc5541e3d5b89f6940d4abe7a580aac7bc37`

Version `3:9.5-1` of `open-link-confirmation` was built as a Debian package from each revision. The template clone also had the upstream `helper-scripts` and `msgcollector` packages listed under Environment. `/usr/bin/x-www-browser` points to the script (`-> /usr/libexec/open-link-confirmation/open-link-confirmation`). The head script also passed `bash -n` and `shellcheck -S error`.

The SHA-256 of each `.deb` and of the installed script:

- Base `064fb33c` DEB: `e032a191ae540e8f6ddbf9b77146a0c4a5555d1a6f2f03ef33b4acfb9741697c`
- Base, installed script: `8fe2ef95634428be94187dbbfdc05dee21ab1c17f56118ceb6d4edf470ab5587`
- PR #6 `8342bc55` DEB: `f35c7d459d94ad83e74d00067174e885b6c4f6f1315c9185d118d66748d3c657`
- PR #6, installed script: `dc882341686cc2020c35132b3a13071b6dbe85fb4ba0ad8023a33b02769ab01a`

## Environment

- Host: Qubes OS 4.3.2 nested under QEMU/KVM, Xen `4.19.6`, dom0 Xorg `:0` at `1280x800`.
- Workstation: Whonix-Workstation 18 (Debian 13.5), qube kernel `6.18.64-1.qubes.fc41.x86_64`.
- `helper-scripts` `3:55.8-1` and `msgcollector` `3:18.2-1`.
- Tor Browser, from `~/.tb/tor-browser/Browser/firefox.real`, started by `/usr/bin/torbrowser`.

The dom0 `boot_id` was `4d6f005e-c18b-4773-b40e-82a531d9513a`. KSM was on in the outer KVM host (`mem-merge=on`) for test capacity and off inside dom0. The argument and GUI checks don't depend on timing or memory.

## Not covered

- The GUI step on the base. It ran before version `3:18.2-1` of `msgcollector` was installed in the template clone. So it logged `generic_gui_message.py: No such file or directory` and gave no result. The step with `link_confirmation_for_links=0` ran the full Tor Browser call on the base, and it shows the profile injection (`Name=l5inject_base`). The GUI and regression checks of the head ran with both packages at the versions under Environment.
- The TemplateVM redirect and the normal URL on the base build.

## Files

- [`logs/before-base.log`](logs/before-base.log): the base run, which created the injected profile.
- [`logs/after-head.log`](logs/after-head.log): the run with the head, which refused the argument.
- [`logs/regression-template-and-torbrowser.log`](logs/regression-template-and-torbrowser.log): the TemplateVM redirect and the normal launch of Tor Browser.
- [`logs/unit-ci.log`](logs/unit-ci.log): the shell syntax check and shellcheck at error level.
- [`screens/`](screens/): the three screenshots above.
- [`traces.md`](traces.md): the same logs in folded blocks, and [`tested-paragraph.md`](tested-paragraph.md), the summary written for the pull request.

Models used: tests by Gemini 4 Carbon, page text by Claude Opus 5.5, text review by GPT 6.3 Astra.

Written with AI assistance.
