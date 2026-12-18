#!/bin/sh
R=/srv/qubes-lab/runs/completion-20261212
cd $R || exit 1
for f in QubesOS__qubes-app-linux-usb-proxy__usb-import-port-lock-11120 QubesOS__qubes-core-admin-client__10313-events-runtime-cache QubesOS__qubes-builder-rpm__161 QubesOS__qubes-builderv2__host-git-config QubesOS__qubes-app-linux-split-ssh__agent-filter QubesOS__qubes-builderv2__publish-state-fixes; do
  echo "== $f"; ls -d */proof/$f */proofs/$f */proof-for-publish/$f 2>/dev/null | head -3
done
for l in IF4 IF8 L8-e2e-build-boot K2-e2e-apps; do
  echo "## $l"; ls $l 2>/dev/null | head -12 | tr '\n' ' '; echo
  grep -h -i -o -E '.{0,60}(claude[- ](opus|fable)[- ]5[.-][0-9]|gemini[- ]4[- ](neon|carbon)|gpt[- ]6[.0-9]* ?(astra|sol)?).{0,60}' $l/SUMMARY.md $l/STATUS $l/*.note 2>/dev/null | head -4
done
grep -rn -i "host-git\|host_git" $R/*/SUMMARY.md 2>/dev/null | head -3
