#!/bin/sh
X=/srv/lanes/xenwave
O=${O:-/srv/lanes/XV-046/tmp/xenidx}
mkdir -p "$O"
export XENIDX_THREADS=4
run() {
	name=$1; shift
	echo "### $name: $*" > "$O/$name.tsv"
	"$X/venv/bin/python" "$X/xenidx.py" "$@" >> "$O/$name.tsv" 2>&1
	echo "done $name rc=$?"
}
run sim-lz4_uncompress similar r44:xen/common/lz4/decompress.c:lz4_uncompress -k 20
run sim-unlz4 similar r44:xen/common/unlz4.c:unlz4 -k 20
run sim-peek_old_byte similar r44:xen/common/unlzma.c:peek_old_byte -k 20
run sim-write_byte similar r44:xen/common/unlzma.c:write_byte -k 20
run sim-unlzma similar r44:xen/common/unlzma.c:unlzma -k 20
run q01a query --tree r44 "decoder loop reads compressed input bytes without an input end pointer, trusting the requested output size" -k 20
run q01b query --tree r44 "length field read from the stream used to advance the input pointer without comparing it to the remaining input length" -k 20
run q02a query --tree r44 "match copy where a back-reference distance of zero is accepted and the copy reads output bytes not yet written" -k 20
run q02b query --tree r44 "back-reference offset checked only against the start of the output buffer before copying earlier output" -k 20
run q03a query --tree r44 "subtract a fixed trailer size from an unsigned input length before checking that the input is at least that long" -k 20
run q03b query --tree r44 "read a 4-byte header field from the input buffer without checking that four bytes remain" -k 20
run q04a query --tree r44 "remaining output length not decreased for the last partial chunk so further chunks write past the output buffer" -k 20
run q04b query --tree r44 "decompressor in caller-buffer mode advances the output pointer with no total output capacity check" -k 20
run q05a query --tree r44 "repeated-match distance used to index previously written output without checking it against the bytes written so far" -k 20
run q05b query --tree r44 "circular dictionary index computed from a distance larger than the allocated buffer" -k 20
run q06a query --tree r44 "decompressor writes output until a size field from the stream header is reached without knowing the caller's buffer size" -k 20
run q06b query --tree r44 "decompression output buffer sized from a trailer field while the decoder trusts a different length from the stream" -k 20
echo ALLDONE
