# The arkenfox forum guide turns a preferences file into code that Firefox ESR runs with full privileges

The [forum guide to hardened Firefox profiles in disposables](https://forum.qubes-os.org/t/11786) converts the arkenfox preferences file into an AutoConfig file. The original `user.js` only sets preferences. AutoConfig is JavaScript that Firefox runs at every start, and Firefox ESR, the guide's browser, runs it with full privileges. The guide's conversion keeps any line that contains `user_pref`, so code on such a line runs in every qube based on the template. A test with a harmless stand-in file showed this on Qubes OS 4.3.2.

No Qubes OS boundary is crossed, because the code stays inside the template and its qubes. The guide doesn't warn that whoever controls the download can run code in Firefox, not just set preferences. The guide downloads the file from the moving `master` branch and doesn't pin a release.

## What the guide does

The guide's title is "Automatically install extensions and configure new (dispvm) hardened Firefox profiles with arkenfox user.js and policies". Section 1 downloads `user.js` in a disposable, copies it into the template and runs these two lines there, as root:

```sh
cat $user_js | grep "user_pref" | grep -v "// user_pref" >> $firefox_cfg
sed -i 's/user_pref/pref/g' $firefox_cfg
```

`autoconfig.js` then points Firefox ESR at `firefox.cfg`. The guide links Mozilla's page on AutoConfig, but it doesn't say that the file is executed. Regular Firefox releases have run AutoConfig in a sandbox since Firefox 62. Mozilla left ESR out of that in 2018 ([bug 1455601](https://bugzilla.mozilla.org/show_bug.cgi?id=1455601): "We are not sandboxing on the ESR"), and the test below shows that ESR 153 still runs such code.

## Result

The stand-in had one extra line that carries a statement after a normal preference. The statement only creates an empty marker file in `/tmp`, through `nsIFile`, an internal interface of Firefox that is not part of the limited API of sandboxed AutoConfig. Firefox ESR 153.9.0esr started once in each arm ([111-arkenfox.log](111-arkenfox.log)):

| Arm | How the file was used | Marker file created |
|---|---|---|
| Control | as a profile's `user.js`, the way arkenfox intends | no |
| The guide | converted with the guide's two lines into `firefox.cfg` | yes |
| A stricter conversion | only lines that are exactly one `user_pref(...)` call kept | no |
| The guide again | the guide's two lines | yes |

```text
##### guide arm: Firefox started normally (fresh profile)
firefox exit 0
marker: -rw-r--r-- 1 user user 0 Dec 14 12:26 /tmp/test-autoconfig-ran
##### safer conversion: keep only lines that are a single user_pref(...) call
marker: ls: cannot access '/tmp/test-autoconfig-ran': No such file or directory
```

The actual arkenfox file wasn't reviewed.

## Safer ways for the guide

- Download a tagged arkenfox release instead of `master`, and check it.
- Convert with a strict pattern, as the third arm did:

  ```sh
  grep -E '^user_pref\("[^"]+", *(true|false|-?[0-9]+|"[^"]*")\);[[:space:]]*$' "$user_js" | sed 's/^user_pref/pref/' >> "$firefox_cfg"
  ```

- Use Firefox's enterprise policies (`policies.json`, Section 2 of the same guide). Policies are data, not code.

## Setup

A private Qubes OS 4.3.2 system in a KVM virtual machine, dom0 boot_id `c23bb9db-a6e7-4fe0-ac53-279b693b9ebc`. The test ran in a throwaway clone of `debian-13-xfce` with `firefox-esr` 153.9.0esr-1~deb13u1, which was removed afterwards. KSM was on at the host, and nothing here depends on timing or memory. The guide was read on 14 December 2026, when it was rank 18 of the forum's guides by views (14,086 views). Its first post was last edited on 22 January 2023.

## Files

- [111-arkenfox.sh](111-arkenfox.sh), [111-arkenfox.log](111-arkenfox.log): the four arms. The script changes a template. Run it only in a throwaway clone.

Test qube names were replaced with neutral ones. Nothing else was changed.

Models used: finding by Claude Opus 5.5, verification by Gemini 4 Neon, text by Claude Opus 5.5, review of the text by GPT 6.3 Astra.

Written with AI assistance.
