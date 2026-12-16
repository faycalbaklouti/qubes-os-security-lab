DELETE "use restored qubes to " because the next two sentences explain how the restored qube gives the attacker root.
DELETE "then " because "The next qubesctl run" already establishes the sequence.
REPLACE "I reproduced this on 4.3.2: the restored qube's `qubes.SaltLinuxVM` service wrote a file as root in the target." WITH "On 4.3.2, the restored qube's `qubes.SaltLinuxVM` service wrote a file as root in the target." because the observed result establishes reproduction.
REPLACE "The qube `work` already exists in dom0 and is not in the backup." WITH "`work` already exists in dom0 and isn't in the backup." because the name identifies the qube.
REPLACE "qubesctl creates its own temporary management DispVM for `work` and never uses a qube it didn't create." WITH "qubesctl uses only a temporary management DispVM it creates for `work`." because the two clauses state the same requirement.
DELETE " (`disp-mgmt-<target>`)" because the summary already gives the exact naming pattern.
REPLACE "Before the next run, check each listed qube and remove it if needed." WITH "Check each listed qube and remove it if needed before the next run." because the instruction reads more directly with the action first.
