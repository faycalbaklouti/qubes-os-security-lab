Applications list depend on filesystem listing order which isn't
deterministic. Sort data before comparing. Do not use set(), the test
should fail if there are duplicates.
