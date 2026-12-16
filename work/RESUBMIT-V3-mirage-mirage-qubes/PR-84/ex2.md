<!-- mirage/mirage-qubes#77 "use the fast memory stat all the time by palainp", merged; opening text -->

relevant is ocaml/ocaml#12023 -- so the story changed between OCaml 4 and OCaml 5, and the recommendation for "precise results" is to run a "Gc.full_major ()followed byGc.quick_stat ()`. Now, I'm not sure how precise our numbers should be in here!?
