# QubesOS/qubes-core-admin#1000

dispvm: save inherited firewall on domain-create-on-disk [sec:high]

Decision: changed (security grounds added to the first lines).

Inserted text:

Such a disposable then has full network access, so software in a disposable the user meant to keep offline or restricted can reach the network, and nothing warns the user. In the test below, the template's only rule is `drop`. After a `qubesd` restart on stock 4.3.53, the named disposable got `accept` in its NetVM and pinged out 3 of 3 times, and 0 of 3 with this PR.
