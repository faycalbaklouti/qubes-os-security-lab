param([int]$w = 800, [int]$h = 600)
# Change the Windows desktop resolution from inside Windows (Display settings does the same call), like a user would.
Add-Type @"
using System;
using System.Runtime.InteropServices;
public class L7bRes {
  [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)]
  public struct DEVMODE {
    [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 32)] public string dmDeviceName;
    public short dmSpecVersion, dmDriverVersion, dmSize, dmDriverExtra; public int dmFields;
    public int dmPositionX, dmPositionY, dmDisplayOrientation, dmDisplayFixedOutput;
    public short dmColor, dmDuplex, dmYResolution, dmTTOption, dmCollate;
    [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 32)] public string dmFormName;
    public short dmLogPixels; public int dmBitsPerPel, dmPelsWidth, dmPelsHeight, dmDisplayFlags, dmDisplayFrequency;
    public int dmICMMethod, dmICMIntent, dmMediaType, dmDitherType, dmReserved1, dmReserved2, dmPanningWidth, dmPanningHeight;
  }
  [DllImport("user32.dll", CharSet = CharSet.Unicode)] public static extern bool EnumDisplaySettings(string dev, int mode, ref DEVMODE dm);
  [DllImport("user32.dll", CharSet = CharSet.Unicode)] public static extern int ChangeDisplaySettings(ref DEVMODE dm, int flags);
}
"@
$dm = New-Object L7bRes+DEVMODE
$dm.dmSize = [System.Runtime.InteropServices.Marshal]::SizeOf($dm)
[void][L7bRes]::EnumDisplaySettings($null, -1, [ref]$dm)
"current mode: $($dm.dmPelsWidth)x$($dm.dmPelsHeight)"
$dm.dmPelsWidth = $w; $dm.dmPelsHeight = $h; $dm.dmFields = 0x80000 -bor 0x100000
$r = [L7bRes]::ChangeDisplaySettings([ref]$dm, 0)
"ChangeDisplaySettings(${w}x${h}) returned $r (0 = DISP_CHANGE_SUCCESSFUL)"
Start-Sleep 5
[void][L7bRes]::EnumDisplaySettings($null, -1, [ref]$dm)
"mode now: $($dm.dmPelsWidth)x$($dm.dmPelsHeight)"
