#!/bin/bash
# Runs the two bookmark checks from README.md on a made-up bookmarks.tsv whose
# lines copy entries that the runs stored.
set -eu
d=$(mktemp -d)
trap 'rm -rf -- "$d"' EXIT
cd -- "$d"

printf '%s\t%s\t%s\n' \
    '2026-12-14 15:13:35+00:00' 'http://127.0.0.1:8000/page.html?patched-ctrl-d' 'SB-HTTP-OK' \
    '2026-12-14 15:20:52+00:00' 'http://127.0.0.1:8000/my page.html' $'Qubes Caf\u00e9 docs' \
    '2026-12-14 12:51:05+00:00' 'about:config' 'U53-A1 Bank Config' \
    '2026-12-14 12:51:04+00:00' 'file:///etc/passwd' 'U53-F1 Tax Statement' \
    '2026-12-14 15:53:24+00:00' 'https://evil.example/u8-stock/moc.knab-ym//:sptth' $'U53-U8S1 Bank\e[31mLogin\rFAKE\u202e' \
    '2026-12-14 15:53:24+00:00' 'https://evil.example/u8-stock/utf8-ctrl' $'U53-U8S2 Docs\u2028SecondLine\u061c\u200f' \
    '2026-12-14 17:53:09+00:00' 'http://127.0.0.1:8000/hidden-wide.html?arm=stock=wide' \
        "VS-WIDE Bank$(printf '\u3000%.0s' {1..30})https://mybank.example$(printf '\u3000%.0s' {1..6})" \
    '2026-12-14 17:53:09+00:00' 'http://127.0.0.1:8000/hidden-cr.html?arm=stock=cr' \
        "VS-CR Bank$(printf ' %.0s' {1..37})https://mybank.example"$'\r' \
    > bookmarks.tsv

f=bookmarks.tsv
echo "$ awk ... (bookmarks that are not web addresses)"
awk -F'\t' '$2 !~ /^https?:\/\// {print NR ": " $2}' "$f" | cat -v
echo "$ grep ... (titles with control characters, bidi marks or wide spaces)"
bad='[\x{1}-\x{8}\x{b}-\x{1f}\x{7f}-\x{9f}\x{61c}\x{200e}\x{200f}\x{2028}-\x{202e}\x{2066}-\x{2069}\x{3000}]'
LC_ALL=C.UTF-8 grep -nP "$bad" "$f" | cut -f2 | cat -v
