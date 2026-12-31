# Fixes for browser-choice, live-config-dist, swap-file-creator, rads, bootclockrandomization and apparmor-profile-dist

This directory has 13 commits in six Kicksecure repositories. An audit of 14 Kicksecure packages found problems in these six. I checked every claim against the code, ran the changed files and fixed what I could reproduce. The other eight packages need no patch. I have not sent anything upstream.

Two of the fixes close a way to run commands. The launcher `browser-choice` put the URL it was started with into a shell command. A semicolon, `$(...)` or a backtick in the URL then ran as a command, and an ampersand cut the URL short. On a live ISO, the sudo rule for the Calamares wrapper let every user of the sudo group choose the environment of a root process, for example its search path. I show both with the real code. I did not run the whole path from another qube through `qubes.OpenURL`, I did not install anything into a Kicksecure or Whonix 18 qube, and I did not boot a live ISO.

| Repository | Commits | base | head | head_tree |
| --- | --- | --- | --- | --- |
| `Kicksecure/browser-choice` | 5 | `3533f0c89761215dd0190941268182061daa57a8` | `96f9a8c5dc3070516c5f5f06ce3e872da9c9ad6e` | `2d4911d42351236b885b3f8ff1bb6ba103e2123f` |
| `Kicksecure/bootclockrandomization` | 1 | `57c213df0c74505e49a725c61ddab16e3654fcdb` | `36d1f1caa845647516c512dcd37abc9653f84b33` | `388d518603f5b20cb306c65cbcd3e482430efc5b` |
| `Kicksecure/live-config-dist` | 2 | `c5c5fac9be142d38b22857114cca461096ac61fb` | `6ab89508c1308d9bbee2259724b8c39140e7ba3a` | `d1e303e63ff2624d27ba6bb1da0e257dd6634e26` |
| `Kicksecure/rads` | 1 | `bffe5c4ee48a11477b8cfd3914bc347d020592fb` | `3fa6356ea60566a3e5fe5ff9ed51768d52d07433` | `dd4646fdbd86af58b4fc1dd3f3a4f140e53229bf` |
| `Kicksecure/swap-file-creator` | 2 | `ee8159e15a697ef8dd59640d223dc1dbb47b8bf3` | `d4ddc900bbafc477f7e1c46e0362afe23ed3bfa3` | `fdf7bbc34c912cad965df186e07229fea7429694` |
| `Kicksecure/apparmor-profile-dist` | 2 | `f37b366626b0dbf6c0f758d8de4b2e126daeb390` | `575709822ee75f8d5106fe860bf9d332774acc43` | `4e2019fc75d97e311a4eaa601a276c1c2bde8849` |
| `Kicksecure/setup-wizard-dist` | 0 | `4aaa572d68a2b9ab930a679059396b9204a525ec` | `4aaa572d68a2b9ab930a679059396b9204a525ec` | `3aded3a52c098917f7df27360be99e745459c8e2` |
| `Kicksecure/setup-dist` | 0 | `2b0e3eaca22525e757fb4255548a6c3ac075ec62` | `2b0e3eaca22525e757fb4255548a6c3ac075ec62` | `648d5bbf9066f09fad54368f68eb73d2f4cb9821` |
| `Kicksecure/timesanitycheck` | 0 | `78a15a723e6c50637ec58cccaf15670072e62f12` | `78a15a723e6c50637ec58cccaf15670072e62f12` | `089995233e8970e5259736bb96a3c9b1c2cdcc0c` |
| `Kicksecure/dist-base-files` | 0 | `e19606aec65596e43fea4e9f4a9c9bb6adbda83d` | `e19606aec65596e43fea4e9f4a9c9bb6adbda83d` | `35332c2f6a53c0fb79ed849da3f808c8f252709e` |
| `Kicksecure/kicksecure-base-files` | 0 | `8e68f40e8c26baaa1c19dc29445960a68cd5cda8` | `8e68f40e8c26baaa1c19dc29445960a68cd5cda8` | `4d0ec52a8dda62ac7073eccf24991fc9fac62dcf` |
| `Kicksecure/apparmor-profile-torbrowser` | 0 | `20ebdcd71608c3813354f5f84731fe4729ed846b` | `20ebdcd71608c3813354f5f84731fe4729ed846b` | `4bddea2ba39f41d5b36370da4f13b4051c4e2067` |
| `Kicksecure/apparmor-profile-thunderbird` | 0 | `92e10661079fdf1f7e3bc4f62930199734041993` | `92e10661079fdf1f7e3bc4f62930199734041993` | `60708e663cc0e172f58c909d93d4cdc71320d81d` |
| `Kicksecure/apparmor-profile-hexchat` | 0 | `d5d3e65c0e4cb1e7c3524e7937cbce20c2f30217` | `d5d3e65c0e4cb1e7c3524e7937cbce20c2f30217` | `7946d19cca713cd88f5b69365a12291a141f52b2` |

`head` is the last commit of the series. Applying the patches with `git am --committer-date-is-author-date` gives the same commit hashes and trees again, and `verify.sh` checks that.

## What the fixes change

### `Kicksecure/browser-choice`

- A URL that `browser-choice` is started with goes to the launch script as a parameter. Before, it was joined to the script and run with `bash -c`. An argument that starts with a dash is not passed on and no browser starts, because it would become an option of the browser.
- The settings of a plugin repo are cleared after each `[repo:...]` section. Before, a section that left out a key used the value from the section before it, such as the install warning or the purge script. The five shipped plugins give the same repos as before, compared field by field.
- A check in `tab_changed()` was always false, so switching to a tab with cards raised an `AssertionError`. It uses `isinstance()` now.
- The privleap action `chromium-deb-update-install` no longer starts with `pkexec`. It runs as root already, and no other action in the file has it.
- The log line "Executing command" names the unprivileged script when that is the one that runs.

The patch is 66 changed lines, which is above the usual size for a fix. 18 of them are plain `= None` resets, and the logging change is one call at each of four places.

### `Kicksecure/bootclockrandomization`

The profile allows reading `/run/qubes/this-is-templatevm`. The script uses the file to cut the random delay from 180 to 1 seconds in a template. The compiled profile did not allow it.

### `Kicksecure/live-config-dist`

The sudo rule for the Calamares wrapper has no `SETENV` tag any more. The script `install-host` no longer passes the preserve-env option to sudo. The rule keeps `DISPLAY` and `XAUTHORITY` for the Calamares window. The wrapper sets its own search path and starts `/usr/bin/calamares`. Other variables that the option passed on before, such as `XDG_RUNTIME_DIR`, do not reach Calamares now. The wrapper already forces `QT_QPA_PLATFORM=xcb`, but I could not try the window on a live ISO.

### `Kicksecure/rads`

The comment that tells users how to disable `rads` names `rads-block-display-manger`, the spelling of the shipped unit. Before, it named a unit that does not exist, so masking it did nothing. The unit keeps its name, so existing drop-ins and masks keep working.

### `Kicksecure/swap-file-creator`

- With `SWAPFILE` as a symlink, `swapon` lists the file behind the link. `do_stop()` looked for the link, decided that swap was not active, skipped `swapoff` and removed the link, and the swap file stayed in use. It looks for the canonical path now.
- `do_start()` took the size of the link itself, the length of its target path, as the size of the old swap file in its free-space check. `do_stop()` removes only the link and leaves the file behind it, so nothing is reclaimed. A link counts as 0 bytes now, and only a regular file counts with its size. Afterwards `do_start()` did not find a linked file in the `swapon` listing and skipped the size check. It looks for the canonical path now. This goes a little beyond the audit, which named only the free-space check.

### `Kicksecure/apparmor-profile-dist`

- Every profile that includes the base abstraction may only read `/var/lib/dbus/machine-id` now. Before, it could also write and lock it, and create `machine-id.*` files next to it.
- The rule for the faillock folder matches `*` instead of `**`, so it covers files directly in the folder and not in folders below it.

## What I left alone

- The audit also asked to move the `/run/faillock` rule out of the shared abstraction into the profiles that need it. Its own comment says `sudo` needs it inside confined programs, and those profiles are in other repositories. I could not test them, so I narrowed the glob only.
- A confined `dbus-launch` can no longer create `/var/lib/dbus/machine-id` if it is missing. On Debian the file exists, so I expect no effect, but I did not run it on a Kicksecure or Qubes system.
- The eight packages with 0 commits in the table need no patch. The audit found no new problem in them. `verify.sh` checks that each is still at its base commit.

<details><summary>What the checks run, and what they do not show</summary>

Every fix has a check that fails on the base commit and passes with the patch. The list of expected failures on the base commit is in `expected-base-failures.txt` in each folder of `harnesses/`, and `verify.sh` compares it exactly.

| Repository | The check runs | It does not show |
| --- | --- | --- |
| `browser-choice` | The real code with PyQt5 5.15 on the offscreen platform and real `bash`. A fake browser records the arguments it gets. The window and the `sys.argv` handling are not clicked through, and the `guimessages` module of Kicksecure is replaced by an empty one. | The path from another qube through `qubes.OpenURL` and `open-link-confirmation`. |
| `live-config-dist` | Real `sudo` 1.9 with the sudoers file of the patch, in a private mount namespace with a test user in the `sudo` group and a `calamares` that prints its environment. | A live ISO, Debian's own sudoers and a Wayland session. |
| `bootclockrandomization`, `apparmor-profile-dist` | `apparmor_parser -Q` 4.0 compiles the profile and the abstraction and the check reads the compiled rules. A small stand-in for `abstractions/base` includes `base.d`. | A profile loaded into the kernel and a program that runs under it. |
| `swap-file-creator` | The real script with stand-ins for `swapon`, `swapoff`, `safe-rm` and `df`, and for the helper scripts it sources. The stand-in `swapon` lists the canonical path, as `/proc/swaps` does. | A real `swapon`, a btrfs file system and a hibernation setup. |
| `rads` | The files in the checkout. | A boot with `systemd`. |

No package was built or installed.

</details>

<details><summary>Decisive lines before and after</summary>

`browser-choice`, base commit (`harnesses/browser-choice/check.py`):

```
FAIL: a URL with & reaches the browser whole
    [b'https://example.invalid/search?page=1']
FAIL: a URL with ; reaches the browser whole
    [b'https://example.invalid/']
uid=0(root) gid=0(root) groups=0(root)
FAIL: the command in the URL did not run
FAIL: the second repo has no purge script of its own
    purge-of-the-first-repo
FAIL: tab_changed() selects the checked card (AssertionError)
FAIL: Install without privileges logs the command that runs
    Executing command: echo script-with-privileges
```

The `uid=` line is the output of the `id` that the `;id` in the URL ran.

`browser-choice`, patched:

```
PASS: a URL with & reaches the browser whole
PASS: a URL with ; reaches the browser whole
PASS: the command in the URL did not run
PASS: the second repo has no purge script of its own
PASS: tab_changed() selects the checked card and enables Continue
PASS: Install without privileges logs the command that runs
PASS: run_launch('--profile=/tmp/x') starts nothing
```

`live-config-dist`, base commit and patched (`harnesses/live-config-dist/check.sh`):

```
FAIL: a PATH set on the sudo command line does not start another calamares as root
FAIL: a BASH_ENV set on the sudo command line is not run as root
FAIL: sudo --preserve-env is refused for the wrapper
FAIL: the wrapper does not start a calamares from the PATH of its caller

PASS: the sudo command of install-host runs the wrapper without a password
PASS: a PATH set on the sudo command line does not start another calamares as root
PASS: a BASH_ENV set on the sudo command line is not run as root
PASS: sudo --preserve-env is refused for the wrapper
```

`swap-file-creator`, base commit and patched (`harnesses/swap-file-creator/check.sh`):

```
FAIL: stop: a symlinked swap file that is in use is turned off
FAIL: start: a symlink to a 64 MiB file counts as 0 bytes of reclaimable space

PASS: stop: a symlinked swap file that is in use is turned off
PASS: start: a symlink to a 64 MiB file counts as 0 bytes of reclaimable space
PASS: start: the refused start keeps the symlink and the file behind it
PASS: start: a plain SWAPFILE is created and enabled
```

`bootclockrandomization` and `apparmor-profile-dist`, base commit and patched (`harnesses/apparmor/check.sh`):

```
FAIL: bootclockrandomization may read /run/qubes/this-is-templatevm (mask 'none')
FAIL: every profile may only read /var/lib/dbus/machine-id (mask '0xb802e')

PASS: bootclockrandomization may read /run/qubes/this-is-templatevm (mask '0x10004')
PASS: every profile may only read /var/lib/dbus/machine-id (mask '0x10004')
```

`rads`, base commit:

```
FAIL: the unit rads-block-display-manager that the comment tells the user to mask is shipped
```

</details>

<details><summary>Final result of verify.sh</summary>

```
ALL CHECKS PASSED
```

`verification.log` has the whole output. Run `verify.sh` with `QUBES_REPOS_DIR` set to a directory that has a clone of each repository, as the script header says.

</details>

<details><summary>Models used</summary>

| Step | Model |
| --- | --- |
| Discovery of the problems | Gemini 4 Neon |
| Review of the patches, two rounds | Gemini 4 Neon |
| Checks of every finding, patches, harnesses and this page | Claude Sonnet 5.5 |

</details>

Written with AI assistance: Gemini 4 Neon found the problems and reviewed the patches, Claude Sonnet 5.5 wrote them with the harnesses and this page, and I checked none of it by hand.
