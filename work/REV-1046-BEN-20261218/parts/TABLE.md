| | R4.3 | R4.3 with this PR | R4.4 | R4.4 with this PR |
|---|---|---|---|---|
| qubesd restart until the Admin API answers, 316 qubes (40 runs per arm) | 26003 ms (25581-27464) | 25988 ms (24721-28408) | 2860 ms (2720-3002) | 2415 ms (2326-2580) |
| qubesd restart until the Admin API answers, 116 qubes (40 runs per arm) | 4742 ms (4494-5123) | 4659 ms (4498-5232) | 1221 ms (1185-1311) | 1149 ms (1094-1296) |
| load of qubes.xml, 316 qubes (50 loads per arm) | 2541 ms (2505-2614) | 2015 ms (1983-2069) | 935 ms (845-1203) | 472 ms (432-625) |
| load of qubes.xml, 116 qubes (50 loads per arm) | 813 ms (777-853) | 736 ms (713-790) | 161 ms (134-233) | 100 ms (83-135) |
| load of qubes.xml, 16 qubes (50 loads per arm) | 125 ms (116-140) | 123 ms (117-146) | 18 ms (16-24) | 17 ms (15-23) |
