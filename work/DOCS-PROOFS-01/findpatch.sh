#!/bin/sh
cd /srv/qubes-lab/runs/completion-20261212 || exit 1
for f in sdwdate-floor-clamp.patch fix02-main.patch 0001-server-read-the-page-count-only-from-the-Pages-line.patch 0001-client-archive-originals-stored-on-another-filesyste.patch 0001-pam_only_if_su-also-match-the-su-l-PAM-service.patch 02-img-converter-mv-T.patch 0001-dracut-do-not-autoload-kickstart-or-drivers-from-OEM.patch; do
  echo "== $f"
  find . -maxdepth 6 -name "$f" -not -path './TRACKER-DOCS*' -not -path './T3/*' -not -path './COUNCIL/*' -printf '%TY-%Tm-%Td %TH:%TM  %p\n' 2>/dev/null | sort | head -5
done
echo "== lanes K2 / L1c / K4 / J4 dirs"; ls -d K2* L1c* K4* J4* P-fix-prs 2>/dev/null
grep -n -i -E "model|opus|fable|gemini" P-fix-prs/SUMMARY.md 2>/dev/null | head -4
