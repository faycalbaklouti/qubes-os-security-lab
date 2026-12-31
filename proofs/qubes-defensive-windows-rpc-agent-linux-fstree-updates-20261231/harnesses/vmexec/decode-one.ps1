. "$env:QUBES_TOOLS/qubes-rpc-services/VMExec-Decode.ps1"
try {
    $s = VMExec-Decode $args[0]
    [BitConverter]::ToString([System.Text.Encoding]::UTF8.GetBytes($s)).Replace("-", "").ToLower()
} catch [DecodeError] {
    "error"
} catch {
    "crash: $($_.Exception.Message)"
}
