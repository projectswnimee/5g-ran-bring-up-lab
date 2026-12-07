#!/usr/bin/env bash
set -euo pipefail
umask 077
lab=/var/lib/ran-lab
here=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)

if [[ ${1:-} != inside ]]; then
    . /etc/os-release
    test "$VERSION_CODENAME" = jammy
    test "$(id -u)" = 0
    install -d -m 700 "$lab" "$lab/db" "$lab/logs"
    exec 9>"$lab/core.lock"
    flock -n 9 || { echo 'The lab core is already running.' >&2; exit 1; }
    for namespace in ranlab ranlab-ue; do
        if [[ ! -e "/run/netns/$namespace" ]]; then
            ip netns add "$namespace"
        fi
        ip -n "$namespace" link set lo up
    done
    python3 "$here/prepare-core.py"
    exec ip netns exec ranlab bash "$here/core.sh" inside
fi

test "$(ip netns identify "$$")" = ranlab
pids=()
cleanup() {
    if (( ${#pids[@]} )); then
        kill "${pids[@]}" 2>/dev/null || true
        wait "${pids[@]}" 2>/dev/null || true
    fi
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

if ! ip link show ogstun >/dev/null 2>&1; then
    ip tuntap add dev ogstun mode tun
fi
ip address replace 10.45.0.1/16 dev ogstun
ip link set ogstun up

mongod --dbpath "$lab/db" --bind_ip 127.0.0.1 --nounixsocket \
    --logpath "$lab/logs/mongo.log" --logappend &
pids+=("$!")
for (( attempt=0; attempt<40; attempt++ )); do
    if bash -c 'true </dev/tcp/127.0.0.1/27017' 2>/dev/null; then break; fi
    sleep 0.25
done
MONGOSH_DISABLE_TELEMETRY=1 mongosh --quiet --norc mongodb://127.0.0.1/open5gs --file /dev/stdin <<'MONGO'
const fs = require("fs");
const subscriber = JSON.parse(fs.readFileSync("/var/lib/ran-lab/subscriber.json", "utf8"));
db.subscribers.updateOne({imsi: subscriber.imsi}, {$setOnInsert: subscriber}, {upsert: true});
MONGO

for nf in nrf scp upf smf ausf udr udm pcf nssf bsf amf; do
    "open5gs-${nf}d" -c "$lab/$nf.yaml" >"$lab/logs/$nf.console" 2>&1 &
    pids+=("$!")
done

echo 'Core processes started. Use ss -lnpS in ranlab to verify the AMF listener.'
wait -n "${pids[@]}"
echo "A core process exited. See $lab/logs for details." >&2
exit 1
