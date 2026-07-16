#!/bin/bash
set -euo pipefail

dnf install -y nodejs npm awscli

mkdir -p /opt/${service_name}/releases
mkdir -p /var/log/${service_name}

cat > /etc/systemd/system/${service_name}.service <<'UNIT'
${unit_file_contents}
UNIT

systemctl daemon-reload
systemctl enable ${service_name}
