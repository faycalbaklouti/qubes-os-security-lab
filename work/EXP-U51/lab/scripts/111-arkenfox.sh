#!/bin/bash
exec > /root/completion-20261212/EXP-U51/logs/111-arkenfox.log 2>&1
echo "=== EXP-U51 111-arkenfox $(date -u +%FT%TZ) host=$(hostname) dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id) (nested lab u51 on aws4, KSM on at L0)"
set -u
C=e2e-exp-u51-ffox
qvm-start $C 2>&1 | tail -1
echo "### Firefox in the template"; qvm-run -p --no-gui -u root $C 'dpkg -l firefox-esr | tail -1; ls -d /usr/lib/firefox-esr' 2>&1
echo "### stand-in for the downloaded user.js, delivered where the guide puts it (QubesIncoming/disp1234)"
qvm-run -p --no-gui -u root $C 'mkdir -p /home/user/QubesIncoming/disp1234; cat > /home/user/QubesIncoming/disp1234/user.js; chown -R user:user /home/user/QubesIncoming; cat -n /home/user/QubesIncoming/disp1234/user.js' 2>&1 <<'JS'
// stand-in for arkenfox user.js (benign): two ordinary prefs, one commented pref, one line that also carries a statement
user_pref("browser.startup.homepage", "about:blank");
// user_pref("commented.out", true);
user_pref("privacy.resistFingerprinting", true);
user_pref("u51.demo", 1); try { var f = Components.classes["@mozilla.org/file/local;1"].createInstance(Components.interfaces.nsIFile); f.initWithPath("/tmp/u51-autoconfig-ran"); f.create(0, 420); } catch (e) {}
JS
run_ff() { qvm-run -p --no-gui $C "rm -f /tmp/u51-autoconfig-ran; timeout 120 firefox-esr --headless $1 --screenshot /tmp/shot.png about:blank >/tmp/ff.log 2>&1; echo \"firefox exit \$?\"; ls -l /tmp/u51-autoconfig-ran 2>&1 | sed 's/^/marker: /'" 2>&1; }
echo "##### control: the same file used as a profile's user.js (what arkenfox intends)"
qvm-run -p --no-gui $C 'rm -rf /tmp/p1; mkdir -p /tmp/p1; cp /home/user/QubesIncoming/disp1234/user.js /tmp/p1/user.js' 2>&1
run_ff "--profile /tmp/p1"
qvm-run -p --no-gui $C 'grep -c "u51.demo\|resistFingerprinting" /tmp/p1/prefs.js 2>/dev/null | sed "s/^/prefs written by Firefox from user.js: /"' 2>&1
echo "##### guide Section 1 steps 2-3 as written (root in the template)"
qvm-run -p --no-gui -u root $C 'export firefox_cfg="/usr/lib/firefox-esr/firefox.cfg"
export user_js="/home/user/QubesIncoming/disp1234/user.js"
echo "// IMPORTANT: Start your code on the 2nd line" > $firefox_cfg
cat $user_js | grep "user_pref" | grep -v "// user_pref" >> $firefox_cfg
sed -i "s/user_pref/pref/g" $firefox_cfg
export autoconfig_js="/usr/share/firefox-esr/browser/defaults/preferences/autoconfig.js"
mkdir -p /usr/share/firefox-esr/browser/defaults/preferences
echo "pref(\"general.config.filename\", \"firefox.cfg\");" > $autoconfig_js
echo "pref(\"general.config.obscure_value\", 0);" >> $autoconfig_js
echo "--- firefox.cfg:"; cat -n $firefox_cfg; echo "--- autoconfig.js:"; cat $autoconfig_js; ls -l /usr/lib/firefox-esr/browser/defaults/preferences 2>&1 | head -3' 2>&1
echo "##### guide arm: Firefox started normally (fresh profile)"
run_ff ""
echo "##### safer conversion: keep only lines that are a single user_pref(...) call"
qvm-run -p --no-gui -u root $C 'export firefox_cfg="/usr/lib/firefox-esr/firefox.cfg"; echo "// IMPORTANT: Start your code on the 2nd line" > $firefox_cfg
grep -E "^user_pref\(\"[^\"]+\", *(true|false|-?[0-9]+|\"[^\"]*\")\);[[:space:]]*$" /home/user/QubesIncoming/disp1234/user.js | sed "s/^user_pref/pref/" >> $firefox_cfg; cat -n $firefox_cfg' 2>&1
run_ff ""
echo "##### guide conversion again (reverted to the guide's commands)"
qvm-run -p --no-gui -u root $C 'export firefox_cfg="/usr/lib/firefox-esr/firefox.cfg"; echo "// IMPORTANT: Start your code on the 2nd line" > $firefox_cfg; cat /home/user/QubesIncoming/disp1234/user.js | grep "user_pref" | grep -v "// user_pref" >> $firefox_cfg; sed -i "s/user_pref/pref/g" $firefox_cfg; wc -l $firefox_cfg' 2>&1
run_ff ""
qvm-shutdown --wait $C; qvm-remove -f $C

echo "=== END 111-arkenfox $(date -u +%FT%TZ)"
touch /root/completion-20261212/EXP-U51/logs/111-arkenfox.done
