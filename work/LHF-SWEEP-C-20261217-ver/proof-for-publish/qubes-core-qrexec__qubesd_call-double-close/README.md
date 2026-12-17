# The qrexec library closes its qubesd socket twice on every call

Each time the qrexec code in dom0 asks qubesd to start a qube or create a disposable, it closes the same socket twice. The second close fails with "Bad file descriptor". The library function `qubesd_call2()` reads the reply with a helper that already closes the socket. It then closes the same descriptor again on its way out.

dom0 runs this code in a single-threaded child of the qrexec daemon, which opens nothing between the two calls. So the second close can't close another file and just fails. Only a multi-threaded user of the library could lose a descriptor that another thread had just opened. This is a reliability bug, not a security issue.

The same library exports the deprecated `load_service_config()`. It frees its `char **` argument instead of the string, which would crash any caller. No code in Qubes OS calls it.

| | |
|---|---|
| Component | `qubes-core-qrexec`, `libqrexec/ioall.c` and `libqrexec/exec.c` |
| Version | `main` at `af105736920a`; the same lines are in `v4.3.15` |
| Configuration | default dom0 |
| Who triggers it | any qube whose call starts a target or a disposable; the effect stays inside the dom0 process |
| Evidence | live: the shipped `qubes-core-qrexec-libs-4.3.15-1.fc41` in a bare-metal Qubes OS 4.3.2 dom0, called through a small driver that logs each close |

## Result

From [`dom0-qubesd_call-close.log`](dom0-qubesd_call-close.log):

```text
calling libqrexec-utils qubesd_call("dom0", "admin.vm.List")
socket(domain=1) = 3
connect(3, "/run/qubesd.sock") = 0
close(3) = 0
close(3) = -1 (Bad file descriptor)
qubesd_call returned a buffer, out_len=1596, status byte '0'
```

## How it was run

The driver in `qcall-close.c` loads the installed library and calls its `qubesd_call()`. It asks for the read-only method `admin.vm.List`. The library file has SHA-256 `5e36dd46fa1faad1b3570567e1b2e5dcdcee4880a4584b8fb19b1f22bebb2291`. The executable defines its own socket, connect and close functions, so the library calls go through them and get logged. It was built with `gcc -rdynamic -o qcall-close qcall-close.c -ldl`, run once as root in dom0 and then deleted.

## Limits

The double close was observed through the driver, not inside a running qrexec daemon, because that dom0 has no `strace`. The `load_service_config()` part was only read in the source.

## Files

| File | What |
|---|---|
| `dom0-qubesd_call-close.log` | the run in dom0, with package versions and file hashes |
| `qcall-close.c` | the driver |

In the log, `/root/e2e/run` replaces the internal work path.

Written with AI assistance: Gemini 4 Neon found it in a static analysis sweep, Claude Opus 5.5 verified it in dom0 and wrote this page, and no step was checked by hand.
