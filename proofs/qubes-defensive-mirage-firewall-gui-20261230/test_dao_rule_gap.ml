(* Test for Dao.read_rules with gaps in the numbered QubesDB rules.
   Run it with run_test_dao_rule_gap.sh, which builds it with a stand-in for
   mirage-qubes and the unmodified dao.ml of the tree under test. *)

module Q = Pf_qubes.Parse_qubes

let failures = ref 0

let check name cond =
  if cond then Printf.printf "[PASS] %s\n" name
  else (
    incr failures;
    Printf.printf "[FAIL] %s\n" name)

let db bindings =
  List.fold_left
    (fun m (k, v) -> Qubes.DB.KeyMap.add k v m)
    Qubes.DB.KeyMap.empty bindings

let key ip n = Printf.sprintf "/qubes-firewall/%s/%04d" ip n
let numbers rules = List.map (fun r -> r.Q.number) rules
let client = Ipaddr.V4.of_string_exn "10.137.0.20"
let other = Ipaddr.V4.of_string_exn "10.137.0.2"
let ip = "10.137.0.20"

let () =
  let policy = ("/qubes-firewall/" ^ ip ^ "/policy", "drop") in
  let rules =
    Dao.read_rules
      (db
         [
           policy;
           (key ip 0, "action=accept proto=tcp dstports=22-22");
           (key ip 1, "action=accept proto=udp dstports=53-53");
           (key ip 2, "action=drop");
         ])
      client
  in
  check "no gap: rules 0 1 2 are read" (numbers rules = [ 0; 1; 2 ]);
  let rules =
    Dao.read_rules (db [ policy; (key ip 1, "action=accept") ]) client
  in
  check "gap at 0000: rule 1 is kept, not replaced by deny-all"
    (numbers rules = [ 1 ]
    && List.for_all (fun r -> r.Q.action = Q.Accept) rules);
  let rules =
    Dao.read_rules
      (db
         [
           policy;
           (key ip 0, "action=drop dst4=192.0.2.0/24");
           (key ip 2, "action=accept");
         ])
      client
  in
  check "gap at 0001: rules 0 and 2 are read in order" (numbers rules = [ 0; 2 ]);
  let rules =
    Dao.read_rules
      (db
         [
           policy;
           ("/qubes-firewall/10.137.0.2/policy", "drop");
           ("/qubes-firewall/10.137.0.2/0000", "action=drop");
           (key ip 0, "action=accept");
           (key ip 3, "action=accept proto=icmp");
         ])
      other
  in
  check "rules of 10.137.0.20 are not read for 10.137.0.2"
    (numbers rules = [ 0 ]
    && List.for_all (fun r -> r.Q.action = Q.Drop) rules);
  let rules =
    Dao.read_rules
      (db [ policy; (key ip 0, "action=accept"); (key ip 1, "not a rule") ])
      client
  in
  check "a rule that does not parse still gives a single deny-all"
    (match rules with [ { Q.action = Q.Drop; dst = `any; _ } ] -> true | _ -> false);
  check "no rules gives no rules" (Dao.read_rules (db [ policy ]) client = []);
  if !failures > 0 then (
    Printf.printf "%d check(s) failed\n" !failures;
    exit 1)
  else print_endline "all checks passed"
