#!/bin/bash
# Encodes raw frames with libtheora the way qubespdfconverter/client.py does and
# decodes the result with FFmpeg. Needs ffmpeg with libtheora.
#
# Expected, and checked here: the encoder exits with 0 for any width, and the
# FFmpeg decoder rejects a stream narrower than 18 pixels (libavcodec/vp3.c,
# "visible_width < 18"). The stream is not corrupt: FFmpeg's decoder refuses it.
# Exit status: 0 if ffmpeg behaves as listed, 1 otherwise.

command -v ffmpeg > /dev/null || { echo "SKIP: ffmpeg is not installed"; exit 0; }
ffmpeg -hide_banner -encoders 2> /dev/null | grep -q libtheora || { echo "SKIP: ffmpeg has no libtheora"; exit 0; }
tmp="$(mktemp -d)" || exit 2
trap 'rm -rf "$tmp"' EXIT

failures=0
check() {
    if [[ "$2" == "$3" ]]; then echo "PASS $1"; else echo "FAIL $1: got $3, want $2"; failures=$((failures + 1)); fi
}

for width in 16 17 18 19; do
    height=40
    head -c $((width * height * 3 * 2)) /dev/zero > "$tmp/raw.bin"
    ffmpeg -nostdin -hide_banner -loglevel error -y -f rawvideo -pix_fmt rgb24 \
        -s "${width}x$height" -framerate 1/1 -i - -map_metadata -1 -map_chapters -1 \
        -an -sn -dn -c:v libtheora -q:v 10 -f ogg "$tmp/out.ogv" < "$tmp/raw.bin"
    check "width $width: the encoder exits with 0" 0 "$?"
    ffmpeg -nostdin -v error -i "$tmp/out.ogv" -f null - 2> "$tmp/decode.log"
    status=$?
    if [[ "$width" -lt 18 ]]; then
        check "width $width: the FFmpeg decoder rejects the stream" yes \
            "$([[ "$status" -ne 0 ]] && grep -q 'Invalid frame dimensions' "$tmp/decode.log" && echo yes || echo no)"
    else
        check "width $width: the FFmpeg decoder accepts the stream" 0 "$status"
    fi
done

[[ "$failures" -eq 0 ]]
