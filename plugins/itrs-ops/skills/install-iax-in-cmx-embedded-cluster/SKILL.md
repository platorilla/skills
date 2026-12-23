---
name: install-iax-in-cmx-embedded-cluster
description: >
  Create Replicated CMX VMs and prepare an ITRS Analytics (IAX) install in an
  Embedded Cluster. Use when the user asks to install, deploy, or set up IAX in
  CMX, or to join nodes to an IAX embedded cluster.
argument-hint: "VERSION [channel] SIZE [online|airgap]"
---

# Install IAX in a CMX Embedded Cluster

## Preflight

Do each check below before the work starts. Do a check that has a condition only when its condition is true. If a check fails, stop before the work starts. Give the user the check, its error text, and its fix. `/gino-skills:check` shows the state of each skill on this surface.

| Check | Pass when | Fix |
| --- | --- | --- |
| replicated | `command -v replicated` succeeds. | Run the skill in Claude Code on a machine with the Replicated CLI. |
| kubectl | `command -v kubectl` succeeds. | Run the skill in Claude Code on a machine with `kubectl`. |

All scripts are in `scripts/` (relative to this file). Run them with their full path.

## Inputs

| Input   | Values                                         | Default  |
| ------- | ---------------------------------------------- | -------- |
| VERSION | IAX version, or `latest`                       | Required |
| CHANNEL | `stable`, `unstable`, `prv`, `wip`, `ecv3`     | `stable` |
| SIZE    | `micro`, `small`, `smallha`, `medium`, `large` | Required |
| MODE    | `online`, `airgap`                             | `online` |

If a required input is missing, ask the user. Do not ask about inputs that have a default.

VM count for each SIZE: micro 1, small 1, smallha 3, medium 5, large 6.
The scripts set the count. Do not set it yourself.

## Steps

1. Create the VMs. MODEL is your model name, for example `Sonnet 5.5`.
   The script prints one VM id for each line. Keep the list. The first id is the controller.

   ```sh
   scripts/create-vms.sh SIZE VERSION CHANNEL "MODEL"
   ```

2. Wait until all VMs are running. The script ends with exit code 1 on a failed VM or on timeout.
   If it fails, report the message to the user and stop.

   ```sh
   scripts/wait-vms.sh ID...
   ```

3. Download and extract the bundle on the controller (first id only).

   ```sh
   scripts/run-install-script.sh ID1 CHANNEL MODE VERSION
   ```

   The script builds the download URL from CHANNEL, MODE, and VERSION:
   - VERSION `latest`: `.../CHANNEL`
   - MODE `airgap`: `.../CHANNEL?airgap=true`
   - Other VERSION: `.../CHANNEL/VERSION`
   - Other VERSION and MODE `airgap`: `.../CHANNEL/VERSION?airgap=true`

4. Expose the admin console on the controller. Keep the hostname that the command prints.

   ```sh
   scripts/expose-admin-console.sh ID1
   ```

5. Expose port 443 on the controller. Keep the hostname that the command prints.
   This is the ingress hostname.

   ```sh
   scripts/expose-ingress.sh ID1
   ```

6. Tell the user what to do next. Use the controller's VM id (ID1) in the commands.
   Do not use the VM name. VMs that are created together share one name, so the name is not unique.

   Commands for the user:

   ```sh
   ssh $(replicated vm ssh-endpoint ID1)
   sudo ./itrs-analytics install --license license.yaml
   ```

   For MODE `airgap`, add `--airgap-bundle itrs-analytics.airgap` to the install command.
   For MODE `airgap` and CHANNEL `ecv3`, add `--airgap` instead.

   Tell the user: the admin console is at the hostname from step 4. It is available when the
   install command reports that the admin console is ready.

   Tell the user: during the installation, use the ingress hostname from step 5 for the
   apps hostname and the ingestion hostname.

   - Count is 1 (micro, small): the skill ends here.
   - Count is more than 1: show the commands, then wait for the user to give the join command.
     Use the VM id, not the name, to connect to a VM.

7. The join command has this format: `sudo ./itrs-analytics join IP:30000 TOKEN`.
   Run it on every VM except the first. The first VM is the controller and already has the bundle.
   The script installs the bundle on each VM, then runs the join command.

   ```sh
   scripts/join-all.sh CHANNEL MODE VERSION "JOIN_COMMAND" ID2 ID3...
   ```

   Report the result for each VM.

## Notes

- The releases on `ecv3` use Embedded Cluster v3. For an installation without a console, or with more than one node on v3, use the `itrs-ops:ec-run-lifecycle` skill.
- To run `kubectl` commands on the cluster, use the `itrs-ops:get-kubeconfig-from-cmx-embedded-cluster` skill first to get a kubeconfig.

- VMs expire after 2 hours (`--ttl 2h`).
- The license id comes from the customer `ITRS-Engineering-<Channel>`, with the channel in title case.
  The customer of `wip` is `ITRS-Engineering-WIP`.
  Do not print the license id to the user.
- VERSION is stored as the VM tag `iaxVersion`. It is also in the download URL, unless it is `latest`.
