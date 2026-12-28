# Harness results, compact

### staging

| scenario | base | A | B | A+B | B draft |
|---|---|---|---|---|---|
| `qmp-once-after-eof` | FAIL | PASS | FAIL | PASS | FAIL |
| `qmp-multi-command-reuse` | PASS | PASS | PASS | PASS | PASS |
| `qmp-error-while-pending` | PASS | PASS | PASS | PASS | PASS |
| `qmp-error-reply-then-garbage` | FAIL | PASS | FAIL | PASS | FAIL |
| `pci-add-device-add-error-then-eof` | FAIL | PASS | FAIL | PASS | FAIL |
| `pci-add-device-add-error-then-eof-eof1500` | FAIL | PASS | FAIL | PASS | FAIL |
| `pci-add-device-add-error-then-eof-empty-stub` | FAIL | PASS | FAIL | PASS | FAIL |
| `pci-add-device-add-eof-and-fail` | FAIL | FAIL | FAIL | PASS | FAIL |
| `pci-add-device-add-eof-and-fail-empty-stub` | FAIL | FAIL | FAIL | PASS | FAIL |
| `stubdom-leak-guest-stage-fails` | FAIL | FAIL | PASS | PASS | PASS |
| `stubdom-leak-guest-stage-fails-empty-stub` | FAIL | FAIL | PASS | PASS | PASS |
| `stubdom-leak-multifunction-guest-stage-fails` | FAIL | FAIL | PASS | PASS | FAIL |
| `stubdom-leak-multifunction-guest-stage-fails-empty-stub` | FAIL | FAIL | PASS | PASS | FAIL |
| `stubdom-leak-wait-timeout` | FAIL | FAIL | PASS | PASS | PASS |
| `stubdom-leak-wait-timeout-empty-stub` | FAIL | FAIL | PASS | PASS | PASS |
| `stubdom-add-success-regression` | PASS | PASS | PASS | PASS | PASS |
| `stubdom-add-success-regression-empty-stub` | PASS | PASS | PASS | PASS | PASS |
| `stubdom-add-success-multifunction-regression` | PASS | PASS | PASS | PASS | PASS |
| `stubdom-add-success-multifunction-regression-empty-stub` | PASS | PASS | PASS | PASS | PASS |
| `stubdom-early-failure-untouched` | PASS | PASS | PASS | PASS | PASS |
| `stubdom-early-failure-untouched-empty-stub` | PASS | PASS | PASS | PASS | PASS |
| `stubdom-guest-assign-fails` | FAIL | FAIL | PASS | PASS | PASS |
| `stubdom-guest-assign-fails-empty-stub` | FAIL | FAIL | PASS | PASS | PASS |

### qubes

| scenario | base | A | B | A+B | B draft |
|---|---|---|---|---|---|
| `qmp-once-after-eof` | FAIL | PASS | FAIL | PASS | FAIL |
| `qmp-multi-command-reuse` | PASS | PASS | PASS | PASS | PASS |
| `qmp-error-while-pending` | PASS | PASS | PASS | PASS | PASS |
| `qmp-error-reply-then-garbage` | FAIL | PASS | FAIL | PASS | FAIL |
| `pci-add-device-add-error-then-eof` | FAIL | PASS | FAIL | PASS | FAIL |
| `pci-add-device-add-error-then-eof-eof1500` | FAIL | PASS | FAIL | PASS | FAIL |
| `pci-add-device-add-error-then-eof-empty-stub` | FAIL | PASS | FAIL | PASS | FAIL |
| `pci-add-device-add-eof-and-fail` | FAIL | FAIL | FAIL | PASS | FAIL |
| `pci-add-device-add-eof-and-fail-empty-stub` | FAIL | FAIL | FAIL | PASS | FAIL |
| `stubdom-leak-guest-stage-fails` | FAIL | FAIL | PASS | PASS | PASS |
| `stubdom-leak-guest-stage-fails-empty-stub` | FAIL | FAIL | PASS | PASS | PASS |
| `stubdom-leak-multifunction-guest-stage-fails` | FAIL | FAIL | PASS | PASS | FAIL |
| `stubdom-leak-multifunction-guest-stage-fails-empty-stub` | FAIL | FAIL | PASS | PASS | FAIL |
| `stubdom-leak-wait-timeout` | FAIL | FAIL | PASS | PASS | PASS |
| `stubdom-leak-wait-timeout-empty-stub` | FAIL | FAIL | PASS | PASS | PASS |
| `stubdom-add-success-regression` | PASS | PASS | PASS | PASS | PASS |
| `stubdom-add-success-regression-empty-stub` | PASS | PASS | PASS | PASS | PASS |
| `stubdom-add-success-multifunction-regression` | PASS | PASS | PASS | PASS | PASS |
| `stubdom-add-success-multifunction-regression-empty-stub` | PASS | PASS | PASS | PASS | PASS |
| `stubdom-early-failure-untouched` | PASS | PASS | PASS | PASS | PASS |
| `stubdom-early-failure-untouched-empty-stub` | PASS | PASS | PASS | PASS | PASS |
| `stubdom-guest-assign-fails` | FAIL | FAIL | PASS | PASS | PASS |
| `stubdom-guest-assign-fails-empty-stub` | FAIL | FAIL | PASS | PASS | PASS |