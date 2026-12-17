DELETE ", as in the secondary-storage guide" because step 3 already names the guide.
REPLACE "LVM also has to see some volume group" WITH "LVM must also see a volume group" because “some” adds nothing to the precondition.
REPLACE "Create a qube in the new pool, then start it and shut it down. This works." WITH "Create, start and shut down a qube in the new pool. All three succeed." because this states the baseline result directly.
REPLACE "This first start still works." WITH "The first start succeeds." because “still” adds nothing to the observed result.
REPLACE "It also repairs a system that already has the pool." WITH "It also works if the pool already exists." because the shorter wording preserves the workaround's scope.
REPLACE "creates an empty `/etc/lvm/devices/system.devices` at install time when the file is missing." WITH "creates an empty `/etc/lvm/devices/system.devices` at install time if missing." because the sentence already identifies the file.
