Example 1 (marmarek, qubes-core-admin#999): "This now iterates 3 times over the rules, and duplicates some of the code in `self.save()`. I'd prefer a single place that computes the earliest expiry."
Example 2 (ben-grande, qubes-core-admin#855): "The goal is speeding things up. Provide benchmarks and the method used to benchmark."
Example 3 (contributor reply, qubes-core-admin#1028 style): "Measured again with the fix: 12 ms instead of 180 ms per call, 10 runs each, numbers and script in the linked page. Untested on 4.2."
