#!/usr/bin/env bash
set -euo pipefail
. /etc/os-release
test "$VERSION_CODENAME" = jammy
apt-get update
apt-get install -y --no-install-recommends \
    build-essential cmake ninja-build git ca-certificates curl gnupg pkg-config \
    libfftw3-dev libmbedtls-dev libsctp-dev libyaml-cpp-dev libgtest-dev libzmq3-dev \
    libboost-program-options-dev libconfig++-dev iproute2 python3 python3-yaml \
    tcpdump software-properties-common
