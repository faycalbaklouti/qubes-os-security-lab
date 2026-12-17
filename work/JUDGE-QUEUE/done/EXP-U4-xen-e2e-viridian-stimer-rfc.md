# EXP-U4-xen-e2e-viridian-stimer-rfc: SENT (JQ25-MAIL)
- 2026-12-12 21:09 UTC, [RFC PATCH] x86/viridian: prevent overflow and zero interval in start_stimer()
- Message-ID: <email> (found in Proton Sent folder)
- To: xen-devel; Cc: Paul Durrant <email> (VIRIDIAN M:), Jan Beulich, Andrew Cooper, Roger Pau Monné <email>, Teddy Astie (X86 M:/R: in staging MAINTAINERS, checked today), security@xenproject.org
- Sent text: JQ25-MAIL/send-viridian.patch (code diff unchanged; git apply --check OK on current staging time.c)
- Changes by judge: lead with plain impact; "guest hung permanently" (contradicted the 35 s timeout) -> "did not recover within the 35 s test window"; ">= 2 GHz CPUs" claim narrowed to "shift is 2 on the 2.70 GHz test CPU"; standard anonymous RFC/DCO note; security@ reason states stimer is not in libxl's default viridian set; added a below-the-line note on the behaviour change found in review (started non-lazy periodic timer re-armed with vs->expiration still in the future, e.g. time_vcpu_thaw(), now expires at now + count instead of vs->expiration + count); prose wrapped at 72 cols. No Signed-off-by.
