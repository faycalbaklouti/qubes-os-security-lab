# Local evidence audit: VAR-25, VAR-28, VAR-03

The pinned code and five saved logs support three local observations. They do not support every description in `RESULTS.md`. The clipboard excerpts compress metadata, the socket client cannot identify an immediate EOF, and the timer test changes file times in two of its main cases.

| Lead | Local verdict | Tag | r44 | r43 |
|---|---|---|---|---|
| VAR-25 | confirmed-source | [bug:low] | Text and image | Text only |
| VAR-28 | confirmed-source | [bug:low] | Both tested sockets | Both tested sockets |
| VAR-03 | confirmed-source | ungraded | Timer and pending request | Unknown, checkout absent |

`confirmed-source` means the recorded component behavior agrees with the pinned implementation. In `VERDICTS.tsv`, `yes` for a release means that this local observation has source and log support for that pin. `harness_valid=yes` applies only to the observation described, not every claim in the report. No installed release, live effect or security classification was assessed.

## What was checked

Report and fixture paths are relative to `<lanes>/QUBES-HARNESS-VAR25-28/`. Source paths are relative to `<lanes>/qubeswave/trees/<release>/<repository>/`. Line numbers start at 1. I compared nonblank quoted lines in order, preserving whitespace and allowing omitted lines. I read the five logs, all three launchers and their C or Python fixtures. I did not run them.

| Repository | r44 HEAD | r43 HEAD |
|---|---|---|
| `qubes-gui-daemon` | `cd07eadd039f2108985020fb8c28769a92d650f3` | `89e98a401e7da1ae8958dd0f502f3a8a95c6afd9` |
| `qubes-core-qrexec` | `b36b25193bf1dbddb7424fa0eb3f9d09ee5dc1aa` | `205db68abd6d89dff1bc03bce8ce0c88749b7248` |
| `qubes-app-linux-split-gpg2` | `c72f19ce425e16f5120322422c52ad1568ffcbb2` | No checkout |

All five pins match the log headers and report. The cited files match their HEAD blobs byte for byte. I also compared tracked file contents with HEAD in those checkouts and both versions of `qubes-gui-common`, `qubes-core-vchan-xen` and `qubes-linux-utils`. I found no content differences. That does not establish the historical before/after `git status` claim at `RESULTS.md:4` or prove which bytes ran.

The saved ELF files contain the corresponding GUI source directory strings, `13.3.0` and sanitizer markers. The Python tracebacks show Python 3.12 paths. Only the GnuPG client prints its exact version in these logs. The complete version list at `RESULTS.md:3`, including the agent version, is not independently recorded here.

## VAR-25: partial clipboard files and unchanged metadata

The low bug tag is for inconsistent file state after a short write. Both text getters read a partial replacement while the **pre-read** files still describe the prior copy. The getters return data and length, not an attributed result. The fixture does not observe a policy decision or a GUI paste.

### Log fidelity

In `work/var25/`, the matching lines are in `var25-r44.log` and `var25-r43.log`. Of the nonblank lines in `RESULTS.md:27-85` and `:91-109`, 49/55 and 17/18 respectively are literal ordered matches. All seven exceptions are summaries of separate fields, not verbatim lines. Their values agree:

| Report line | Raw log | Raw field lines |
|---|---|---|
| 33 | r44 | 16, 23, 25, 27 |
| 41 | r44 | 43-45, 50, 52 |
| 52 | r44 | 101, 108, 110 |
| 63 | r44 | 134, 141, 145 |
| 72 | r44 | 190, 197, 201-203 |
| 82 | r44 | 224, 231, 235-237 |
| 98 | r43 | 38, 45, 47 |

| Case | r44 log | r43 log | Recorded observation |
|---|---|---|---|
| A | 9-61 | 9-53 | Prior 26-byte copy, then an 8,192-byte file and read with the new text prefix. |
| B | 66-119 | 58-103 | Prior 22-byte copy, then a 12,288-byte file and read with the new text prefix. |
| C1 | 121-151 | Not present | Text file empty, image file 8,192 bytes, metadata still text. Image check false, text read length zero. |
| C2 | 153-208 | Not present | Old 64×32 dimensions fit 8,192 bytes. Preview changes from `11` to `aa` bytes. Read length 8,192, first four bytes `aaaaaaaa` in hex. |
| C3 | 210-244 | Not present | Old 16×16 dimensions imply 1,024 bytes. Image file 12,288 bytes. Image check true, read fails with length zero. |

The complete logged metadata objects compare equal before and after A, B and C2. C1 and C3 have only the post-failure dump. The dumps show `vault`, event `1000` and `cleared:0`. Output samples prefixes, not the entire returned buffers. The logs also show failed notifications, omitted from the excerpts.

### Source and fixture limits

`gui-daemon/xside.c:1430` (r44) and `:1345` (r43) are the text `fopen` calls. The short-write checks are at `:1435` and `:1350`. Their error exits skip the source, event and metadata saves at `:1444-1447` and `:1359-1362`. The text getters at `:1046-1114` and `:1032-1100` use file length and clear the clipboard after reading.

Only r44 has the image handler. It truncates existing text at `:1560`, opens the image at `:1564` and checks the write at `:1569` before saving metadata at `:1578-1581`. The image check reads the metadata type, cleared flag and dimensions at `:1116-1128`. The getter checks exact file length at `:1130-1181`.

`run_var25.sh:14-59` includes release-specific sources and headers, selects image cases only on r44 and mounts a 1 MiB tmpfs. The logs show no compiler warnings or sanitizer reports. Leak detection was disabled. `harness_var25.c:1-74` includes `xside.c` with its main renamed and replaces `read_data` with a pipe. Contrary to the incomplete list at `RESULTS.md:21`, it also stubs `write_data`, `real_write_message`, `wait_for_vchan_or_argfd_once` and `vchan_register_at_eof`, besides three aborting `libvchan_*` functions. No replacement for clipboard file I/O appears.

The fixture constructs handles, request flags, protocol values, limits and event times (`:92-106,184-231,266-305`). It ignores `SIGXFSZ` and uses a real file-size limit or filler file (`:234-264`). The failure messages identify short writes, not the write's `errno`. `EFBIG` and `ENOSPC` are consistent with the setup, not measured at the failing `fwrite`. The direct reads omit the caller lock specified by the source comments. The fixture runs sequentially and lifts the limit or removes the filler before reading (`:303-339,348-409`). These results describe that sequence only.

## VAR-28: empty responses and six callback exceptions per pin

The low bug tag covers unhandled callback exceptions. No requirement that all invalid inputs receive an explicit denial was established. The fixture collected zero bytes in all 12 malformed cases per pin. Six had unhandled exceptions and six had ordinary validation diagnostics.

### Log fidelity

`RESULTS.md:126-152` matches `work/var28/var28-r44.log:2-28` exactly. The r43 log has the same lines 4-27, including all 19 case records. Lines 2, 3 and 28 differ by release, commit or PID. Each PID is stable within its own run (r44 `2806745`, r43 `2806811`). The ten selected diagnostics at `RESULTS.md:157-166` match both logs at `38,57,76,77,84-87,99,111`.

| Both logs | Evidence |
|---|---|
| 6-17 | `policy.sock`: allow/deny return 12/11 bytes without newline before and after eight empty responses. |
| 20-26 | `policy.EvalSimple`: allow/deny return 13/12 bytes with newline, four empty responses, then allow again. No second deny control here. |
| 32-76, 78-84, 90-111 | Six `Unhandled exception in client_connected_cb` messages. Four concern line handling, two concern the EvalSimple prelude. Chained tracebacks are not additional cases. |
| 77, 85-87, 112-113 | Four argument checks and two EvalSimple checks log errors or warnings without an unhandled exception. The last two are absent from the excerpt. |

### Source and fixture limits

`qrexec/tools/qrexec_policy_daemon.py` is byte-identical on both pins. The cited lines `84,181,277` define `handle_client_connection`, `qrexec_policy_eval` and `handle_qrexec_connection`, respectively. All eight daemon frame references per log match their source statements. Lines `90-96` read, decode ASCII and split the line. Lines `167,176` parse the prelude, called at `288`. Validation returns at `97-127,207-244,289-297` precede the response writes at `133-136,272-273`. Both handlers close the writer in `finally` (`138-139,308-309`).

The C function `parse_policy_response` is identical at `daemon/qrexec-daemon.c:881-997`. Lines `897-899` return `RESPONSE_MALFORMED` for zero bytes, distinct from `RESPONSE_DENY`. This is source context only. The Python client did not run that C parser.

`work/var28/run_var28.sh:7-14` isolates `/run`. `run_var28.py:115-167` selects the checkout via `PYTHONPATH`, writes a test policy and launches the module with `setpriv` as UID/GID 65534. The sockets are real. The replacement for qubesd drains requests and returns fixed three-domain JSON without checking the method (`:11-77`). The client supplies the protocol bytes directly, including prelude fields normally supplied by qrexec (`:169-261`). The long cases use 70,000 repeated bytes, not exactly 70 KiB. EvalGUI is checked for socket existence only.

`exchange()` (`:80-101`) tolerates a broken pipe on send and stops reading on either reset or EOF. It returns the accumulated bytes and records no latency. Thus `b''` does not prove “immediate EOF” or complete delivery of every input. The daemon output combines stdout and stderr (`:161-163,276-277`), not a separate per-case stderr capture. Liveness comes from process polling and successful later controls, not a long-running stability test.

## VAR-03: timer observations on r44 only

The timer checks a request before the agent inquiry. The saved run distinguishes a new request from one already approved. It does not establish a requirement to recheck an outstanding request, so the observation is ungraded. There is no corresponding r43 checkout or log in the supplied material.

### Log fidelity

`RESULTS.md:188-210` matches `work/var03/var03-r44.log:14-36` exactly, including the fixture's interpretive labels. The following distinctions matter:

| Log | `run_var03.py` | What the fixture measured |
|---|---|---|
| 14-17 | 429-449 | A timestamp set 301 seconds in the past, one prompt-shim call and `ERR 67109888` on a direct command. This is not a full client decrypt control. |
| 19-22 | 451-462 | A timestamp set 3,600 seconds in the future, client exit 0, matching plaintext and zero prompt-shim calls. No change to the system clock. |
| 24-29 | 464-511 | Two-second setting. The script requested 3.2 seconds of sleep. The printed 3.26 seconds starts before the request, not at sleep entry. A fresh command prompted and was filtered. The pending command completed with the count unchanged at two. |
| 31-36 | 513-559 | 300-second setting. The fixture moved the timestamp back 305 seconds from its recorded value. The fresh and pending results match the short test. There was no 305-second wait. |

Both pauses occur **after receipt** of `INQUIRE CIPHERTEXT`, before the response, despite the headers saying “BEFORE”. Both resumed cases compare the first returned `D` line to the captured baseline and report length 279, equality and final `OK`. Neither repeats the full plaintext comparison. The counts before and after are computed; the explanatory `delta=0` suffix is literal text.

### Source and fixture limits

In `splitgpg2/__init__.py`, `:615-645` reads `time.time()` and accepts a positive interval when `mtime + delay > now`. It does not require the timestamp to be in the past. Approval touches the timestamp. `command_PKDECRYPT` starts at `:950`, checks the timer at `:953` and calls the agent at `:954`. The inquiry handling at `:1035-1039,1046-1072,1126-1135,1174-1190` continues the same command without another timer call. The filtered error matches `:90-94,114-117,507-515`.

`work/var03/run_var03.sh:4-5` captures the Python driver's output. `run_var03.py:23-33,43-116,119-231,266-363` uses temporary keyrings, an unprotected RSA test key, GnuPG subprocesses, a local relay and a baseline agent exchange. It substitutes pipes or a local socket for the surrounding transport. Lines `420-427` select the checkout, client domain, config directory and shim path. The driver writes settings, not a dump of effective configuration. The module reads system and user configuration (`__init__.py:1490-1517`). No replacement for `time.time()` appears.

`RESULTS.md:179` overstates the UI records. Only `zenity` logs time, arguments and a configurable return code. `notify-send` logs time and arguments and always exits zero (`run_var03.py:390-418`). Neither is a real dialog. The driver removes its temporary directory (`:566-567`). The retained log gives counts and comparison results, not the original shim logs or full frames. Its header obtains `gpg2` version 2.4.4, not a separate `gpg-agent --version` (`:366-371`).
