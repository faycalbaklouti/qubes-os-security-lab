<!-- https://github.com/fwupd/fwupd/pull/11603#discussion_r4969174683; answers hughsie: is this the same as `fu_crc16(FU_CRC_KIND_B16_XMODEM)`? -->
PIP uses CRC-16/CCITT-FALSE, the same polynomial as XMODEM but starting at 0xFFFF instead of 0x0000. None of the public FuCrcKind values match, so I kept a helper.
