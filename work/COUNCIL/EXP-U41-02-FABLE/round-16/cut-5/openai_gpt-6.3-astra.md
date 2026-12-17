DELETE "The tested tree with both patches is `b4085f3dfdf8`." because the table below gives the same tree for both patches.
REPLACE "On that head their tree is" WITH "Their rebased tree is" because the preceding sentence identifies the new head.
REPLACE "For the test in one kernel: 2 vCPUs and 2 GiB. For the guest test: 2 vCPUs, 6 GiB and an emulated VT-d." WITH "Both tests used 2 vCPUs. The single-kernel test used 2 GiB, the guest test 6 GiB and an emulated VT-d." because the CPU count applies to both tests.
REPLACE "Each patch adds no line to that output:" WITH "Neither patch adds any output:" because the preceding sentence identifies the build output.
DELETE "The test scripts are in `scripts/`." because the Files table already gives their location and count.
REPLACE "the cover letter and the two patches as mailed, except that the cover letter's link to this page is still a placeholder" WITH "the cover letter and both patches as mailed, with a placeholder for the cover letter's link to this page" because the shorter wording preserves the exception.
