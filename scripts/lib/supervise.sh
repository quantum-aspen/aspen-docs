# shellcheck shell=bash
# Sourced by the scripts that start a server. `supervise <command...>` runs
# the command until it exits, and stops it, with everything it started, when
# this script gets SIGINT, SIGTERM or SIGHUP, or when the mise task that
# started it goes away. Killing `mise run` does not stop a task's children, so
# without this a stopped task would leave its server holding the port.
#
#   SUPERVISE_RESTART_ON=1 supervise <command...>
# restarts the command when it exits with that status after running for at
# least SUPERVISE_MIN_RUN_SECONDS (default 5), for a server that dies on its
# own (see scripts/zensical.sh).

supervise_child=""

# The parent, and each ancestor up to the outermost `mise` (a library's
# `mise run docs` runs aspen-docs's `mise run dev-with` inside it). With no
# mise ancestor, only the parent.
supervise_watched_pids() {
  local pid=$PPID chain=() last_mise=0 level
  for level in 1 2 3 4 5 6 7 8; do
    [[ "$pid" -gt 1 ]] || break
    chain+=("$pid")
    [[ "$(ps -o comm= -p "$pid" 2>/dev/null)" == mise ]] && last_mise=$level
    pid="$(ps -o ppid= -p "$pid" 2>/dev/null | tr -d ' ')"
    [[ -n "$pid" ]] || break
  done
  if ((last_mise > 0)); then
    printf '%s\n' "${chain[@]:0:last_mise}"
  else
    printf '%s\n' "${chain[0]}"
  fi
}

supervise_stop_child() {
  [[ -n "$supervise_child" ]] || return 0
  kill -TERM -- "-$supervise_child" 2>/dev/null || true
  for _ in 1 2 3 4 5 6 7 8 9 10; do
    kill -0 -- "-$supervise_child" 2>/dev/null || break
    sleep 0.5
  done
  kill -KILL -- "-$supervise_child" 2>/dev/null || true
  supervise_child=""
}

supervise_exit() {
  supervise_stop_child
  exit "$1"
}

supervise() {
  local watched started status pid
  mapfile -t watched < <(supervise_watched_pids)
  trap 'supervise_exit 130' INT
  trap 'supervise_exit 143' TERM
  trap 'supervise_exit 129' HUP
  while true; do
    started=$SECONDS
    # Its own process group, so stopping it reaches everything it started.
    setsid "$@" &
    supervise_child=$!
    while kill -0 "$supervise_child" 2>/dev/null; do
      for pid in "${watched[@]}"; do
        kill -0 "$pid" 2>/dev/null || {
          echo "the task that started this server is gone; stopping it" >&2
          supervise_exit 143
        }
      done
      sleep 1 &
      wait $! || true
    done
    wait "$supervise_child" && status=0 || status=$?
    supervise_child=""
    if [[ "$status" != "${SUPERVISE_RESTART_ON:-}" ]] ||
      ((SECONDS - started < ${SUPERVISE_MIN_RUN_SECONDS:-5})); then
      return "$status"
    fi
    echo "server exited with status $status; restarting it" >&2
    sleep 1
  done
}
