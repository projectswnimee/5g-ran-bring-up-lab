#!/usr/bin/env bash
set -euo pipefail
. /etc/os-release
test "$VERSION_CODENAME" = jammy

install -d /opt/ran-lab
if ! id ran-builder >/dev/null 2>&1; then
    useradd --system --no-create-home --home-dir /opt/ran-lab --shell /usr/sbin/nologin ran-builder
fi
chown ran-builder: /opt/ran-lab
cd /opt/ran-lab

runuser -u ran-builder -- bash -s <<'BUILD'
set -euo pipefail
checkout() {
    local repo=$1 tag=$2 revision=$3
    if [[ ! -d "$repo/.git" ]]; then
        git clone --depth 1 --branch "$tag" "https://github.com/srsran/$repo.git" "$repo"
    fi
    test "$(git -C "$repo" rev-parse HEAD)" = "$revision"
}

checkout srsRAN_Project release_23_10_1 374200deefd8e1b96fab7328525fd593a808a641
checkout srsRAN_4G release_23_11 eea87b1d893ae58e0b08bc381730c502024ae71f

cmake -S srsRAN_Project -B srsRAN_Project/build -G Ninja \
    -DCMAKE_BUILD_TYPE=Release -DENABLE_ZEROMQ=ON -DENABLE_UHD=OFF -DBUILD_TESTS=OFF
cmake -S srsRAN_4G -B srsRAN_4G/build -G Ninja \
    -DCMAKE_BUILD_TYPE=Release -DENABLE_ZEROMQ=ON -DENABLE_UHD=OFF \
    -DENABLE_SRSENB=OFF -DENABLE_SRSEPC=OFF
cmake --build srsRAN_Project/build --target gnb --parallel 5
cmake --build srsRAN_4G/build --target srsue srsran_rf_zmq --parallel 5
BUILD
