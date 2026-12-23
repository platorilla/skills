# Upgrade from v3 to v3

- One command on the first controller upgrades all hosts. The installer sends the bundle to the other hosts and upgrades them one at a time.
- Only the first controller needs the bundle from `fetch-bundle.sh`.
- An upgrade that changes only IAX took 12 minutes. An upgrade that also changes the Kubernetes version took 16 minutes. Both had three controllers in air gap.
- The web console was down for 55 to 65 seconds. The sign-in page and the Kubernetes API were not down.

## When the installer stops

| State | Next command |
| --- | --- |
| A step failed, and the installer gave an exit code | The same command with `--force`. The installer refuses the command without it. |
| The installer died, or the first controller restarted, during the `node upgrade` step | The same command without `--force`. It continues at that step. |
| The installer died in a later step, for example the infrastructure step | First the same command. The installer answers `an upgrade is already in progress` and asks for `--force`. Then the same command with `--force`. |

`upgrade.sh` makes this selection. It always tries the command without `--force` first. Nothing on the host starts the installer again after a restart, so an unattended upgrade needs a program outside the cluster that does it.
