#!/usr/bin/env python3
import ctypes
import math
import select
import struct
import sys
import time

def main():
    if len(sys.argv) < 2:
        print("usage: audio_rx.py <stubdom_domid> [duration_sec]", file=sys.stderr)
        sys.exit(2)
    domid = int(sys.argv[1])
    duration = float(sys.argv[2]) if len(sys.argv) > 2 else 6.5

    lib = ctypes.CDLL("libvchan-xen.so.1")
    lib.libvchan_client_init.argtypes = [ctypes.c_int, ctypes.c_int]
    lib.libvchan_client_init.restype = ctypes.c_void_p
    lib.libvchan_data_ready.argtypes = [ctypes.c_void_p]
    lib.libvchan_data_ready.restype = ctypes.c_int
    lib.libvchan_read.argtypes = [ctypes.c_void_p, ctypes.c_char_p, ctypes.c_size_t]
    lib.libvchan_read.restype = ctypes.c_int
    lib.libvchan_fd_for_select.argtypes = [ctypes.c_void_p]
    lib.libvchan_fd_for_select.restype = ctypes.c_int
    lib.libvchan_wait.argtypes = [ctypes.c_void_p]
    lib.libvchan_wait.restype = ctypes.c_int
    lib.libvchan_is_open.argtypes = [ctypes.c_void_p]
    lib.libvchan_is_open.restype = ctypes.c_int
    lib.libvchan_close.argtypes = [ctypes.c_void_p]
    lib.libvchan_close.restype = None

    play = lib.libvchan_client_init(domid, 4713)
    rec = lib.libvchan_client_init(domid, 4714)
    if not play or not rec:
        print(f"ERROR: libvchan_client_init failed domid={domid} play={play} rec={rec}")
        sys.exit(1)

    fd_play = lib.libvchan_fd_for_select(play)
    fd_rec = lib.libvchan_fd_for_select(rec)
    print(f"vchan_connected domid={domid} fd_play={fd_play} fd_rec={fd_rec}", flush=True)

    pcm_chunks = []
    total_bytes = 0
    ctrl_cmds = []
    buf = ctypes.create_string_buffer(4096)
    t_start = time.monotonic()
    t_end = t_start + duration
    BYTE_RATE = 44100 * 4  # 176,400 B/s stereo S16LE

    while time.monotonic() < t_end:
        if lib.libvchan_is_open(play) <= 0:
            print("WARN: play vchan closed early", flush=True)
            break
        while lib.libvchan_data_ready(rec) >= 4:
            n = lib.libvchan_read(rec, buf, 4)
            if n == 4:
                cmd_val = struct.unpack("<I", buf.raw[:4])[0]
                ctrl_cmds.append(f"0x{cmd_val:08x}")
            else:
                break
        elapsed = max(time.monotonic() - t_start, 0.001)
        if total_bytes > (elapsed + 0.15) * BYTE_RATE:
            time.sleep(0.015)
            continue
        ready = lib.libvchan_data_ready(play)
        if ready > 0:
            n = lib.libvchan_read(play, buf, min(ready, 4096))
            if n > 0:
                pcm_chunks.append(buf.raw[:n])
                total_bytes += n
        else:
            rlist, _, _ = select.select([fd_play, fd_rec], [], [], 0.05)
            if fd_play in rlist:
                lib.libvchan_wait(play)
            if fd_rec in rlist:
                lib.libvchan_wait(rec)

    lib.libvchan_close(play)
    lib.libvchan_close(rec)

    pcm = b"".join(pcm_chunks)
    usable = (len(pcm) // 4) * 4
    n_stereo_frames = usable // 4
    samples = struct.unpack(f"<{usable // 2}h", pcm[:usable]) if usable else ()
    left = samples[0::2]
    nonzero = sum(1 for s in samples if s != 0)
    peak = max((abs(s) for s in samples), default=0)

    # Measure frequency on a clean 0.5s (22050-frame) active tone window starting 1000 frames after tone onset
    est_freq = 0.0
    rms = 0.0
    onset = next((i for i, s in enumerate(left) if abs(s) > 2000), None)
    if onset is not None:
        w0 = min(onset + 1000, len(left))
        w1 = min(w0 + 22050, len(left))
        win = [s for s in left[w0:w1]]
        # Trim trailing silence if tone ended inside window
        while win and abs(win[-1]) < 200:
            win.pop()
        if len(win) > 2000:
            rms = math.sqrt(sum(float(s) * float(s) for s in win) / len(win))
            crossings = sum(1 for i in range(1, len(win)) if win[i - 1] <= 0 < win[i])
            est_freq = crossings / (len(win) / 44100.0)

    print(
        f"audio_summary pcm_bytes={len(pcm)} stereo_frames={n_stereo_frames} "
        f"nonzero_samples={nonzero} peak={peak} rms={rms:.1f} "
        f"est_freq_hz={est_freq:.1f} ctrl_cmds={ctrl_cmds}",
        flush=True,
    )
    if nonzero == 0 or peak < 1000:
        sys.exit(1)

if __name__ == "__main__":
    main()
