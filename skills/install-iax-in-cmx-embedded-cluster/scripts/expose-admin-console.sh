#!/usr/bin/env bash
# Expose port 30000 on the first VM. Print the reported hostname.
# Usage: expose-admin-console.sh VM_ID
set -euo pipefail
replicated vm port expose "${1:?vm id}" --port 30000 --protocol https
