SUBJECT: Re: [RFC PATCH 0/2] VT-d: walk all fault registers and stop RMRR scope walks at the end

In-Reply-To: <c822ed52-ed27-4331-9a6f-3371bd00fd97@suse.com>

On 14.12.2026 10:57, Jan Beulich wrote:
> Taking this to raise a more general question: You have sent quite a few
> patches, all as RFC. Yet all of them that I looked at so far don't
> really make clear what comments you're looking for: There are no specific
> questions afaics.

You're right, I should have asked. RFC only meant: no Signed-off-by.
Patch 1: is scaling the register count by PRIMARY_FAULT_REG_LEN fine,
or would you rather walk the registers by index, as
__do_iommu_page_fault() does?

> This patch didn't make it to my inbox, nor to the list archives [1].
> (Maybe it is being held in moderation.)

2/2 never left: my mail provider refused it (sending limit). Shall I
send it?

> We're going to need to figure out whether / how we can take such
> contributions.

They, like this reply, come from an automated, AI-assisted audit of the
Xen code Qubes OS uses. Which do you prefer: patches like these, plain
bug reports, or neither? I'll hold my other non-security fixes until
you've decided.

faycalbaklouti
