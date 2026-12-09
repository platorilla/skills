---
name: get-kubeconfig-from-cmx-embedded-cluster
description: >
  Get a kubeconfig to gain temporary access to an Embedded Cluster that was
  provisioned in Replicated Compatibility Matrix (CMX). Use when you need to
  gain access.
argument-hint: "[cmx vm name | cmx vm id]"
---

# Get kubeconfig from CMX-provisioned Embedded Cluster

## Preflight

Do each check below before the work starts. Do a check that has a condition only when its condition is true. If a check fails, stop before the work starts. Give the user the check, its error text, and its fix. `/gino-skills:check` shows the state of each skill on this surface.

| Check | Pass when | Fix |
| --- | --- | --- |
| replicated | `command -v replicated` succeeds. | Run the skill in Claude Code on a machine with the Replicated CLI. |
| kubectl | `command -v kubectl` succeeds. | Run the skill in Claude Code on a machine with `kubectl`. |

The script `scripts/get-kubeconfig.sh` gets the kubeconfig of an Embedded Cluster
on a CMX VM. It also starts an SSH forwarder to the cluster API.

## Procedure

1. If the user gave no VM name or ID, run `replicated vm ls`.
   Show the name, ID, and TTL of each VM. Ask the user to choose one.

2. Run the script with the VM name or ID:

   ```bash
   scripts/get-kubeconfig.sh <cmx-vm-name-or-id>
   ```

3. If the script fails, show the first line of the error to the user. Stop.

4. Give the user the two output lines:
   - `KUBECONFIG=<path>` is the kubeconfig file.
   - `FORWARDER_PID=<pid>` is the forwarder process.

5. To close the access, run `kill <pid>`.

The script already runs `kubectl cluster-info`. Its output is the proof that
access works. You can show the kubeconfig contents to the user. CMX clusters
are short-lived.
