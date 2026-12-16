Title: TPM event log support
URL: https://github.com/TrenchBoot/landing-zone/issues/35

## Description

To enable remote attestation, there needs to be a record of the measurements taken during the launch. This means that as the first software component ran after SKINIT it must initialize the event log and populate with events for any and all measurements it makes during launch.
