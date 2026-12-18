| Page | Base text not kept as such | Why |
|---|---|---|
| qubes-app-linux-split-gpg2__43 | `e2e-l3-gvs` | test qube name; the page calls it the stock server (run.log keeps the name) |
| qubes-app-linux-split-gpg2__43 | `e2e-l3-gvp` | test qube name; the page calls it the PR server (run.log keeps the name) |
| qubes-app-linux-split-gpg2__43 | `e2e-l3-gc` | test qube name; the page calls it the client qube (run.log keeps the name) |
| qubes-app-linux-split-gpg2__43 | `5519/ECDSA` | base text 'Ed25519/ECDSA' is written 'Ed25519 and ECDSA' (tokenizer artefact) |
| qubes-app-linux-split-gpg__trusted-key | `e2e-k1a-tpl` | test template name; the page calls it the throwaway template (the logs keep the name) |
| qubes-app-linux-split-gpg__trusted-key | `e2e-k1a-vault` | test qube name; the page calls it the backend |
| qubes-app-linux-split-gpg__trusted-key | `e2e-k1a-gpga` | test qube name; the page calls it client A |
| qubes-app-linux-split-gpg__trusted-key | `e2e-k1a-gpgb` | test qube name; the page calls it client B |
| qubes-app-linux-split-gpg__trusted-key | `/etc/qubes/policy.d/29-e2e-k1a.policy` | policy file path with the test name; the page says setup-once.sh creates it |
| qubes-app-linux-split-gpg__trusted-key | `qubes.Gpg * <client> @default allow target=e2e-k1a-vault` | policy rule quoted with the backend name written as <backend> |
| qubes-app-linux-split-ssh__agent-filter | `comment.md` | the file is not in the folder; the comment was posted on qubes-issues#1962 (comment 7649654888, ops/completion-2026-12-12/ACTIONS.md) and the page links it |
| qubes-app-linux-split-ssh__agent-filter | `<PROOF_URL>` | placeholder text that belonged to the missing comment.md |
| qubes-app-linux-split-ssh__agent-filter | `../side-findings/selinux-ssh-add-option.log` | the path does not exist in the tracker; the page links qubes-issues#11396 and its record instead |
| qubes-app-linux-split-ssh__selinux-option-files | `setup.sh` | script list collapsed into a link to scripts/, which holds every script |
| qubes-app-linux-split-ssh__selinux-option-files | `runA.sh` | script list collapsed into a link to scripts/, which holds every script |
| qubes-app-linux-split-ssh__selinux-option-files | `runB.sh` | script list collapsed into a link to scripts/, which holds every script |
| qubes-app-linux-split-ssh__selinux-option-files | `runC.sh` | script list collapsed into a link to scripts/, which holds every script |
| qubes-app-linux-split-ssh__selinux-option-files | `lib.sh` | script list collapsed into a link to scripts/, which holds every script |
| qubes-app-linux-split-ssh__selinux-option-files | `v-prep.sh` | script list collapsed into a link to scripts/, which holds every script |
| qubes-app-linux-split-ssh__selinux-option-files | `c-obs.sh` | script list collapsed into a link to scripts/, which holds every script |
| qubes-app-linux-split-ssh__selinux-option-files | `tmirror-*.sh` | script list collapsed into a link to scripts/, which holds every script |
| qubes-app-linux-split-ssh__selinux-option-files | `SHA256SUMS` | listed under build/, which is not part of the published record (the page says so) |
| qubes-app-linux-usb-proxy__65-rerun-l4 | `e2e-l4-uf:1-1 ... unknown usb device` | output quote with a test qube name; the page quotes the part without the name, and the log has the line |
| qubes-app-linux-usb-proxy__65-rerun-l4 | `e2e-l4-ub:1-1` | test qube name; the page says the stick is 1-1 of the backend qube |
| qubes-app-linux-usb-proxy__65-rerun-l4 | `e2e-l4-uf` | test qube name; the page calls it the frontend qube |
| qubes-app-linux-usb-proxy__65-rerun-l4 | `e2e-l4-ub` | test qube name; the page calls it the backend qube |
| qubes-app-linux-usb-proxy__65-rerun-l4 | `qvm-device usb list e2e-l4-uf` | command with a test qube name; written with <frontend> |
| qubes-app-linux-usb-proxy__65-rerun-l4 | `e2e-l4-uf:1-1 ?******: unknown vendor unknown usb device` | output with a test qube name; the page quotes '?******: unknown vendor unknown usb device', and the log has the line |
| qubes-app-linux-usb-proxy__65-rerun-l4 | `e2e-l4-ub:1-1 USB_Storage: Linux Foundation ... e2e-l4-uf (attached)` | output with test qube names; the page quotes 'USB_Storage: Linux Foundation ...' and says attached to the frontend |
| qubes-app-linux-usb-proxy__65-rerun-l4 | `qvm-usb detach e2e-l4-uf e2e-l4-ub:1-1` | command with test qube names; written with <frontend> and <backend> |
| qubes-app-linux-usb-proxy__65-rerun-l4 | `e2e-l4-n10b` | name of another test's qube; the page calls it an unrelated test qube |
| qubes-app-linux-usb-proxy__65 | `qvm-usb detach front e2e-b2b-usb:1-1` | command with a test qube name; the page names the check 'Detaching with qvm-usb detach' |
| qubes-app-linux-usb-proxy__65 | `backend_domain=e2e-b2b-usb` | output with a test qube name; the page says backend_domain is the backend qube |
| qubes-app-linux-usb-proxy__65 | `backend_domain=e2e-b2b-front` | output with a test qube name; the page says backend_domain is the frontend qube |
| qubes-app-linux-usb-proxy__65 | `e2e-b2b-usb` | test qube name; the page calls it the USB backend qube |
| qubes-app-linux-usb-proxy__65 | `e2e-b2b-front` | test qube name; the page calls it the frontend qube |
| qubes-app-linux-usb-proxy__65 | `e2e-b2b-usb:1-1 USB_Storage: Linux Foundation Multifunction Composite Gadget` | output with a test qube name; the page quotes the part after the name and says it is 1-1 of the backend |
| qubes-app-linux-usb-proxy__malformed-interfaces-11339 | `e2e-u2v-usb:1-1 ?******: Manuf Serial1` | output with a test qube name; the page quotes '?******: Manuf Serial1' and says it is 1-1 of the test USB qube |
| qubes-app-linux-usb-proxy__malformed-interfaces-11339 | `e2e-u2v-*` | test qube name prefix with an internal run name; the page says the names begin with e2e- |
| qubes-app-linux-usb-proxy__usb-import-port-lock-11120 | `KSM on at L0` | internal wording; written as 'KSM was on in the KVM host', next to the timing caveat |
| qubes-app-linux-usb-proxy__usb-import-port-lock-11120 | `4-device` | the '8 concurrent 4-device qvm-usb attach rounds' row is written 'Concurrent qvm-usb attach of 4 devices to a running qube, 8 rounds' |
| qubes-app-yubikey__empty-key-login | `/etc/pam.d/e2e-k1a-yktest` | test PAM service path with an internal run name; the page calls it a dedicated PAM service and lists its three lines |
| qubes-app-yubikey__empty-key-login | `echo -n anything \\| /usr/bin/yk-auth` | the command moved out of the table, so its pipe is written unescaped: `echo -n anything / /usr/bin/yk-auth` |
| qubes-core-admin-addon-whonix__32 | `e2e-l5-gwt` | test qube name; the page calls it the Whonix-Gateway template clone |
| qubes-core-admin-addon-whonix__32 | `e2e-l5-fed` | test qube name; the page calls it the Fedora app qube |
| qubes-core-admin-addon-whonix__32 | `qvm-features e2e-l5-wst anon-timezone ''` | command with a test qube name; written as "anon-timezone '' on the Whonix-Workstation template" |
| qubes-core-admin-addon-whonix__32 | `e2e-l5-gw` | test qube name; the page calls it the Whonix-Gateway app qube |
| qubes-core-admin-addon-whonix__32 | `e2e-l5-*` | test qube name prefix with an internal run name; the page says all throwaway test qubes |
| qubes-core-admin-client__543 | `qvm-backup -d e2e-l1-store` | command with a test qube name; written 'qvm-backup -d <storage qube>' |
| qubes-core-admin-client__544 | `e2e-l2-hvm` | test qube name; the page calls it the HVM test qube |
| qubes-core-admin-client__544 | `e2e-l2-saud` | test qube name; the page calls it the AudioVM or the audio qube |
| qubes-core-admin-client__544 | `qvm-service e2e-l2-saud audiovm on` | command with a test qube name; written 'the service audiovm turned on with qvm-service' |
| qubes-core-admin-client__544 | `/etc/qubes/policy.d/29-e2e-l2.policy` | policy file path with an internal run name; the page says the 16 rules are in t544.log and the file was removed |
| qubes-core-admin-client__544 | `audiovm=e2e-l2-saud` | setting with a test qube name; written 'Its audiovm is the AudioVM' |
| qubes-core-admin-client__545-truncated-chunks | `qvm-shutdown: error: Failed to shut down: e2e-u8sub-vm-1` | output with a test qube name; the page quotes 'error: Failed to shut down' for the restored qube |
