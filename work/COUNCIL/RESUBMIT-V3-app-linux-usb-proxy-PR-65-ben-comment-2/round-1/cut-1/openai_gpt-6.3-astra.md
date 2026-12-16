REPLACE "I checked the other commits from #56 and #58." WITH "I checked both #56 and #58." because the following sentences identify the commits.
REPLACE "a9dc337 (blacken) changes no behaviour: the Python AST is identical before and after." WITH "a9dc337 (blacken) changes no behaviour: the Python AST is unchanged." because unchanged already expresses the comparison.
DELETE " as before" because "the same usb.ids table" already states the comparison.
REPLACE "Only fbe494a has problems, the ones in the thread above." WITH "Only fbe494a has problems (see the thread above)." because the thread reference needs no further explanation.
REPLACE "Logs for all of this:" WITH "Logs:" because the preceding results establish what the logs cover.
REPLACE "Since it's fine to continue here, #65 now brings the cache back." WITH "#65 now restores the cache." because the maintainer already agreed to continue here.
REPLACE "It has your fbe494a unchanged, then the fix for the backend in the listed Port, then the fix that undoes the cache update when attach or detach fails." WITH "It starts with your fbe494a unchanged, then fixes the backend in the listed Port, then undoes the cache update if attach or detach fails." because direct verbs preserve both fixes and their order without repeating "the fix".
