#!/usr/bin/python3
import os
import sys
import time

MODE_FILE = "/root/standin_mode"
LOG_DIR = "/var/log/qubes/qubes-update"
LOG_FILE = os.path.join(LOG_DIR, "update-agent.log")


def write_log(data: bytes) -> None:
    os.makedirs(LOG_DIR, exist_ok=True)
    with open(LOG_FILE, "wb") as f:
        f.write(data)


def main() -> int:
    mode = "benign_ok"
    if os.path.exists(MODE_FILE):
        with open(MODE_FILE, "r", encoding="utf-8") as f:
            mode = f.read().strip()

    out = sys.stdout.buffer
    err = sys.stderr.buffer

    if mode == "benign_ok":
        err.write(b"10.0\n")
        err.flush()
        out.write(b"Benign template update line 1\n")
        out.flush()
        time.sleep(0.5)
        err.write(b"50.0\n")
        err.flush()
        out.write(b"Benign template update line 2\n")
        out.flush()
        time.sleep(0.5)
        err.write(b"100.0\n")
        err.flush()
        write_log(b"2026-12-15 00:00:00,000 [Agent] Benign update completed\n")
        return 0

    if mode == "escapes":
        payload_lines = [
            b"CSI_SGR:\x1b[31mRED\x1b[0m\n",
            b"CSI_CLEAR:\x1b[2JAFTER\n",
            b"CSI_DA1:\x1b[cEND\n",
            b"CSI_DSR:\x1b[6nEND\n",
            b"OSC_TITLE:\x1b]0;TITLE_PROBE\x07END\n",
            b"OSC_COLOR:\x1b]10;?\x07END\n",
            b"OSC_CLIP:\x1b]52;c;VEVTVA==\x07END\n",
            b"DCS_PROBE:\x1bP+q544e\x1b\\END\n",
            b"C1_CTRL:\x9b31mRED\x9b0m \x9d0;C1TITLE\x9c \x90+q544e\x9cEND\n",
            b"C0_CTRL:NUL\x00BEL\x07BS\x08TAB\tCR\rOVERDEL\x7fEND\n",
            b"UTF8:caf\xc3\xa9 BIDI:\xe2\x80\xaeabc BAD:\xff\xfe\x80\xc0\xafEND\n",
            b"e2e-exp-u62-tmpl:out: SPOOFED_OUT_LINE\n",
            b"e2e-exp-u62-tmpl:err: SPOOFED_ERR_LINE\n",
            b"e2e-exp-u62-tmpl updating 99.0\n",
            b"e2e-exp-u62-tmpl done error\n",
        ]
        err.write(b"10.0\n")
        err.flush()
        for line in payload_lines:
            out.write(b"OUT_" + line)
            err.write(b"ERR_PRE_" + line)
        out.flush()
        err.flush()
        err.write(b"100.0\n")
        err.flush()
        for line in payload_lines:
            err.write(b"ERR_POST_" + line)
        err.flush()
        log_payload = b"".join(b"LOG_" + line for line in payload_lines) + (
            b"2026-12-15 00:00:00,000 agent exit code: 0\n"
            b"2026-12-15 00:00:00,000 FORGED_DOM0_LOG_ENTRY\n"
        )
        write_log(log_payload)
        return 0

    if mode == "longline_64k":
        err.write(b"10.0\n")
        err.flush()
        prefix = b"L64K_START_"
        suffix = b"_L64K_END"
        body = prefix + b"A" * (65536 - len(prefix) - len(suffix)) + suffix
        assert len(body) == 65536
        out.write(body + b"\n")
        out.write(b"AFTER_64K_LINE\n")
        out.flush()
        err.write(b"100.0\n")
        err.flush()
        write_log(b"2026-12-15 00:00:00,000 [Agent] longline_64k done\n")
        return 0

    if mode == "longline_100k":
        err.write(b"10.0\n")
        err.flush()
        prefix = b"L100K_START_"
        suffix = b"_L100K_END"
        body = prefix + b"B" * (100000 - len(prefix) - len(suffix)) + suffix
        assert len(body) == 100000
        out.write(body + b"\n")
        out.write(b"AFTER_100K_LINE\n")
        out.flush()
        err.write(b"100.0\n")
        err.flush()
        write_log(b"2026-12-15 00:00:00,000 [Agent] longline_100k done\n")
        return 0

    if mode == "progress_nan":
        out.write(b"Testing nan progress\n")
        out.flush()
        err.write(b"10.0\n")
        err.flush()
        time.sleep(0.2)
        err.write(b"nan\n")
        err.flush()
        time.sleep(0.2)
        err.write(b"100.0\n")
        err.flush()
        write_log(b"2026-12-15 00:00:00,000 [Agent] progress_nan done\n")
        return 0

    if mode == "progress_inf":
        out.write(b"Testing inf progress\n")
        out.flush()
        err.write(b"10.0\n")
        err.flush()
        time.sleep(0.2)
        err.write(b"inf\n")
        err.flush()
        time.sleep(0.2)
        err.write(b"100.0\n")
        err.flush()
        write_log(b"2026-12-15 00:00:00,000 [Agent] progress_inf done\n")
        return 0

    if mode == "progress_neg_inf":
        out.write(b"Testing -inf progress\n")
        out.flush()
        err.write(b"10.0\n")
        err.flush()
        time.sleep(0.2)
        err.write(b"-inf\n")
        err.flush()
        time.sleep(0.2)
        err.write(b"100.0\n")
        err.flush()
        write_log(b"2026-12-15 00:00:00,000 [Agent] progress_neg_inf done\n")
        return 0

    if mode == "progress_out_of_range":
        out.write(b"Testing negative and huge progress\n")
        out.flush()
        for val in (b"10.0\n", b"-50.0\n", b"250.0\n", b"1e20\n", b"100.0\n"):
            err.write(val)
            err.flush()
            time.sleep(0.15)
        write_log(b"2026-12-15 00:00:00,000 [Agent] progress_out_of_range done\n")
        return 0

    if mode == "progress_spaces":
        out.write(b"Testing whitespace-only stderr line\n")
        out.flush()
        err.write(b"10.0\n")
        err.flush()
        err.write(b"   \n")
        err.flush()
        err.write(b"100.0\n")
        err.flush()
        write_log(b"2026-12-15 00:00:00,000 [Agent] progress_spaces done\n")
        return 0

    if mode == "many_lines":
        err.write(b"10.0\n")
        err.flush()
        chunk = []
        for i in range(100010):
            chunk.append(f"LINE_{i:06d}\n".encode("ascii"))
            if len(chunk) >= 2000:
                out.write(b"".join(chunk))
                chunk.clear()
        if chunk:
            out.write(b"".join(chunk))
        out.flush()
        err.write(b"100.0\n")
        err.flush()
        write_log(b"2026-12-15 00:00:00,000 [Agent] many_lines done\n")
        return 0

    if mode == "big_log":
        err.write(b"10.0\n")
        err.flush()
        out.write(b"Testing 12 MiB update-agent.log\n")
        out.flush()
        err.write(b"100.0\n")
        err.flush()
        head = b"BIGLOG_HEAD_MARKER\n"
        tail = b"BIGLOG_TAIL_MARKER\n"
        line = b"X" * 1023 + b"\n"
        os.makedirs(LOG_DIR, exist_ok=True)
        with open(LOG_FILE, "wb") as f:
            f.write(head)
            for _ in range(12 * 1024):
                f.write(line)
            f.write(tail)
        return 0

    if mode == "error_exit":
        out.write(b"OUT_ON_ERROR_LINE\n")
        out.flush()
        err.write(b"ERR_ON_ERROR_LINE\n")
        err.flush()
        write_log(b"2026-12-15 00:00:00,000 [Agent] error_exit 24\n")
        return 24

    out.write(f"Unknown mode: {mode}\n".encode("ascii"))
    out.flush()
    return 1


if __name__ == "__main__":
    sys.exit(main())
