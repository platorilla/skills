# Smell pack: opentofu

An add-on to `hcl-iac` for features that only OpenTofu has. Each smell is a `judgement` finding, written as "Possible <name>". A smell marked `(house)` has no published source.

When `foo.tf` and `foo.tofu` are in the same directory, OpenTofu loads only `foo.tofu`. A module that supports both tools uses this on purpose. Source: https://opentofu.org/docs/language/files/

- **Edit Shadowed By Tofu Twin:** the change edits `foo.tf` but not `foo.tofu` in the same directory, so OpenTofu ignores the edit. Source: https://opentofu.org/docs/language/files/
- **Drifting Tofu Twin:** `foo.tofu` differs from `foo.tf` in more than the OpenTofu-only feature, so the two tools build different infrastructure. Source: https://opentofu.org/docs/language/files/
- **Encryption Change Without Fallback:** a state encryption method or key changes with no `fallback` block, so OpenTofu cannot read the existing state. Source: https://opentofu.org/docs/language/state/encryption/
- **Unenforced Encryption:** state or plan encryption is configured without `enforced`, so OpenTofu can still write unencrypted data when the key is missing. Source: https://opentofu.org/docs/language/state/encryption/
- **Hidden Module Source:** a module `source` or `version` comes from a variable or a local, so the diff does not show which code the module loads. Source: https://opentofu.org/docs/language/modules/sources/
- **Volatile Provider Keys:** a `provider` block with `for_each` iterates over keys that can change, so a key change removes a provider instance that resources still use. (house)
- **Literal Encryption Key:** an encryption passphrase or key is a literal in the configuration. (house)
