# Clipboard, appmenu, audio and converter fixes in six repositories

Ten small fixes in six repositories. A clipboard that the qube cannot convert no longer leaves the previous qube's clipboard in dom0. A screenshot of two monitors no longer closes all windows of the qube that it is pasted into. A stopped qube gives up the microphone. A long launcher name no longer stops the menu update of a template. Error dialogs show the text of an exception. Tests are in their own commits. The harnesses run the real code of the patched functions. They fail on the base commits and pass with the patches.

## What the patches change

| Repository | What breaks | Fix |
|---|---|---|
| `qubes-gui-agent-linux` | When the owner of the selection refuses the conversion or returns an empty property, the agent sends nothing. The daemon keeps waiting, the clipboard of the previous qube stays in dom0 and a later paste sends it to another qube. | Send an empty clipboard in both cases. Also free the data of the first property read. |
| `qubes-gui-daemon` | Pasting a dom0 image only checks the total size. A 5120x1440 screenshot passes, the agent in the qube accepts at most 4096x4096 and exits, so every window of the qube closes. A width and height that wrap around also pass. | Check width, height and the limit of the target qube, as the copy side already does. |
| `qubes-gui-daemon` | A stopped qube stays the owner of the microphone, because the AudioVM entry that marks it is only removed at the next start. Auto-attach and ask-to-attach skip the microphone for other qubes. | Remove the entry when the qube shuts down. |
| `qubes-desktop-linux-common` | An entry name of 164 to 1000 bytes is legal in a template. The menu file of a DispVM adds up to 84 bytes, so writing it fails with `ENAMETOOLONG` and the update of that template and all qubes based on it stops. | Skip entries whose name leaves no room for the longest prefix, with a warning. |
| `qubes-desktop-linux-menu` | A launcher of a template without `qubes.StartApp` has the qube name at another place in its command. Starting it in a new DispVM finds no name, returns an empty command and the menu fails. | Look for the name where that layout has it. |
| `qubes-desktop-linux-menu` | A launcher with an unclosed quote in `Exec` raises `ValueError` out of the file event handler and leaves a half filled entry in the list. | Fill the entry first and drop the file when that fails. |
| `qubes-desktop-linux-manager` | The error dialogs of `qui-domains` pass the text of an exception to Pango markup. A message with `<`, `>` or `&` shows no text, and a tag in it is interpreted. | Escape the text. |
| `qubes-desktop-linux-manager` | A usb device and a webcam can share a port. The device tray matches a detached or removed device by qube and port only, so it drops the entry of whichever comes first. | Compare the device class from the event name too. |
| `qubes-app-linux-pdf-converter` | A file without a newline byte is all in the first line that the server reads for the password. The rest is empty, so the file is refused as empty input. | Refuse only when the first line and the rest are both empty. |
| `qubes-app-linux-pdf-converter` | When an OCR page fails before it has a document, the cleanup closes the document of the previous page a second time. | Start every page without a document. |

## Checks

| Check | Code it runs | Before | After |
|---|---|---|---|
| `gui_agent_selection.sh` | the real `process_xevent_selection()` against a private X server | a refused conversion and an empty property send nothing | both send an empty clipboard |
| `gui_daemon_clipboard.sh` | the real `get_qubes_clipboard_image()` | the screenshot, the wrapping size and a qube that allows no images are sent | none of the three is sent |
| `test_011_shutdown_removes_config` | the real `on_domain_shutdown()` with a stand-in AudioVM | the entry stays | the entry is removed |
| `test_101_get_appmenus_long_name` | the real `get_appmenus()` | a 164 character name is kept | it is skipped, 163 characters are kept |
| two menu tests | the real `ApplicationInfo` and `DesktopFileManager` | no command, and `ValueError` | the command for the new qube, and the file is dropped |
| four manager tests | the real `show_error()`, the shutdown error text and the device tray handlers | invalid markup, and the wrong device is dropped | valid markup, and only the device of that class is dropped |
| two converter tests | the real `main()` of the server and `_save_ocr_reps()` | the file is refused, and a document is closed twice | the file is converted, and each is closed once |

The harnesses of the two C repositories cut the changed functions out of the tree under test. They build them with `-Wall -Wextra -Werror -fsanitize=address,undefined` and small stand-ins for the rest of the program. After the fixes the regression runs pass. These are 10 tests of the audio daemon extension, 23 of the appmenus package, 10 of the menu file manager, 30 of the domains and devices tray and 94 of the converter.

## Limits of the evidence

I ran the unit tests and the harnesses on a Linux build host. I did not test on a live Qubes OS system. The `vchan` libraries are not installed here, so I did not build `qubes-guid` or the GUI agent whole. The harnesses compile only the changed functions. The two C fixes have no unit tests, because neither repository has a place for them.

A converter run as root fails the unit test that expects an unreadable directory, also on the base commit. The regression run leaves that class out.

## Earlier work and overlap

The open draft `QubesOS/qubes-gui-daemon#208` already records the copied size of a qrexec clipboard fetch, so this series leaves that out. It answers `QubesOS/qubes-issues#11494`. The microphone fix is in a different handler than the open draft in `QubesOS/qubes-gui-daemon#207`. The qui-devices fix is a different file and a different bug than `QubesOS/qubes-desktop-linux-manager#366`, which escapes device names in a dialog of the devices widget.

Findings that I left out, so that nothing is submitted twice or half done:

- The stale `INCR` state and the stale image buffer of the unreleased clipboard image code in the GUI agent. This is a state machine rework for the maintainers to decide.
- The size limits in `qui/clipboard.py` for an image copied in dom0 and the source name in a GuiVM. The GuiVM part needs a decision on the clipboard policy, and the daemon check already stops the crash.
- The bound on the control loop of `pacat-simple-vchan`. I could not build or run the audio daemon here.
- In the converter, the unfinished send task, the masked exit codes for a missing LibreOffice or FFmpeg, the trailing output of a disposable, two files with the same stem and the password for a video. Each needs a design choice.

## Files

- `patches/<repository>/` has the commits as `git format-patch` output, fixes and tests in separate commits.
- `harnesses/` has the two C harnesses and their shell wrappers.
- `trees.json` has the base commit, the final commit and tree, and every commit of each repository.
- `verify.sh` applies the patches with `git am`, compares the trees and runs every check before and after. `verification.log` is its output.
- `style-check.log` lists the checks of every commit message, of every patch series and of this page.

Run it with `REPOS_SEARCH_PATH=/path/one:/path/two ./verify.sh`. The directories hold git checkouts of the six patched repositories and of the core admin, core admin client, qrexec, linux utils and GUI common repositories. The script needs git, bash, gcc with the X11 headers, a virtual X server, and Python with pytest, PyGObject, pyxdg and lxml. It installs `gbulb` with pip when that is missing.

<details><summary>Models used</summary>

| Step | Model |
|---|---|
| Discovery of the problems | Gemini 4 Neon |
| Patches, tests, harnesses and this page | Claude Sonnet 5.5 |
| Cross-family review of the patches | Gemini 4 Carbon |

</details>

Written with AI assistance: Gemini 4 Neon found the problems, Claude Sonnet 5.5 wrote patches, tests and page, Gemini 4 Carbon reviewed.
