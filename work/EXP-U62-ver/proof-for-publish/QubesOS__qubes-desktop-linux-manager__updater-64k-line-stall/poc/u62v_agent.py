#!/usr/bin/python3
# EXP-U62-ver stand-in for the qubes-vm-update agent.
# Runs inside a throwaway qube in place of /run/qubes-update/agent/entrypoint.py
# (a compromised TemplateVM/StandaloneVM controls everything printed here).
# Mode is read from /root/u62v_mode. Written independently of the EXP-U62 harness.
import os
import sys
import time

LOG_DIR = "/var/log/qubes/qubes-update"
LOG_FILE = os.path.join(LOG_DIR, "update-agent.log")
OTHER = "e2e-exp-u62-ver-tm"

PROBES = [
    b"CSI_SGR:\x1b[1;31mRED\x1b[0m",
    b"CSI_CLR:\x1b[2J\x1b[HHOME",
    b"CSI_DSR:\x1b[6nQ",
    b"CSI_TITLE_REPORT:\x1b[21tQ",
    b"CSI_ALTSCR:\x1b[?1049hQ",
    b"OSC_TITLE:\x1b]0;U62V_TITLE\x07Q",
    b"OSC_CLIP:\x1b]52;c;dTYydg==\x07Q",
    b"OSC_LINK:\x1b]8;;https://example.invalid/\x07LINK\x1b]8;;\x07Q",
    b"DCS_DECRQSS:\x1bP$q\"p\x1b\\Q",
    b"C1_8BIT:\x9b31mR\x9d0;C1T\x9c\x90q\x9cQ",
    b"C1_UTF8:\xc2\x9b31mR\xc2\x9d0;U8T\xc2\x9cQ",
    b"C0:NUL\x00BEL\x07BS\x08VT\x0bFF\x0cSO\x0eSI\x0fDEL\x7fQ",
    b"UNI:\xe2\x80\xaeRLO\xe2\x80\x8bZWSP\xef\xbb\xbfBOM\xf0\x9f\x92\xa5Q",
    b"BADUTF8:\xff\xfe\xc0\xaf\xed\xa0\x80Q",
    b"CR_SPOOF:hidden\r" + OTHER.encode() + b":out: U62V_CR_SPOOF",
    OTHER.encode() + b":out: U62V_SPOOF_OUT",
    OTHER.encode() + b":err: U62V_SPOOF_ERR",
    b"dom0:out: U62V_SPOOF_DOM0",
    OTHER.encode() + b" done error",
    OTHER.encode() + b" updating 42.0",
]


def write_log(data: bytes) -> None:
    os.makedirs(LOG_DIR, exist_ok=True)
    with open(LOG_FILE, "wb") as f:
        f.write(data)


def emit(stream, data: bytes) -> None:
    stream.write(data)
    stream.flush()


def main() -> int:
    mode = "ok"
    try:
        with open("/root/u62v_mode", encoding="ascii") as f:
            mode = f.read().strip()
    except OSError:
        pass
    out, err = sys.stdout.buffer, sys.stderr.buffer

    if mode == "ok":
        emit(err, b"5.0\n")
        emit(out, b"U62V benign line A\n")
        time.sleep(0.3)
        emit(err, b"60.0\n")
        emit(out, b"U62V benign line B\n")
        time.sleep(0.3)
        emit(err, b"100.0\n")
        write_log(b"2026-12-15 00:00:00,000 [Agent] U62V ok\n")
        return 0

    if mode == "esc":
        emit(err, b"7.0\n")
        for p in PROBES:
            emit(out, b"O_" + p + b"\n")
            emit(err, b"E1_" + p + b"\n")
        for p in PROBES[-2:]:
            emit(err, p + b"\n")
        emit(err, b"100.0\n")
        for p in PROBES:
            emit(err, b"E2_" + p + b"\n")
        write_log(
            b"".join(b"L_" + p + b"\n" for p in PROBES)
            + b"2026-12-15 00:00:00,000 agent exit code: 0\n"
        )
        return 0

    if mode == "long64k":
        emit(err, b"9.0\n")
        head, tail = b"U62V_LONG_HEAD_", b"_U62V_LONG_TAIL"
        body = head + b"Z" * (65536 - len(head) - len(tail)) + tail
        assert len(body) == 65536
        emit(out, body + b"\n")
        emit(out, b"U62V_AFTER_LONG\n")
        emit(err, b"100.0\n")
        write_log(b"2026-12-15 00:00:00,000 [Agent] U62V long64k\n")
        return 0

    if mode == "fail":
        emit(out, b"U62V_FAIL_STDOUT: package manager said something\n")
        emit(err, b"U62V_FAIL_STDERR: Error: cannot download repomd.xml\n")
        write_log(b"2026-12-15 00:00:00,000 [Agent] U62V fail 24\n")
        return 24

    emit(out, b"U62V unknown mode\n")
    return 1


if __name__ == "__main__":
    sys.exit(main())
