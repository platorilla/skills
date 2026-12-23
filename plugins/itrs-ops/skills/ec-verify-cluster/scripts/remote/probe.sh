#!/bin/bash
# Runs on each host as a service. Usage: probe.sh OUTPUT_FILE WEB_HOST NODE_IP...
# Every 2 seconds, asks the web console, the sign-in page, and the Kubernetes API through each node.
out=$1 web=$2; shift 2
code() { curl -sk -o /dev/null -m 3 -w '%{http_code}' "$@" 2>/dev/null; }
while :; do
  for ip in "$@"; do
    (
      w=$(code --resolve "$web:443:$ip" "https://$web/")
      a=$(code --resolve "$web:443:$ip" "https://$web/auth/realms/master")
      k=$(code "https://$ip:6443/livez")
      echo "$(date +%s),$ip,$w,$a,$k" >>"$out"
    ) &
  done
  sleep 2
done
