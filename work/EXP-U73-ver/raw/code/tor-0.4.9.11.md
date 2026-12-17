### tor@tor-<version> (shipped in whonix-gateway-18) src/core/mainloop/mainloop.c update_current_time()

```
2238  update_current_time(time_t now)
 2239  {
 2240    if (PREDICT_LIKELY(now == current_second)) {
 2241      /* We call this function a lot.  Most frequently, the current second
 2242       * will not have changed, so we just return. */
 2243      return;
 2244    }
 2245  
 2246    const time_t seconds_elapsed = current_second ? (now - current_second) : 0;
 2247  
 2248    /* Check the wall clock against the monotonic clock, so we can
 2249     * better tell idleness from clock jumps and/or other shenanigans. */
 2250    monotime_coarse_t last_updated;
 2251    memcpy(&last_updated, &current_second_last_changed, sizeof(last_updated));
 2252    monotime_coarse_get(&current_second_last_changed);
 2253  
 2254    /** How much clock jumping means that we should adjust our idea of when
 2255     * to go dormant? */
 2256  #define NUM_JUMPED_SECONDS_BEFORE_NETSTATUS_UPDATE 20
 2257  
 2258    /* Don't go dormant early or late just because we jumped in time. */
 2259    if (ABS(seconds_elapsed) >= NUM_JUMPED_SECONDS_BEFORE_NETSTATUS_UPDATE) {
 2260      if (is_participating_on_network()) {
 2261        netstatus_note_clock_jumped(seconds_elapsed);
 2262      }
 2263    }
 2264  
 2265    /** How much clock jumping do we tolerate? */
 2266  #define NUM_JUMPED_SECONDS_BEFORE_WARN 100
 2267  
 2268    /** How much idleness do we tolerate? */
 2269  #define NUM_IDLE_SECONDS_BEFORE_WARN 3600
 2270  
 2271    if (seconds_elapsed < -NUM_JUMPED_SECONDS_BEFORE_WARN) {
 2272      // moving back in time is always a bad sign.
 2273      circuit_note_clock_jumped(seconds_elapsed, false);
 2274  
 2275    } else if (seconds_elapsed >= NUM_JUMPED_SECONDS_BEFORE_WARN) {
 2276      /* Compare the monotonic clock to the result of time(). */
 2277      const int32_t monotime_msec_passed =
 2278        monotime_coarse_diff_msec32(&last_updated,
 2279                                    &current_second_last_changed);
 2280      const int monotime_sec_passed = monotime_msec_passed / 1000;
 2281      const int discrepancy = monotime_sec_passed - (int)seconds_elapsed;
 2282      /* If the monotonic clock deviates from time(NULL), we have a couple of
 2283       * possibilities.  On some systems, this means we have been suspended or
 2284       * sleeping.  Everywhere, it can mean that the wall-clock time has
 2285       * been changed -- for example, with settimeofday().
 2286       *
 2287       * On the other hand, if the monotonic time matches with the wall-clock
 2288       * time, we've probably just been idle for a while, with no events firing.
 2289       * we tolerate much more of that.
 2290       */
 2291      const bool clock_jumped = abs(discrepancy) > 2;
 2292  
 2293      if (clock_jumped || seconds_elapsed >= NUM_IDLE_SECONDS_BEFORE_WARN) {
 2294        circuit_note_clock_jumped(seconds_elapsed, ! clock_jumped);
 2295      }
 2296    } else if (seconds_elapsed > 0) {
 2297      stats_n_seconds_working += seconds_elapsed;
 2298    }
 2299  
 2300    update_approx_time(now);
 2301    current_second = now;
 2302  }
```

### tor@tor-<version> (shipped in whonix-gateway-18) src/core/or/circuitbuild.c circuit_note_clock_jumped()

```
1219  circuit_note_clock_jumped(int64_t seconds_elapsed, bool was_idle)
 1220  {
 1221    int severity = server_mode(get_options()) ? LOG_WARN : LOG_NOTICE;
 1222    if (was_idle) {
 1223      tor_log(severity, LD_GENERAL, "Tor has been idle for %"PRId64
 1224              " seconds; assuming established circuits no longer work.",
 1225              (seconds_elapsed));
 1226    } else {
 1227      tor_log(severity, LD_GENERAL,
 1228              "Your system clock just jumped %"PRId64" seconds %s; "
 1229              "assuming established circuits no longer work.",
 1230              (
 1231                   seconds_elapsed >=0 ? seconds_elapsed : -seconds_elapsed),
 1232              seconds_elapsed >=0 ? "forward" : "backward");
 1233    }
 1234    control_event_general_status(LOG_WARN, "CLOCK_JUMPED TIME=%"PRId64
 1235                                 " IDLE=%d",
 1236                                 (seconds_elapsed), was_idle?1:0);
 1237    /* so we log when it works again */
 1238    note_that_we_maybe_cant_complete_circuits();
 1239    control_event_client_status(severity, "CIRCUIT_NOT_ESTABLISHED REASON=%s",
 1240                                "CLOCK_JUMPED");
 1241    circuit_mark_all_unused_circs();
 1242    circuit_mark_all_dirty_circs_as_unusable();
 1243    if (seconds_elapsed < 0) {
 1244      /* Restart all the timers in case we jumped a long way into the past. */
 1245      reset_all_main_loop_timers();
 1246    }
 1247  }
```

### tor@tor-<version> (shipped in whonix-gateway-18) src/feature/stats/predict_ports.c any_predicted_circuits()

```
253  any_predicted_circuits(time_t now)
  254  {
  255    int predicted_circs_relevance_time;
  256    predicted_circs_relevance_time = (int)prediction_timeout;
  257  
  258    return smartlist_len(predicted_ports_list) ||
  259           predicted_internal_time + predicted_circs_relevance_time >= now;
  260  }
  261  
  262  /** Return 1 if we have no need for circuits currently, else return 0. */
  263  int
  264  rep_hist_circbuilding_dormant(time_t now)
```

### tor@tor-<version> (shipped in whonix-gateway-18) src/feature/stats/predict_ports.c rep_hist_circbuilding_dormant()

```
264  rep_hist_circbuilding_dormant(time_t now)
  265  {
  266    const or_options_t *options = get_options();
  267  
  268    if (any_predicted_circuits(now))
  269      return 0;
  270  
  271    /* see if we'll still need to build testing circuits */
  272    if (server_mode(options) &&
  273        (!router_all_orports_seem_reachable(options) ||
  274         !circuit_enough_testing_circs()))
  275      return 0;
  276  
  277    return 1;
  278  }
```

### tor@tor-<version> (shipped in whonix-gateway-18) src/feature/control/control_getinfo.c GETINFO dormant

```
106    } else if (!strcmp(question, "dormant")) {
  107      int dormant = rep_hist_circbuilding_dormant(time(NULL));
  108      *answer = tor_strdup(dormant ? "1" : "0");
```

### tor@tor-<version> (shipped in whonix-gateway-18) src/app/main/main.c SIGACTIVE

```
286      case SIGACTIVE:
  287        /* "SIGACTIVE" counts as ersatz user activity. */
  288        note_user_activity(approx_time());
  289        control_event_signal(sig);
  290        break;
```

### tor@tor-<version> (shipped in whonix-gateway-18) src/core/or/channelpadding.c channelpadding_get_circuits_available_timeout()

```
652  channelpadding_get_circuits_available_timeout(void)
  653  {
  654    const or_options_t *options = get_options();
  655    int timeout = options->CircuitsAvailableTimeout;
  656  
  657    if (!timeout) {
  658      timeout = consensus_nf_conntimeout_clients;
  659  
  660      /* If ReducedConnectionPadding is set, we want to halve the duration of
  661       * the channel idle timeout, since reducing the additional time that
  662       * a channel stays open will reduce the total overhead for making
  663       * new connections. This reduction in overhead/connection expense
  664       * is important for mobile users. The option cannot be set by relays.
  665       *
  666       * We also don't reduce any values for timeout that the user explicitly
  667       * set.
  668       */
  669      if (options->ReducedConnectionPadding) {
  670        // half the value to 15..30min by default
  671        timeout /= 2;
  672      }
  673    }
  674  
  675    // 30..60min by default
  676    timeout = timeout + crypto_rand_int(timeout);
  677  
  678    tor_assert(timeout >= 0);
  679  
  680    return timeout;
  681  }
```
