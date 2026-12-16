# dom0 Pango 1.56.3: markup with many font features aborts the program that lays it out

Pango 1.56.3 in dom0 aborts the program that uses it when it lays out a markup span with about 30 font features and letter spacing (CVE-2026-147323). Pango 1.58.3 fixed it, and Fedora 41, the base of dom0, gets no more updates.

Two known bugs in Qubes code pass text from a qube to Pango as markup. One is in the Qubes Devices widget, which shows the names of USB devices that way ([QubesOS/qubes-issues#11384][i11384]). Its fix is [QubesOS/qubes-desktop-linux-manager#366][pr366]. The other is in the file-copy error dialog of dom0, which shows a file name from the qube. [Finding 03][f03] in this tracker describes it and has a patch. With this Pango, those bugs let a qube crash the widget or the dialog. The overflow writes fixed values. The stack protector stops the process, so only a crash was shown. Qubes OS doesn't count a denial of service as a security issue. The existing markup fixes prevent this crash, so no new report went upstream.

## What ran, and the result

| Run | Where | Result |
|---|---|---|
| `zenity` 4.0.5 with the span in its text, as the file-copy error dialog calls it | bare metal | aborted with signal 6 (exit 134) |
| The same, with `--no-markup` | bare metal | still open when the test stopped it (exit 124) |
| The same two calls | container | aborted with "stack smashing detected"; with `--no-markup`, no crash |
| Pango's own regression test for CVE-2026-147323 (issue 902) | container | aborted with "stack smashing detected" (exit 134) |
| The span in a GTK 3 label, as the Qubes Devices widget sets a device name | container | aborted with "stack smashing detected" (exit 134) |
| A harmless span in the same label | container | laid out normally |
| Pango's regression test for CVE-2026-147322 (issue 901) | container | returned normally, and valgrind found no error |

The attribute values of the span are in single quotes. dom0 filters the file name and replaces double quotes. By reading the code, the filter keeps single quotes, angle brackets and equals signs, as [Finding 03][f03] describes.

## Decisive lines

On bare metal ([log](verification/bare-metal-run-with-zenity.log)):

```text
date=2026-12-14T11:30:32Z host=dom0 boot_id=removed ksm_run=0 (bare-metal bare-metal-dom0-2, KSM off)
[...]
pango-1.56.3-1.fc41.x86_64
zenity-4.0.5-1.fc41.x86_64
[...]
ZENITY_LIVE without_no_markup rc=134 stderr=(zenity:1801965): dconf-CRITICAL **: [...]
ZENITY_LIVE with_no_markup rc=124 stderr=(zenity:1802016): dconf-CRITICAL **: [...]
```

The log cuts off after the initial dconf warnings about its directory for root. In the container the same call shows the abort ([log](verification/container-zenity-without-no-markup.log)):

```text
*** stack smashing detected ***: terminated
timeout: the monitored command dumped core
```

Pango's own test under valgrind in the container ([log](container/out/pango-902-valgrind.log)):

```text
pango 1.56.3
*** stack smashing detected ***: terminated
==79== 
==79== Process terminating with default action of signal 6 (SIGABRT)
[...]
==79==    by 0x4DEADB3: __stack_chk_fail (in /usr/lib64/libc.so.6)
==79==    by 0x48B5F52: ??? (in /usr/lib64/libpango-1.0.so.0.5600.3)
==79==    by 0x48AA4EF: ??? (in /usr/lib64/libpango-1.0.so.0.5600.3)
==79==    by 0x48AAD26: pango_shape_item (in /usr/lib64/libpango-1.0.so.0.5600.3)
```

## Setup

| Where | Versions | KSM |
|---|---|---|
| Bare metal, Qubes OS 4.3.2 | dom0 kernel 6.18.64-1, Xen 4.19.6, `pango` 1.56.3-1, `zenity` 4.0.5-1 | off |
| Container: Fedora 41 with dom0's package versions | `pango` 1.56.3-1, `gtk3` 3.24.43-2, `harfbuzz` 9.0.0-3; `zenity` from Fedora 41 for the `zenity` runs | on at the host |

The [Pango and label tests](container) used the [Containerfile][containerfile] and [`run_tests.sh`][runtests] of the audit. The container tests for `zenity` used a separate Fedora 41 image. Its definition isn't included. Nothing here measures time or memory, so KSM doesn't affect the results.

## What was not tested

- No USB device with such a name was attached. The widget path ran only as a GTK 3 label in the container.
- The test called `zenity` directly, without staging a failed copy to a qube that sends such a file name.
- CVE-2026-147322 didn't trigger on 1.56.3 with Pango's test. By reading, markup can't produce the attribute range that it needs.

## Files

| Path | Content |
|---|---|
| `container/pango_tests.c`, `container/gtk_markup.py` | Pango's two regression tests in C, and the label test |
| `container/out/` | the container runs, with and without valgrind |
| `verification/` | the bare-metal run and the container runs of `zenity` |

The bare-metal log also includes a shorter Template Manager run from that session. See the [full run][audit]. The restore lines in that log show no result: the script ended the restore tool (`rc=-15`) while it was still open at a dialog. The hashes of the container logs are in the audit's [`SHA256SUMS`][sums].

[i11384]: https://github.com/QubesOS/qubes-issues/issues/11384
[pr366]: https://github.com/QubesOS/qubes-desktop-linux-manager/pull/366
[f03]: ../../audit/tcb/historical-qsb-gap-components.md
[audit]: ../QubesOS__dom0__fedora41-third-party-fix-gaps/README.md
[containerfile]: ../QubesOS__dom0__fedora41-third-party-fix-gaps/evidence/container/Containerfile
[runtests]: ../QubesOS__dom0__fedora41-third-party-fix-gaps/evidence/container/run_tests.sh
[sums]: ../QubesOS__dom0__fedora41-third-party-fix-gaps/evidence/container/out/SHA256SUMS

Models used: finding and the container tests by Claude Opus 5.5, verification with the bare-metal and zenity tests by Gemini 4 Neon and Gemini 4 Carbon, text by Claude Opus 5.5, review of this text by GPT 6.3 Astra.

Written with AI assistance.
