SUBJECT: Re: [RFC PATCH 0/2] VT-d: walk all fault registers and stop RMRR scope walks at the end

In-Reply-To: <c822ed52-ed27-4331-9a6f-3371bd00fd97@suse.com>

On 14.12.2026 10:57, Jan Beulich wrote:
> Taking this to raise a more general question: You have sent quite a few
> patches, all as RFC. Yet all of them that I looked at so far don't
> really make clear what comments you're looking for: There are no specific
> questions afaics.

You're right. RFC only meant that I can't add a Signed-off-by; I'll put
the question first from now on. For this series it is: is 1/2 the right
fix for the loop end in your 80589800ae62?

> This patch didn't make it to my inbox, nor to the list archives [1].
> (Maybe it is being held in moderation.)

It never left: my mail provider refused it with a sending limit error,
and I didn't re-send it. I can send it as a reply to the cover letter
if you want it.

> We're going to need to figure out whether / how we can take such
> contributions.

Understood. Would you take patches like these, plain bug reports, or
neither? Until you've decided, I'll hold back my other non-security Xen
fixes.

This reply, like the patches, was written with an AI coding assistant.
