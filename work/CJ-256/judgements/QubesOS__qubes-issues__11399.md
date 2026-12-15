#11399 (signal-killed policy handler). Left as is.
Point is in the first two lines; reproducer is copy-pasteable; live bare-metal evidence (stock 60 s wait vs PR refused in 4 s) is visible, with the policy.Ask-stub caveat and the untested real-dialog case stated. [bug:low] + P: minor honest: only a dom0 process kill (admin, OOM killer) triggers it.
