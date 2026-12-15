NEW MAINTAINER COMMENT (palainp, 2026-12-15T13:17:01Z, id 7736234122) on mirage/shared-memory-ring#45, posted after the one your brief quotes; your reply must answer this newest comment (re-read the whole thread before writing):

Thinking twice, the counters in the shared page are `uint32`, and, as you said, Xen uses `uint32` variables (and we use Ocaml `int` variables which are 63b). So I understand there is an issue when we compare internal values against something presented in the page by the other end, and that can be trigger sooner than 2^32 packet as the other end controls the value.
