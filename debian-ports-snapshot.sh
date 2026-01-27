#!/usr/bin/env bash
#

set -e

rm -f /etc/apt/sources.list.d/*
cat << EOF | tee /etc/apt/sources.list.d/debian-ports.list
deb http://snapshot.debian.org/archive/debian-ports/20250801T013810Z/ sid main
EOF
( echo 'quiet "true";'; \
  echo 'APT::Get::Assume-Yes "true";'; \
  echo 'APT::Install-Recommends "false";'; \
  echo 'Acquire::Check-Valid-Until "false";'; \
  echo 'Acquire::Retries "5";'; \
) > /etc/apt/apt.conf.d/99snapshot-repos
