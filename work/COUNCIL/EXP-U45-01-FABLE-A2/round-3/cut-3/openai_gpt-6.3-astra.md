REPLACE "The qubes_proxy strategy accepts" WITH "qubes_proxy accepts" because the strategy name identifies it.
REPLACE "Create a new disposable on every run, named" WITH "Name each run's new disposable" because the subject already says to create a new one.
REPLACE "Unlike a fixed name, the random part means that a" WITH "With a random suffix, a" because the previous paragraph already identifies the fixed name.
DELETE ", such as one that failed to start," because the reason for avoiding name reuse applies to any leftover disposable.
REPLACE "Once the disposable has started" WITH "After the disposable starts" because both specify the same point at which cleanup begins.
REPLACE "also when a later setup step fails" WITH "even if a later setup step fails" because it states the failure case more directly.
REPLACE "instead of in that qube" WITH "instead" because the first test already identifies the existing app qube.
DELETE ", which left it running before" because the fix commit already explains the consequence of failed policy setup.
