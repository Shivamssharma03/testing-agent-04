#!/bin/bash
# Deploy script executed on the EC2 instance via `aws ssm send-command`
# (see .github/workflows/deploy.yml). Requires ARTIFACT_BUCKET and
# ARTIFACT_KEY to be exported in the environment before this script runs.
# The systemd unit itself is installed once at instance launch time via the
# launch template user-data (see infra/terraform/templates/user_data.sh.tpl),
# which embeds devops-agent-test.service from this same directory.
set -euo pipefail

SERVICE_NAME="devops-agent-test"
APP_DIR="/opt/${SERVICE_NAME}"
RELEASE_DIR="${APP_DIR}/releases/$(date +%Y%m%d%H%M%S)"
TARBALL="/tmp/${SERVICE_NAME}-deploy.tar.gz"

: "${ARTIFACT_BUCKET:?ARTIFACT_BUCKET must be set}"
: "${ARTIFACT_KEY:?ARTIFACT_KEY must be set}"

mkdir -p "${RELEASE_DIR}"
aws s3 cp "s3://${ARTIFACT_BUCKET}/${ARTIFACT_KEY}" "${TARBALL}"
tar -xzf "${TARBALL}" -C "${RELEASE_DIR}"

systemctl stop "${SERVICE_NAME}" || true
ln -sfn "${RELEASE_DIR}" "${APP_DIR}/current"
systemctl start "${SERVICE_NAME}"
systemctl is-active --quiet "${SERVICE_NAME}"

rm -f "${TARBALL}"

# Keep only the 5 most recent releases on disk.
cd "${APP_DIR}/releases"
ls -1t | tail -n +6 | xargs -r rm -rf
