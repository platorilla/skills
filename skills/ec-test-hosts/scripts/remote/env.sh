# shellcheck shell=bash
# Runs on a host. Finds the cluster data folder and sets kubectl and helm for it.
# v2 and converted clusters use /var/lib/embedded-cluster. Fresh v3 clusters use /var/lib/itrs-analytics.
# The file data-dir in the work folder names a custom folder. v3 adds the application name to it.
custom=$(cat "$W/data-dir" 2>/dev/null)
DATA=''
for d in ${custom:+"$custom" "$custom/itrs-analytics"} /var/lib/embedded-cluster /var/lib/itrs-analytics; do
  if [ -f "$d/k0s/pki/admin.conf" ]; then DATA=$d; break; fi
done
[ -n "$DATA" ] || { echo "no cluster data folder on this host" >&2; exit 8; }
export DATA KUBECONFIG=$DATA/k0s/pki/admin.conf PATH=$DATA/bin:/usr/local/bin:$PATH
