# Customer reply

The reader is a customer, or a support engineer who forwards the text to a customer. The reader must know what to do and what happens next.

## Shape

1. One sentence: the answer to the customer's question, or the status of the case.
2. The cause, in the terms of the customer's system: their product version, their configuration, their symptom.
3. The workaround or the fix, as numbered steps. Each step has its command or its UI action.
4. The next step: who acts and when.

## What the reader can see

Name only what the customer can see: product names, released versions, public documentation, and the customer's own hosts and configuration. Before you post, remove each internal item from the draft: Jira keys, internal hostnames, repository links, internal tool names, and colleagues' names.

## Example

```markdown
The collector restarts because the 2.19.0 default memory limit is too low for 500 or more monitored hosts. A fix is in 2.19.1.

Until you upgrade, raise the limit:

1. In your `values.yaml`, set `collector.resources.limits.memory: 2Gi`.
2. Run `helm upgrade monitoring example/monitoring -f values.yaml`.
3. Check that `kubectl get pods -l app=collector` shows no restarts after 30 minutes.

We release 2.19.1 on 10 December. We will update this case on that day.
```

## Checklist

- The first sentence answers the question or gives the status.
- Each step is one that the customer can do.
- The next step names who acts and when.
- The draft has no internal item.
- The body has no attribution line.
