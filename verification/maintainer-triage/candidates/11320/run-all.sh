#!/bin/bash
# Pre/post kernel-netns test matrix for QubesOS/qubes-issues#11320 (v2).
# Usage: sudo ./run-all.sh   (from the nft-forward-fix scratch directory)
set -u
D="$(cd "$(dirname "$0")" && pwd)"
L="$D/logs"
mkdir -p "$L"
status=0

failed_tests() {
    python3 - "$1" <<'EOF'
import sys, xml.etree.ElementTree as ET
r = ET.parse(sys.argv[1]).getroot()
print(" ".join(sorted(tc.get("name") for tc in r.iter("testcase")
                      if tc.find("failure") is not None or tc.find("error") is not None)))
EOF
}

count_tests() {
    python3 - "$1" <<'EOF'
import sys, xml.etree.ElementTree as ET
cases = list(ET.parse(sys.argv[1]).getroot().iter("testcase"))
print(len(cases), sum(1 for tc in cases if tc.find("skipped") is not None))
EOF
}

for tree in pre-main pre-r43 post-main post-r43; do
    echo "=== $tree @ $(git -C "$D/$tree" rev-parse HEAD)"
    python3 -c 'import ast, sys; ast.parse(open(sys.argv[1]).read(), sys.argv[1])' \
        "$D/$tree/network/qubes-setup-dnat-to-ns" && echo "python syntax OK" || status=1
    for f in qubes-ipv4.nft qubes-ipv6.nft qubes-antispoof.nft; do
        unshare -n nft -c -f "$D/$tree/network/$f" && echo "nft -c $f OK" || status=1
    done
    for cfg in bare:resolved full:resolved full:none; do
        config=${cfg%%:*}
        dns=${cfg#*:}
        label="$tree-$config-$dns"
        if [ "$dns" = resolved ]; then
            expected="test_upstream_dns_not_forwarded test_upstream_ipv4_not_forwarded_into_tunnel test_upstream_ipv6_not_forwarded_into_tunnel"
        else
            # with no DNS server dnat-dns already drops virtual DNS traffic
            expected="test_upstream_ipv4_not_forwarded_into_tunnel test_upstream_ipv6_not_forwarded_into_tunnel"
        fi
        QUBES_SRC="$D/$tree" NS_TAG="q$$" RUN_LABEL="$label" EVIDENCE_DIR="$L" \
            TEST_CONFIG="$config" DNS_MODE="$dns" PYTHONDONTWRITEBYTECODE=1 \
            pytest -v -s -p no:cacheprovider --junitxml="$L/junit-$label.xml" \
            "$D/test_nft_forward_guard.py" > "$L/pytest-$label.log" 2>&1
        rc=$?
        failed="$(failed_tests "$L/junit-$label.xml")"
        total="$(count_tests "$L/junit-$label.xml")"
        if [ "$total" != "14 0" ]; then
            echo "  UNEXPECTED test count/skips: $total"; status=1
        fi
        echo "  [$config/$dns] pytest rc=$rc tests/skipped=$total failed=[$failed]"
        case "$tree" in
            pre-*)
                if [ "$rc" -ne 1 ] || [ "$failed" != "$expected" ]; then
                    echo "  UNEXPECTED pre-fix result"; status=1
                else
                    echo "  pre-fix fails exactly as expected"
                fi ;;
            post-*)
                if [ "$rc" -ne 0 ] || [ -n "$failed" ]; then
                    echo "  UNEXPECTED post-fix result"; status=1
                else
                    echo "  post-fix passes"
                fi ;;
        esac
    done
done
echo "overall status=$status"
exit "$status"
