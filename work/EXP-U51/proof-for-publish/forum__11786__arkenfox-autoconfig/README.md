# Finding 05 (forum guide, tracker-only): the arkenfox guide turns a downloaded preferences file into code that Firefox ESR runs with full privileges in every qube based on the template

**Guide:** "[Guide] Automatically install extensions and configure new (dispvm) hardened Firefox profiles with arkenfox user.js and policies", <https://forum.qubes-os.org/t/11786>, rank 18 in the guides category by views (14,086 views on 14 Dec 2026), first post last edited 2023-01-22.
**Tested on:** private nested Qubes OS 4.3.2 lab, dom0 boot_id `c23bb9db-a6e7-4fe0-ac53-279b693b9ebc`, a clone of `debian-13-xfce` (`test-ffox`) with `firefox-esr 153.9.0esr-1~deb13u1`. Nested lab, KSM on at L0.

No Qubes isolation boundary is crossed: the result stays inside the template and the qubes based on it. Forum items are tracker-only; the user decides whether to post.

## What the guide does

Section 1 downloads `user.js` from the arkenfox repository's moving `master` branch in a disposable (`curl ... https://raw.githubusercontent.com/arkenfox/user.js/master/user.js`), copies it into the template, and converts it into Firefox's AutoConfig file:

```
cat $user_js | grep "user_pref" | grep -v "// user_pref" >> $firefox_cfg
sed -i 's/user_pref/pref/g' $firefox_cfg
```

with `autoconfig.js` pointing Firefox at `firefox.cfg`. The guide links Mozilla's AutoConfig page but does not say what it implies: `firefox.cfg` is not a preferences file but a JavaScript file that Firefox runs at every start, in every profile, in every qube based on the template. On Firefox ESR, which the guide uses (`/usr/lib/firefox-esr`), that script runs unsandboxed with full (chrome) privileges; regular Firefox releases have sandboxed AutoConfig to its documented preference API since Firefox 62 (<https://bugzilla.mozilla.org/show_bug.cgi?id=1455601>: "We are not sandboxing on the ESR"). A profile's `user.js`, which is what arkenfox ships, is only read for `user_pref()` calls. The guide's filter keeps any line that contains `user_pref` anywhere, so code on such a line goes into `firefox.cfg` unchanged.

## What the run showed (`logs/111-arkenfox.log`)

A benign stand-in for the downloaded file, with one line that carries a statement after a pref (it creates `/tmp/test-autoconfig-ran`):

| Arm | How the file is used | Marker created by Firefox |
|---|---|---|
| control | as a profile's `user.js` (what arkenfox intends) | no; Firefox wrote the 2 prefs to `prefs.js` |
| guide | converted with the guide's commands into `firefox.cfg` | yes, `-rw-r--r-- 1 user user 0 ... /tmp/test-autoconfig-ran` |
| stricter conversion | only lines that are exactly one `user_pref("name", value);` call | no; the two real prefs are kept |
| guide again | the guide's commands | yes |

```
--- firefox.cfg:
     1	// IMPORTANT: Start your code on the 2nd line
     2	pref("browser.startup.homepage", "about:blank");
     3	pref("privacy.resistFingerprinting", true);
     4	pref("test.demo", 1); try { var f = Components.classes["@mozilla.org/file/local;1"].createInstance(Components.interfaces.nsIFile); f.initWithPath("/tmp/test-autoconfig-ran"); f.create(0, 420); } catch (e) {}
##### guide arm: Firefox started normally (fresh profile)
firefox exit 0
marker: -rw-r--r-- 1 user user 0 Dec 14 12:26 /tmp/test-autoconfig-ran
```

## What the reader gives up, and whether the guide says so

Whoever controls the content of `user.js` at the moment of download (the arkenfox maintainers, or anyone who gets write access to that repository) gets code running with Firefox's privileges in every disposable based on the template, instead of only setting preferences. The guide doesn't pin a release or a commit and doesn't mention that `firefox.cfg` is executed. The real arkenfox `user.js` contains only plain `user_pref()` lines today, so nothing harmful happens with the current file; the point is the trust the conversion adds, not a known bad file.

Simple mitigations for the guide: pin a tagged arkenfox release and check it, and convert with a strict pattern such as

```
grep -E '^user_pref\("[^"]+", *(true|false|-?[0-9]+|"[^"]*")\);[[:space:]]*$' "$user_js" | sed 's/^user_pref/pref/' >> "$firefox_cfg"
```

(the "stricter conversion" arm above), or use Firefox's enterprise policies (`policies.json`, Section 2 of the same guide), which are data, not code.

## Evidence tier

Live nested Qubes OS 4.3.2 run in a throwaway template clone, removed afterwards (`qvm-remove -f test-ffox`). The stand-in file is not the real arkenfox file.

---

Lab host names, internal paths and test-qube names in this folder were replaced with neutral ones (`test-...`, `<workdir>`, `other-lab-qube`); nothing else in the logs was changed.
