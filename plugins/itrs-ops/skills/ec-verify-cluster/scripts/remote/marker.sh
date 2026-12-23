# shellcheck shell=bash disable=SC2154
# Runs on a controller, after env.sh. ACTION is write or read.
# Prints one line for each data store. The lines do not change while the data is intact.
N=$(kubectl get pods -A --no-headers | awk '$2 == "kafka-0" {print $1; exit}')
[ -n "$N" ] || { echo "no kafka-0 pod: IAX is not installed" >&2; exit 1; }
k() { kubectl exec -n "$N" "$@" 2>&1 </dev/null; }
pods() { kubectl get pods -n "$N" --no-headers | awk -v p="$1" '$1 ~ p {print $1}'; }
ch=$(pods '^ch(metrics|logs|traces|platform)-[0-9]+$')
brokers=$(pods '^kafka-[0-9]+$' | wc -l); [ "$brokers" -le 3 ] || brokers=3
bs=$(kubectl get svc -n "$N" --no-headers | awk '$1 == "kafka" || $1 == "kafka-bootstrap" {split($5, p, "/"); print $1 ":" p[1]; exit}')
bs=${bs:-localhost:9092}
kb() { k kafka-0 -c kafka -- sh -c "$1"; }
for p in $(pods '^pgplatform-[0-9]+$'); do
  [ "$(k "$p" -c postgres -- psql -At -c 'select pg_is_in_recovery()')" = f ] && leader=$p
done
[ -n "${leader:-}" ] || { echo "no Postgres leader" >&2; exit 1; }

if [ "$ACTION" = write ]; then
  {
    k "$leader" -c postgres -- psql -At -c 'create database ec_test'
    k "$leader" -c postgres -- psql -At -d ec_test -c 'create table marker(id int primary key, note text)' \
      -c "insert into marker select g, 'marker-'||g from generate_series(1,1000) g"
    for p in $ch; do
      k "$p" -c clickhouse -- clickhouse-client -q 'create table default.ec_test_marker (id UInt32, note String) engine=MergeTree order by id'
      k "$p" -c clickhouse -- clickhouse-client -q "insert into default.ec_test_marker select number+1, concat('marker-', toString(number+1)) from numbers(1000)"
    done
    k etcd-0 -c etcd -- etcdctl put /ec-test/marker marker
    kb "/opt/kafka/bin/kafka-topics.sh --bootstrap-server $bs --create --topic ec-test-marker --partitions 3 --replication-factor $brokers --config retention.ms=-1
seq 1 1000 | sed s/^/marker-/ | /opt/kafka/bin/kafka-console-producer.sh --bootstrap-server $bs --topic ec-test-marker"
    kubectl create configmap ec-test-marker -n "$N" --from-literal=note=marker
  } >&2
fi

echo "postgres: $(k "$leader" -c postgres -- psql -At -d ec_test -c "select count(*)||' md5 '||md5(string_agg(note, ',' order by id)) from marker")"
for p in $ch; do
  echo "$p: $(k "$p" -c clickhouse -- clickhouse-client -q "select concat(toString(count()), ' sum ', toString(sum(cityHash64(id, note)))) from default.ec_test_marker")"
done
echo "etcd: $(k etcd-0 -c etcd -- etcdctl get /ec-test/marker --print-value-only | tail -1)"
echo "kafka: $(kb "/opt/kafka/bin/kafka-get-offsets.sh --bootstrap-server $bs --topic ec-test-marker" | grep '^ec-test-marker:' | sort | tr '\n' ' ')"
echo "configmap: $(kubectl get configmap ec-test-marker -n "$N" -o jsonpath='{.data.note}' 2>&1)"
