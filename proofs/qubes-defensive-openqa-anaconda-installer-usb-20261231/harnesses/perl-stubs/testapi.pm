package testapi;
use Exporter "import";
our @EXPORT = qw(become_root get_var check_var assert_script_run script_run assert_screen type_string x11_start_program record_info send_key wait_still_screen script_output upload_logs diag save_screenshot enter_cmd);
sub become_root {} sub get_var {} sub check_var {} sub assert_script_run {} sub script_run {} sub assert_screen {} sub type_string {} sub x11_start_program {} sub record_info {} sub send_key {} sub wait_still_screen {} sub script_output {} sub upload_logs {} sub diag {} sub save_screenshot {} sub enter_cmd {}
1;
