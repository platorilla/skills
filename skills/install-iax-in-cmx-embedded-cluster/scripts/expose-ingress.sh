#!/usr/bin/env bash
# Expose port 443 on the first VM. Print the reported hostname.
# Usage: expose-ingress.sh VM_ID
set -euo pipefail
replicated vm port expose "${1:?vm id}" --port 443 --protocol https
