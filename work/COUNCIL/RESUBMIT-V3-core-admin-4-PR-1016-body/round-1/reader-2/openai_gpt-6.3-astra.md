1. This is about Qubes waiting indefinitely for a response from the clockvm. The change aims to end that wait.

2. A clockvm can fail to respond, leaving its caller waiting indefinitely. Who is affected and which operation stalls are not stated.

3. It stops waiting for an unresponsive clockvm. How it does so is not stated.

4. Not stated.

5. Which operation hangs? How long does it wait after the change? What happens if the clockvm responds late or never responds, and does normal time synchronization still work?

6. None.

7. Yes. I’d want to see the stalled operation complete with an unresponsive clockvm and confirm that time synchronization still works with a responsive one. The supplied text shows no such section.
