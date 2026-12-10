# Smell pack: k8s-manifest

Kubernetes resources: raw manifests, rendered Helm templates, and Kustomize bases, overlays, and patches. Each smell is a `judgement` finding, written as "Possible <name>". A smell marked `(house)` has no published source.

- **Naked Pod:** a Pod that no controller manages. Source: https://kubernetes.io/blog/2025/11/25/configuration-good-practices/
- **Restated Default:** a field is set to the value that Kubernetes applies by default. Source: https://kubernetes.io/blog/2025/11/25/configuration-good-practices/
- **Missing Recommended Labels:** a resource of an application has no `app.kubernetes.io/*` labels. Source: https://kubernetes.io/docs/concepts/overview/working-with-objects/common-labels/
- **Liveness Delay For Slow Start:** a liveness probe uses a long initial delay or a high failure threshold to cover startup, where a startup probe fits. Source: https://kubernetes.io/docs/tasks/configure-pod-container/configure-liveness-readiness-startup-probes/
- **Missing Seccomp Profile:** a Pod or container has no `seccompProfile`, or uses `Unconfined`. Source: https://kubernetes.io/docs/concepts/security/pod-security-standards/
- **Capabilities Kept:** a container does not drop `ALL` capabilities, or adds one other than `NET_BIND_SERVICE`. Source: https://kubernetes.io/docs/concepts/security/pod-security-standards/
- **Unbounded Memory Volume:** an `emptyDir` with `medium: Memory` is in a Pod with no memory limit. Source: https://kubernetes.io/docs/concepts/configuration/manage-resources-containers/
- **Overlay Copies Base:** a Kustomize overlay copies resource YAML from its base instead of referring to the base. Source: https://kubernetes.io/docs/tasks/manage-kubernetes-objects/kustomization/
- **Oversized Patch:** one Kustomize patch changes many unrelated fields or resources. Source: https://kubernetes.io/docs/tasks/manage-kubernetes-objects/kustomization/
- **Broad Patch Target:** a patch `target` selects resources by a label selector alone, so it can match resources that the author did not intend. Source: https://kubernetes.io/docs/tasks/manage-kubernetes-objects/kustomization/
