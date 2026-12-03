# Filed ticket

The reader is on another team (IT, a vendor, a platform team) and knows nothing about your work. The reader must act without a question back to you.

## Shape

1. One sentence: the effect on you, and what you need.
2. `Environment`: product, version, and the instance, cluster, or device ID.
3. `Evidence`: the exact error text in code font, with the time it occurred. A reference to the support bundle or log that the reader can open.
4. `Tried`: what you did, and what you ruled out.
5. `Ask`: one specific request. Give the urgency and the reason for it.

## Example

````markdown
The VPN disconnects every 10 minutes on my laptop, so I cannot keep a session open to the build servers. Please check the VPN profile for my device.

Environment:
- GlobalProtect 6.2.1 on macOS 27.2
- Device: MBP-0421

Evidence:
- Each disconnect, most recent at 09:42 UTC on 2026-12-03, shows:

  ```text
  Gateway disconnected: idle timeout (code 2041)
  ```

Tried:
- Reinstalled the client. The disconnects continue.
- On a different network the disconnects continue, so the home network is not the cause.

Ask: Extend the idle timeout or fix the profile for MBP-0421. Urgency: high, because the release on 2026-12-05 needs a stable session.
````

## Checklist

- The first sentence has the effect and the request.
- The reader can find your instance or device from the environment.
- The ask is one request that the reader can do.
