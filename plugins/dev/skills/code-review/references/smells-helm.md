# Smell pack: helm

Chart-level design: `Chart.yaml`, `values*.yaml`, and `templates/`. The rendered resources in `templates/*.yaml` also get the `k8s-manifest` pack. Each smell is a `judgement` finding, written as "Possible <name>". A smell marked `(house)` has no published source.

- **Deep Values:** `values.yaml` nests keys deeper than the chart needs. Source: https://helm.sh/docs/chart_best_practices/values/
- **Undocumented Value:** a new key in `values.yaml` has no comment that says what it does. Source: https://helm.sh/docs/chart_best_practices/values/
- **Non-camelCase Value:** a values key uses snake_case or kebab-case. Source: https://helm.sh/docs/chart_best_practices/values/
- **Exact Dependency Pin:** a `Chart.yaml` dependency pins one exact version where a range fits. Source: https://helm.sh/docs/chart_best_practices/dependencies/
- **Unconditional Optional Dependency:** an optional dependency has no `condition` or `tags`. Source: https://helm.sh/docs/chart_best_practices/dependencies/
- **Label For Non-Query Data:** a label holds metadata that no selector or query uses. Source: https://helm.sh/docs/chart_best_practices/labels/
- **Unnamespaced Template Name:** a `define` name has no chart-specific prefix, so it can collide with a subchart. Source: https://helm.sh/docs/chart_best_practices/templates/
- **Default ServiceAccount Fallback:** `serviceAccount.create` can be false with no `name`, so the workload runs as the namespace default ServiceAccount. Source: https://helm.sh/docs/chart_best_practices/rbac/
- **Selectorless Pod Template:** a workload template has no explicit selector. Source: https://helm.sh/docs/chart_best_practices/pods/
- **Environment In Default Values:** `values.yaml` defaults hold values for one environment, such as hostnames or account IDs. (house)
