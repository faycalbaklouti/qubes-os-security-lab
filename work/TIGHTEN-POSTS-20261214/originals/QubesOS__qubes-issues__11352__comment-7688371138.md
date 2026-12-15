@emanruse, one thing to keep in mind about how this issue got here: you opened it by pasting a capture from our public audit repository. We didn't submit it, so it never went through the verification and grading we run before anything goes to an official tracker.

That repository publishes leads as soon as they're written and keeps verifying and correcting them afterwards, without holding anything back until that's done. The capture is from 30 Nov, the first days of the audit, before most of that process was built into the tooling. The models follow the instructions they're given, and like a person they start from a hypothesis and then confirm its impact and severity. That early write-up stopped at the hypothesis, which is why it framed this as a leak.

Nobody has pretended this analysis isn't done with LLMs. They have clear strengths and weaknesses and should be taken for what they are, and we work to make their output as useful as we can. But judging all of the work by one early lead we didn't submit isn't an honest way to look at it.

@ryrona2, agreed that start-up and shutdown ordering is the check that matters. We're checking the start-up side now, whether a qube behind sys-firewall can send anything before its rules are loaded, and will link the result here.

Written with AI assistance.