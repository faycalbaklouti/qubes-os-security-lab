Title: Refactoring binary layout
URL: https://github.com/TrenchBoot/landing-zone/issues/32

## Description
When the LZ was first created a rough layout of the binary was devised. As the code has evolved the layout has languished a bit and it needs to be revisited. An approach needs to be devised and implemented that ensures only static/predictable information is in the region measured by SKINIT instruction while providing a means for the bootloader to communicate setup details to the LZ.

## Tasks

- [ ] Establish a detailed layout and boot protocol
- [ ] Update LZ with the new layout and protocol
- [ ] Update GRUB implementation
