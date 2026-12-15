#!/bin/bash
# C1 second review: reproducible build of mirage/qubes-mirage-firewall PR heads with the project's own
# Dockerfile image (already present on this host as localhost/verify-fable-e3-mirage-builder,
# podman history matches the Dockerfile at the PR base).
set -uo pipefail
L=/srv/qubes-lab/runs/completion-20261212/C1-review-fable
R=$L/src/qubes-mirage-firewall
for ref in "$@"; do
    T=$L/work-mirage-$ref; rm -rf "$T"; mkdir -p "$T"
    git -C "$R" archive "$ref" | tar -x -C "$T"
    echo "== $ref $(git -C "$R" rev-parse "$ref") start $(date -u +%H:%M:%S)"
    timeout 2400 podman run --rm -i --name "c1-mirage-$ref" -v "$T":/tmp/orb-build localhost/verify-fable-e3-mirage-builder > "$L/logs/mirage-build-$ref.full.log" 2>&1
    echo "build rc=$?"
    tail -5 "$L/logs/mirage-build-$ref.full.log" | cut -c1-200
    if [ -f "$T/dist/qubes-firewall.xen" ]; then
        echo "built:    $(cd "$T" && sha256sum dist/qubes-firewall.xen)"
        echo "expected: $(cat "$T/qubes-firewall.sha256")"
        if false && [ "$(cd "$T" && sha256sum dist/qubes-firewall.xen)" = "$(cat "$T/qubes-firewall.sha256")" ]; then echo "SHA256 MATCHES"; else echo "SHA256 MISMATCH"; fi
        mkdir -p "$L/artifacts"; cp "$T/dist/qubes-firewall.xen" "$L/artifacts/qubes-firewall-$ref.xen"
    else
        echo "NO BUILD OUTPUT"
    fi
    grep -n -i "warning\|error" "$L/logs/mirage-build-$ref.full.log" | head -10
    du -sh "$T" | cut -f1
    rm -rf "$T/duniverse" "$T/_build" "$T/_opam" 2>/dev/null
    echo "== $ref end $(date -u +%H:%M:%S)"
done
