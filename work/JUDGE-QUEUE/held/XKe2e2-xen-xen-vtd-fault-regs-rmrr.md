# XKe2e2-xen-xen-vtd-fault-regs-rmrr: PARTIALLY SENT, 2/2 HELD (JQ25-MAIL, 2026-12-12 21:16 UTC)
Proton answered SMTP 554 "[2011] Sending limit has been reached" on the third message of the series.
- SENT 0/2 cover: <179711021235.3735659.5086459426218107048@proton.me> (in Proton Sent folder)
- SENT 1/2: <179711021235.3735659.13639715847617383918@proton.me> (in Proton Sent folder)
- NOT SENT 2/2 "VT-d: check the index before reading the RMRR device scope array" (Message-ID was only generated, not in Sent)
- To: xen-devel; Cc: Jan Beulich, Andrew Cooper, Roger Pau Monné <roger.pau@amd.com>, Teddy Astie
## To finish (not before 2026-12-13T03:15:00Z)
Send ONLY 0002 as a reply to the cover, same recipients, under the mail lock with the hydroxide swap:
  hsend.py --to xen-devel@lists.xenproject.org --cc "Jan Beulich <jbeulich@suse.com>" --cc "Andrew Cooper <andrew.cooper3@citrix.com>" --cc "\"Roger Pau Monné\" <roger.pau@amd.com>" --cc "Teddy Astie <teddy.astie@vates.tech>" --in-reply-to "<179711021235.3735659.5086459426218107048@proton.me>" 0002-VT-d-check-the-index-before-reading-the-RMRR-device-.patch
Kit unchanged: XK-e2e2/kits/xen-vtd-fault-regs-rmrr/. Then move this file to done/ and log_action.sh + sent-ids.txt.

Update 2026-12-14 17:26 UTC (judge JQ-MAIL-REPLIES-20261214): this plan is replaced by queue item XEN-VTD-REPLY-20261214. Our reply to Jan Beulich went out as <179726911339.1694759.7032500333333801747@proton.me> and says 2/2 stays unsent unless he or another maintainer asks for it. 2/2 is prepared in XEN-VTD-REPLY-20261214/followup-2of2/ (condition in CONDITION.md); never send it on the old plan.
