# QubesOS/qubes-core-admin#999

Lead/Change fine (marmarek's review threads are on code, no body text quoted). Added Tested: QubesDB still holding expired accept on stock after qubesd restart vs drop with PR, pings 3/3 vs 0/3, visible. Honest caveats: stock checked at 761 s vs PR at 149 s; disposable clone path not shown live (step B didn't reproduce on stock); two 'Task was destroyed but it is pending!' lines only in the PR run, not investigated. 2 folds.
