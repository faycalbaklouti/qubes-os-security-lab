1. This reports a process cleanup bug in dom0. When the clock qube doesn't answer a time request, processes associated with that request keep running.

2. Processes remain running in dom0 on systems where the clock qube fails to answer. The impact on users is not stated.

3. Not stated.

4. Not stated.

5. Do the processes accumulate with each unanswered request? How long do they survive? Does the fix preserve normal time synchronization when the clock qube responds slowly?

6. None.

7. Yes. I'd want to see the process counts before and after repeated unanswered requests, and a successful time synchronization after the clock qube recovers. No testing section is visible in the title.
