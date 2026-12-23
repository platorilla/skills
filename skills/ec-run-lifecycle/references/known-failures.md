# Known failures of `upgrade.sh`

We saw all of these on Embedded Cluster 3.25.2, in December 2026, with three controllers in air gap. We reported them to Replicated. Before you rely on a workaround with a later version, read the [release notes](https://docs.replicated.com/release-notes/rn-embedded-cluster). If a failure is gone, delete its row here and its case in `upgrade.sh`.

| Name in the output | Text in the log | Cause | Workaround |
| --- | --- | --- | --- |
| `seaweedfs-timeout` | `upgrade seaweedfs` and `context deadline exceeded` | Three masters restart one after another. Each one takes 65 to 147 seconds, and the limit for all is 5 minutes. | Wait for a healthy cluster, then `--force` |
| `role-binding` | `cannot change roleRef` | v2 and v3 give the Replicated SDK different cluster roles. Kubernetes does not change the role of a binding that exists. | Save and delete the binding that the error names, then `--force`. The chart creates it again. |
| `registry-push` | `load registry images` and `unexpected status code 5xx` | The installer restarts the storage of the registry, then pushes images before the storage answers. | Wait for a healthy cluster, then `--force` |
| `refused` | `re-run with --force` | An attempt before this one failed, or the installer died. | `--force` |
| `disk-latency` | `✗ Filesystem Write Latency`, only after `--force` | `--force` repeats the host checks while IAX uses the disk. | `--ignore-host-preflights` |
| `installer-died` | No exit code, or a code above 128 | The installer was killed, or the host restarted. | The same command, without `--force` |

`--ignore-host-preflights` hides all host checks. Thus the script adds it only when the disk latency check is the one check that failed, and only after `--force`. If you set the option yourself, tell the user.

## An unknown failure

1. Read `evidence/HOST-JOB.log` from the end. The first `Error:` line names the step.
2. Read `evidence/HOST-JOB.state.txt` for the pods, the Helm releases, and the warnings at that time.
3. Find the cause before you try again. A second attempt can remove the evidence.
4. Tell the user the step, the cause, and the evidence. If a workaround is safe and we saw it work, add a row here and a case in `upgrade.sh`.
