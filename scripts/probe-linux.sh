#!/usr/bin/env bash
set -euo pipefail
ip netns add ranlab-probe
trap 'ip netns del ranlab-probe' EXIT
ip -n ranlab-probe link set lo up
ip netns exec ranlab-probe ip tuntap add dev lab-test-tun mode tun
ip -n ranlab-probe -brief link show dev lab-test-tun
ip netns exec ranlab-probe python3 - <<'PY'
import socket
with socket.socket(socket.AF_INET, socket.SOCK_STREAM, socket.IPPROTO_SCTP) as listener:
    listener.bind(("127.0.0.1", 0))
    listener.listen(1)
    print("SCTP loopback listen OK")
PY
