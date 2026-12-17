# The sys-gui power-supply client crashes on malformed lines and reads past a heap string

The power-supply client in a GUI domain crashes when a line from its sender lacks a field or isn't JSON. It also reads past the end of a heap string on every normal line. The client, `qubes-psu-client`, runs as root and turns each JSON line it gets from `qubes.PowerSupply` into ioctls on the dummy power-supply device. It doesn't check the parse result or missing fields. A line without the name field, a line that isn't JSON, or a property set to `null` makes it pass a NULL pointer to `strncpy()`. For each property it also hands the parser's key string to the add-property ioctl, which copies 256 bytes. Keys are much shorter than that, so the copy reads past the end of their heap allocation.

This isn't a security issue, because only dom0 sends these lines. The Qubes salt formula for the GUI domain installs the sender in dom0 and allows `qubes.PowerSupply` only with `target=dom0`. The sender in dom0 always writes well-formed lines with string values. The over-read happens in normal use, but it has no visible effect while the bytes after the key are mapped. The module only uses the name up to its NUL.

| | |
|---|---|
| Component | `qubes-dummy-psu`, `receiver/qubes-psu-client.c` |
| Version | `main` at `4602afb3f9ae` |
| Configuration | opt-in: `sys-gui` with the `psu` dummy module enabled |
| Who controls the input | dom0 |
| Evidence | the real client source built in a Fedora 44 container (gcc 16.2.1, json-c 0.18) with ASan and UBSan |

## Results

| Input line | ASan build | Plain `-O2` build |
|---|---|---|
| `{"NAME": "BAT0", "TYPE": "POWER_SUPPLY_TYPE_BATTERY", "POWER_SUPPLY_PROP_STATUS": "Charging"}` | `heap-buffer-overflow`, 256-byte read from a 25-byte key, `qubes-psu-client.c:160` | runs, exit 0 |
| `{"TYPE": "POWER_SUPPLY_TYPE_BATTERY"}` | `SEGV` in `strncpy()`, `qubes-psu-client.c:104` | crashes, exit 139 |
| `not json` | `SEGV` in `strncpy()`, `qubes-psu-client.c:104` | crashes, exit 139 |
| the first line with `"POWER_SUPPLY_PROP_STATUS": null` | the same over-read stops ASan first | crashes, exit 139 |

From [`run.log`](run.log):

```text
READ of size 256 at 0x71f809be00b9 thread T0
    #2 0x0000004016c8 in main /src/receiver/qubes-psu-client.c:160
0x71f809be00b9 is located 0 bytes after 25-byte region [0x71f809be00a0,0x71f809be00b9)
    #1 0x75c80b63e89b in json_object_object_add_ex (/lib64/libjson-c.so.5+0x589b)
/src/receiver/qubes-psu-client.c:104:3: runtime error: null pointer passed as argument 2, which is declared to never be null
```

## How to run it

The script `in-container.sh` installs the build packages, builds the client twice and replays each input file. It runs in the Fedora 44 container image. This folder is mounted as `/h` and the repository as `/src`. Link-time wrappers in `wrap.c` stand in for the parts that need a qube. The process wrapper replays the input file instead of starting `qrexec-client-vm`. Opening the device gets `/dev/null` instead. The ioctl wrapper copies as many bytes from its argument as the request encodes, as the module does with `copy_from_user()`.

## Limits

Nothing ran in a real `sys-gui` with the module loaded. The unterminated string copies and the shell command line were only read in the source. The command line comes from the systemd unit name, not from the sender. Advisory 39 covers the kernel module side.

## Files

| File | What |
|---|---|
| `run.log` | all eight runs |
| `in-container.sh`, `wrap.c`, `in-*.json` | the build script, the wrappers and the four input lines |

In the logs, `/src` and `/h` are the container mounts.

Written with AI assistance: Gemini 4 Neon found it in a static analysis sweep, Claude Opus 5.5 verified it and wrote this page, and no step was checked by hand.
