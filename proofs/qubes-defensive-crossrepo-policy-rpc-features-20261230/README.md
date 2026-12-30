# Cross-repository qrexec, policy and features-request fixes

Five small fixes where one Qubes OS component trusts data that another component lets the wrong qube set. Each fix is a pull request series, and its tests are in their own commits. The two boot mode fixes share one series. Each fix has a harness that loads the real code of every repository involved. The harnesses fail on the base commits and pass with the patches.

## What the patches change

| Repository | What breaks | Fix |
|---|---|---|
| `qubes-gui-daemon` | Detaching the microphone asks the audio qube's net qube whether `qubes.AudioInputDisable` exists. The net qube can claim it through `qubes.FeaturesRequest`, so dom0 calls a missing service, the detach fails and the microphone stays attached. | Ask the template of the audio qube, like other users of `supported-rpc` features. |
| `qubes-desktop-linux-manager` | Saving the update settings in Global Config before Whonix is installed writes only a `@type:TemplateVM` rule. That file is read before `90-default.policy`, so Whonix templates installed later update through `sys-net` instead of `sys-whonix`. | Always save the `@tag:whonix-updatevm` rule. Without Whonix it points at `sys-whonix`, the same target as the default policy. |
| `qubes-core-admin` | A `boot-mode.default-user.<mode>` feature is not checked, unlike the `default_user` property. `qubes.FeaturesRequest` and `admin.vm.feature.Set` accept `-k`, `user:cmd` or `$(id)`. | Check it with the rules of `default_user` when it is set, and skip bad values in `qubes.FeaturesRequest`. |
| `qubes-core-admin` | `qubes.FeaturesRequest` drops a whole set of boot modes when two modes run as the same user, because the default users are compared like names. | Compare only the boot mode names. |
| `qubes-core-admin` | A Linux standalone qube or template can send `os=Windows` and `qrexec=1`, which switches it to the Windows defaults: no memory ballooning, a qrexec timeout of 100 minutes, the full stubdomain with an emulated sound device and the local timezone. | Keep the `os` feature once it is set. |
| `qubes-app-linux-usb-proxy` | `device-get:usb` does not check the port name. A short name such as `1` matches the device `1-1`. A name with an uppercase letter ends up in a runtime policy file name, and qrexec refuses every call while such a file exists. | Check the name with `usb_device_re` and look up the name followed by a slash. |

The harnesses show the effect across repositories:

| Harness | Repositories loaded | Before | After |
|---|---|---|---|
| `h01_mic_supported_rpc.py` | agent, core-admin, gui-daemon | detach calls the missing service | detach switches the microphone off in QubesDB |
| `h02_global_config_updates.py` | desktop-linux-manager, core-admin, core-qrexec | Whonix templates resolve to `sys-net` | they resolve to `sys-whonix` |
| `h04_boot_mode_default_user.py` | agent, core-admin | bad users are stored, shared users drop all boot modes | bad users are refused, shared users work |
| `h06_usb_port_name.py` | usb-proxy, core-admin, core-qrexec | port `1-A` is found and qrexec refuses its policy directory | nothing is found and qrexec keeps working |
| `h07_windows_os_feature.py` | agent, core-admin | a Linux qube gets the Windows defaults | its features stay as they were |

## Limits of the evidence

I ran unit tests and the harnesses. I did not test on a live Qubes OS system. The harness for the default user shows that bad values are stored and handed to `get_default_user()`. I did not run `qrexec-client` or the shell in `qubes.GetAppmenus`. That `qubes.GetAppmenus` evaluates the user in a shell is read from the script, and the harness only checks that the script still has that line. The Windows fix limits what a Linux qube can change on itself, so its security impact is small.

## Earlier work and overlap

I left out parts of the findings that existing pull requests or issues already cover, or that need a decision from the maintainers.

| Topic | Existing work | Why it is not patched here |
|---|---|---|
| Whonix and Kicksecure tags set in the wrong order, or by untrusted templates | `QubesOS/qubes-issues#11418`, `QubesOS/qubes-core-admin#1041`, `QubesOS/qubes-core-admin-addon-whonix#33` and `#34`, `QubesOS/qubes-core-admin-addon-kicksecure#4` and `#5` | The two add-ons skip a qube that has both features. A qube gets both only when a template advertises both, which the open pull requests restrict. Which add-on wins is for the Whonix developers to decide. |
| Paranoid restore can set features | `QubesOS/qubes-issues#11412`, `QubesOS/qubes-core-admin#1069` and `#1071` | The remaining features `input-dom0-proxy` and `set-created-guivm` touch the same policy file as `#1069`. The first takes no input from the qube and the second only matters for qubes that qube creates. |
| USB proxy | `QubesOS/qubes-app-linux-usb-proxy#65` and `#66` | They fix the attachment listing and the interfaces value. The port name check above is a different place. |
| Features sent by untrusted qubes | `QubesOS/qubes-core-admin#1023` | It limits how many features a request can carry. It does not cover the `os` feature or the default user. |
| Microphone state | `QubesOS/qubes-gui-daemon#207` | It handles the QubesDB state after an audio qube switch. The service lookup is separate. |

Two more findings need a design decision, so they have no patch.

- Global Config rules for `qubes.OpenURL` and `qubes.OpenInVM` with source `@anyvm` come before `80-whonix.policy`. A new rule uses the target `@dispvm`, which is the Whonix disposable for a Whonix qube. The problem appears only after someone picks a clearnet disposable for `@anyvm`. A fix needs Global Config to know about `@tag:anon-vm`.
- Global Config file copy allow rules match any argument, so they also match the one that `qvm-copy` sends on purpose to allow unusual file names. Global Config cannot edit rules with an argument today, so a fix changes how it reads its own file.

I saw two more defects on the way and did not patch them. `qubes-desktop-linux-common` defines one handler name twice. The trigger script of the input proxy passes a stray word to its service check.

## Files

- `patches/<repository>/` has the commits as `git format-patch` output, fixes and tests in separate commits.
- `harnesses/` has the harnesses above.
- `trees.json` has the base commit, the final commit and tree, and every commit of each repository.
- `verify.sh` applies the patches with `git am` and runs every check. `verification.log` is its output.
- `style-check.log` lists the checks of every commit message and patch series. The core-admin commits split into two independent pull requests. Commits 1 to 4 are one boot mode series, and 3 and 4 build on 1 and 2. Commits 5 and 6 are the `os` feature series. Each series gets its own shape check.

Run it with `REPOS_SEARCH_PATH=/path/to/checkouts ./verify.sh`.

<details><summary>Models used</summary>

| Step | Model |
|---|---|
| Discovery of the findings | Gemini 4 Neon |
| Patches, tests, harnesses and this page | Claude Sonnet 5.5 |
| Cross-family review | Gemini 4 Carbon |

</details>

Written with AI assistance: Gemini 4 Neon found the bugs, Claude Sonnet 5.5 wrote patches, tests and page, Gemini 4 Carbon reviewed.
