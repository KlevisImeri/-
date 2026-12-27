# VPN helpers. OpenConnect runs in the background via --background and a PID file.

_ETH_VPN_PIDFILE="/run/openconnect-eth.pid"

_eth_vpn_pid() {
  local pid
  [[ -r "$_ETH_VPN_PIDFILE" ]] || return 1
  pid="$(<"$_ETH_VPN_PIDFILE")"
  [[ "$pid" =~ ^[0-9]+$ ]] || return 1
  [[ "$(cat "/proc/$pid/comm" 2>/dev/null)" == "openconnect" ]] || return 1
  printf '%s\n' "$pid"
}

# ETH student VPN
eth-up() {
  local pid pass_val otp_val
  if pid="$(_eth_vpn_pid)"; then
    echo "ETH VPN is already running (PID $pid)."
    return 0
  fi

  sudo -v || return 1
  pass_val="$(pass show uni/eth/vpn | head -n1)" || return 1
  otp_val="$(pass otp uni/eth/vpn)" || return 1

  printf '%s\n%s\n' "$pass_val" "$otp_val" | sudo openconnect \
    --background \
    --pid-file="$_ETH_VPN_PIDFILE" \
    --syslog \
    --no-external-auth \
    --useragent=AnyConnect \
    --authgroup=student-net \
    --user=imerik@student-net.ethz.ch \
    --passwd-on-stdin \
    sslvpn.ethz.ch
}

eth-down() {
  local pid
  if ! pid="$(_eth_vpn_pid)"; then
    [[ -e "$_ETH_VPN_PIDFILE" ]] && sudo rm -f "$_ETH_VPN_PIDFILE"
    echo "ETH VPN is not running."
    return 0
  fi

  sudo kill -SIGINT "$pid" || return 1
  for _ in {1..25}; do
    [[ -d "/proc/$pid" ]] || break
    sleep 0.2
  done
  [[ -e "$_ETH_VPN_PIDFILE" ]] && sudo rm -f "$_ETH_VPN_PIDFILE"
  echo "ETH VPN disconnected."
}

eth-status() {
  local pid
  if pid="$(_eth_vpn_pid)"; then
    echo "ETH VPN is UP (PID $pid)."
    return 0
  fi
  echo "ETH VPN is DOWN."
  return 1
}
