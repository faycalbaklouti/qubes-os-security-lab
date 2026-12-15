Title: Clamp bytesused of queued output buffers to the buffer length

A writer can queue an output buffer with a `bytesused` far larger than the buffer, and a later `read()` on the capture side copies that many bytes. On kernels with `CONFIG_HARDENED_USERCOPY` (most distro kernels) this hits `kernel BUG at mm/usercopy.c:102` and kills the reader.

This happens when the format has no fixed `sizeimage`: compressed formats such as MJPEG, or the default format before the first `S_FMT`. In that case `vidioc_qbuf()` stores the user's `bytesused` unchanged. The fixed-size path already clamps it to `sizeimage`. This PR clamps the other path to `buffer.length`.

Reproducer, from one process with two fds on `/dev/video0`:

1. Writer: `S_FMT` MJPEG 640x480, `REQBUFS(2)` mmap, `QBUF(index=0, bytesused=64 MiB)`.
2. Reader: `read(fd, buf, 64 MiB)`.

| | main (`1023148`) | this PR |
|---|---|---|
| MJPEG, `read()` | `usercopy: Kernel memory exposure attempt detected from vmalloc (offset 0, size 67108864)`, Oops | returns 1228800 |
| default format, no `S_FMT` | same Oops | returns 1228800 |
| `QUERYBUF` after `QBUF` | `bytesused` 67108864 | `bytesused` 1228800 |

Tested by building both versions against Ubuntu's `7.0.0-1018-aws` headers (`-Wall -Wextra -Werror` with `-Wno-unused-parameter -Wno-sign-compare -Wno-missing-field-initializers`, no warnings) and booting that kernel in QEMU, one fresh boot per case. The test program and serial logs are available if useful.

Written with AI assistance.
