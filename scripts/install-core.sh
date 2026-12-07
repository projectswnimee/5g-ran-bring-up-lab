#!/usr/bin/env bash
set -euo pipefail
. /etc/os-release
test "$VERSION_CODENAME" = jammy
export DEBIAN_FRONTEND=noninteractive

curl -fsSL https://pgp.mongodb.com/server-8.0.asc |
    gpg --batch --yes --dearmor -o /usr/share/keyrings/mongodb-server-8.0.gpg
printf '%s\n' 'deb [arch=amd64 signed-by=/usr/share/keyrings/mongodb-server-8.0.gpg] https://repo.mongodb.org/apt/ubuntu jammy/mongodb-org/8.0 multiverse' > /etc/apt/sources.list.d/mongodb-org-8.0.list
add-apt-repository --yes --no-update ppa:open5gs/latest
apt-get update

version=2.8.0~jammy5
nf_packages=()
service_units=(mongod.service)
for nf in amf ausf bsf nrf nssf pcf scp smf udm udr upf; do
    nf_packages+=("open5gs-$nf=$version")
    service_units+=("open5gs-${nf}d.service")
done
# The lab starts these services explicitly inside its private network namespace.
systemctl mask "${service_units[@]}"
apt-get install -y --no-install-recommends mongodb-org-server=8.0.38 \
    mongodb-mongosh=2.14.3 "open5gs-common=$version" "${nf_packages[@]}"
