#!/bin/bash
# EXP-U11 finding-01: xenvif segments a backend-marked GSO packet using the IP header's length
# field without checking it against the headers and data actually received.
# pre = upstream xenvif master (c042e3b) and the revision pinned by qubes-vmm-xen-windows-pvdrivers
# (94853a0); post = the same trees with patch/0001 applied (branches u11/gso-rx-length*).
cd "$(dirname "$0")"
SRC=${SRC:-/srv/qubes-lab/runs/EXP-U11/src/upstream-pv/xenvif}
CC=${CC:-gcc}
# -Wno-error=...: warning classes that the unmodified upstream code triggers under GCC (it is written for MSVC)
# -fno-sanitize=shift: the C AccumulateChecksum (only built for 32-bit drivers; x64 uses checksum_amd64.asm) tests
# "Current & (1 << 31)", which UBSan reports on every call although it behaves as intended; not what is tested here
CFLAGS="-std=gnu17 -g -O1 -Wall -Wextra -Werror -Wno-unknown-pragmas -fsanitize=address,undefined -fno-sanitize-recover=all -fno-omit-frame-pointer -Wno-error=unused-but-set-variable -Wno-error=old-style-declaration -fno-sanitize=shift"
export UBSAN_OPTIONS="halt_on_error=1:print_stacktrace=1:exitcode=87" ASAN_OPTIONS="exitcode=86:detect_leaks=0"
X=${X:-./extract.py}
UNEXPECTED=0
echo "== finding-01 xenvif GSO receive ($(date -u +%FT%TZ), $(hostname), $($CC --version | head -1))"
for side in pre-upstream post-upstream pre-qubes-pin post-qubes-pin; do
    case $side in
        pre-upstream) rev=c042e3b5beb149ab176bfffe785321388632540f;;
        post-upstream) rev=u11/gso-rx-length;;
        pre-qubes-pin) rev=94853a036fb318fb1eec481ac3fb9d01d0a90cdf;;
        post-qubes-pin) rev=u11/gso-rx-length-qubes-pin;;
    esac
    B=build/$side; rm -rf $B; mkdir -p $B/hdr
    git -C $SRC archive $rev include/xen include/ethernet.h include/tcpip.h include/llc.h | tar -x -C $B/hdr
    for f in include/vif_interface.h src/xenvif/parse.h src/xenvif/parse.c src/xenvif/checksum.c src/xenvif/receiver.c; do
        mkdir -p $B/src/$(dirname $f); git -C $SRC show $rev:$f > $B/src/$f
    done
    python3 $X $B/src/include/vif_interface.h include/vif_interface.h enum:_XENVIF_PACKET_HASH_ALGORITHM enum:_XENVIF_PACKET_HASH_TYPE \
        struct:_XENVIF_PACKET_HASH_V2 struct:_XENVIF_PACKET_HEADER_V1 struct:_XENVIF_PACKET_INFO_V2 \
        struct:_XENVIF_PACKET_CHECKSUM_FLAGS_V1 struct:_XENVIF_VIF_OFFLOAD_OPTIONS_V1 enum:_XENVIF_VIF_STATISTIC > $B/vif.inc
    python3 $X $B/src/src/xenvif/parse.h src/xenvif/parse.h struct:_XENVIF_PACKET_PAYLOAD > $B/parse-types.inc
    python3 $X $B/src/src/xenvif/receiver.c src/xenvif/receiver.c struct:_XENVIF_RECEIVER_FRAGMENT struct:_XENVIF_RECEIVER_HASH \
        struct:_XENVIF_RECEIVER_RING struct:_XENVIF_RECEIVER_PACKET struct:_XENVIF_RECEIVER > $B/types.inc
    { grep -n "define XENVIF_RECEIVER_RING_SIZE\|define XENVIF_RECEIVER_MAXIMUM_FRAGMENT_ID" $B/src/src/xenvif/receiver.c | sed 's/^[0-9]*://'; cat $B/types.inc; } > $B/types.tmp && mv $B/types.tmp $B/types.inc
    {
        python3 $X $B/src/src/xenvif/parse.c src/xenvif/parse.c __ParsePullup __ParseTcpHeader __ParseUdpHeader __ParseIpVersion4Header \
            __ParseIpVersion6Header __ParseLLCSnapHeader __ParseEthernetHeader ParsePacket
        python3 $X $B/src/src/xenvif/checksum.c src/xenvif/checksum.c AccumulateChecksum ChecksumVerify __ChecksumIpVersion4PseudoHeader \
            __ChecksumIpVersion6PseudoHeader ChecksumPseudoHeader ChecksumIpVersion4Header ChecksumTcpPacket ChecksumUdpPacket
        python3 $X $B/src/src/xenvif/receiver.c src/xenvif/receiver.c __ReceiverPacketMdlInit __ReceiverRingGetPacket __ReceiverRingPutPacket \
            __ReceiverRingGetMdl __ReceiverRingPutMdl ReceiverRingProcessTag ReceiverRingProcessChecksum ReceiverRingPullup \
            __ReceiverRingPullupPacket __ReceiverRingBuildSegment ReceiverRingCompletePacket ReceiverRingProcessLargePacket \
            ReceiverRingProcessStandardPacket ReceiverRingProcessPacket
    } > $B/code.inc
    if ! $CC $CFLAGS -Ishim -I$B/hdr/include -DEXTRACTED_VIF="\"$B/vif.inc\"" -DEXTRACTED_PARSE_TYPES="\"$B/parse-types.inc\"" \
        -DEXTRACTED_TYPES="\"$B/types.inc\"" -DEXTRACTED="\"$B/code.inc\"" -o $B/harness harness.c > $B/build.log 2>&1; then
        echo "BUILD FAILED ($side)"; head -40 $B/build.log; exit 1
    fi
    echo "  built $side from xenvif $(git -C $SRC rev-parse --short $rev)"
done
run() { # run SIDE CASE EXPECTED
    local out rc verdict mark=ok
    out=$(timeout 300 build/$1/harness $2 2>&1); rc=$?
    echo "$out" > build/$1/$2.log
    case $rc in 0) verdict=PASS;; 1) verdict=FAIL;; 86|87) verdict="FAIL (sanitizer: $(echo "$out" | grep -m1 -oE 'AddressSanitizer: [a-zA-Z-]+|runtime error: .{0,60}'))";; *) verdict="FAIL (exit $rc)";; esac
    case "$verdict" in "$3"*) ;; *) mark=UNEXPECTED; UNEXPECTED=1;; esac
    printf "  %-15s %-38s expected %-4s got %s  [%s]\n" $1 $2 $3 "$verdict" $mark
}
for tree in upstream qubes-pin; do
    for c in lro-on-ipv4-total-length-20 lro-on-ipv4-total-length-0-gso-65535 lro-on-ipv6-payload-length-0 lro-off-ipv4-total-length-20 lro-off-ipv4-total-length-0-gso-1 lro-off-ipv6-payload-length-0 lro-off-gso-on-udp; do
        run pre-$tree $c FAIL; run post-$tree $c PASS
    done
    for c in lro-on-gso-ipv4-valid-regression lro-off-gso-ipv4-valid-regression lro-on-gso-ipv6-valid-regression lro-off-gso-ipv6-valid-regression plain-tcp-regression plain-udp-regression; do
        run pre-$tree $c PASS; run post-$tree $c PASS
    done
done
echo "--- verbatim output of the malformed cases (upstream master, before / after)"
for c in lro-on-ipv4-total-length-20 lro-on-ipv4-total-length-0-gso-65535 lro-on-ipv6-payload-length-0 lro-off-ipv4-total-length-20 lro-off-ipv4-total-length-0-gso-1 lro-off-ipv6-payload-length-0 lro-off-gso-on-udp; do
    sed 's/^/pre:  /' build/pre-upstream/$c.log; sed 's/^/post: /' build/post-upstream/$c.log
done
echo "--- regression cases (upstream master, after)"
for c in lro-on-gso-ipv4-valid-regression lro-off-gso-ipv4-valid-regression lro-on-gso-ipv6-valid-regression lro-off-gso-ipv6-valid-regression plain-tcp-regression plain-udp-regression; do sed 's/^/post: /' build/post-upstream/$c.log; done
[ $UNEXPECTED -eq 0 ] && echo "OVERALL finding-01: OK - malformed cases fail before the patch and pass after it; regression cases pass on both" || echo "OVERALL finding-01: UNEXPECTED RESULT"
exit $UNEXPECTED
