#!/usr/bin/env bash
# Create the VMs for one IAX install. Print the new VM ids, one per line.
# Usage: create-vms.sh SIZE VERSION CHANNEL "MODEL"
# Example: create-vms.sh smallha 1.2.3 stable "Sonnet 5.5"
set -euo pipefail

size=${1:?size}; version=${2:?version}; channel=${3:?channel}; model=${4:?model}

case $size in
  micro|small) count=1 ;;
  smallha)     count=3 ;;
  medium)      count=5 ;;
  large)       count=6 ;;
  *) echo "Unknown size: $size" >&2; exit 2 ;;
esac

before=$(replicated vm ls -o json | jq -r '.[].id' | sort)

replicated vm create --distribution ubuntu --version 22.04 --count "$count" \
  --instance-type r1.2xlarge --disk 250 --ttl 2h \
  --tag "createdBy=Claude $model" \
  --tag "iaxVersion=$version" --tag "iaxChannel=$channel" --tag "iaxSize=$size" >&2

after=$(replicated vm ls -o json | jq -r '.[].id' | sort)
comm -13 <(echo "$before") <(echo "$after")
