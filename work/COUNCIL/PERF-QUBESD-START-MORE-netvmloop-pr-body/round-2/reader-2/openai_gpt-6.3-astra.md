1. This is a performance optimization for detecting NetVM loops. It proposes following the chain of network providers to check for a cycle.

2. Not stated.

3. Walks up the NetVM chain to check for loops.

4. Not stated.

5. Does the new check catch every loop the old one caught, including cycles involving the default NetVM? How much time does it save on a realistic configuration?

6. None.

7. Yes. I'd want to see the performance measurements and regression tests for loop detection. The supplied text contains only the title, so I can't see that section.
