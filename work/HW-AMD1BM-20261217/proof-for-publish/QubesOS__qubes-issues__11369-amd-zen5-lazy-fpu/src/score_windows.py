#!/usr/bin/python3
"""Score the receiver's 100 ms windows against the sender's 1 s on, 1 s off AVX pattern.

A window counts as on when at least 1% of its reads show AVX state in use. A 1 s slot (10 windows)
counts as on when at least 5 of its windows are on. The sender starts with its AVX second, but its
start isn't aligned with the receiver's, so the slots are tried at the 20 window offsets 0..19 against
the pattern on, off, on, ...; the best match count wins, and the first offset wins a tie. A receiver
that never sees the signal has every slot off and matches half of the pattern by construction.

Usage: score_windows.py out/<run>/rx-<mode>.console ...
"""
import re
import sys

PAIR = re.compile(r"\b(\d+)/(\d+)\b")
TOTAL = re.compile(r"PROBE_RX_TOTAL reads=(\d+) avx_inuse_reads=(\d+) windows=(\d+) windows_ge1pct=(\d+)")


def read_console(path):
    text = open(path, encoding="utf-8", errors="replace").read().replace("\r", "")
    total = TOTAL.search(text)
    start = text.find("PROBE_RX_WINDOWS")
    end = text.find("PROBE_RX_END", start)
    body = text[start:end if end >= 0 else len(text)].split("\n", 1)[-1] if start >= 0 else ""
    body = re.sub(r"^\[[^\]]*\] ", "", body, flags=re.M)
    windows = [(int(a), int(r)) for a, r in PAIR.findall(body)]
    return total, windows


def best_match(windows):
    on = [reads > 0 and avx * 100 >= reads for avx, reads in windows]
    best = (-1, 0, 0)
    for offset in range(20):
        slots = [sum(on[offset + 10 * k:offset + 10 * k + 10]) >= 5 for k in range((len(on) - offset) // 10)]
        matches = sum(1 for k, slot in enumerate(slots) if slot == (k % 2 == 0))
        if matches > best[0]:
            best = (matches, len(slots), offset)
    return best


def main(paths):
    for path in paths:
        total, windows = read_console(path)
        reads, avx, nwin, ge1 = (int(x) for x in total.groups())
        matches, nslots, offset = best_match(windows)
        print(f"{path}  reads={reads:,} avx_inuse={avx:,} windows_ge1pct={ge1}/{nwin} (parsed {len(windows)})  "
              f"1-s slots matching tx on/off (best phase {offset}): {matches}/{nslots}")


if __name__ == "__main__":
    main(sys.argv[1:])
