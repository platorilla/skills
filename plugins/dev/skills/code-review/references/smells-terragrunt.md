# Smell pack: terragrunt

Terragrunt configuration: `terragrunt.hcl` (units), `root.hcl`, and `terragrunt.stack.hcl`. The `.tf` modules that units call get the `hcl-iac` pack. Each smell is a `judgement` finding, written as "Possible <name>". A smell marked `(house)` has no published source.

- **Unpinned Module Source:** a unit's `terraform` `source` has no immutable version `ref`. Source: https://docs.terragrunt.com/features/units/
- **Unscoped Mock Outputs:** a `dependency` block sets `mock_outputs` without `mock_outputs_allowed_terraform_commands`, so mocks can reach `apply`. Source: https://docs.terragrunt.com/reference/hcl/blocks/dependency/
- **Mocks Shadowing Real Outputs:** a `dependency` keeps `mock_outputs` after the dependency has real outputs, and `mock_outputs_merge_strategy_with_state` does not match the intent. Source: https://docs.terragrunt.com/reference/hcl/blocks/dependency/
- **Static Include For Varying Values:** a unit uses `include` for values that differ by context, and `include` merges them statically. Source: https://docs.terragrunt.com/features/units/includes/
- **Environment In Unit Inputs:** a unit's `inputs` holds environment-specific values that a shared included file can supply. Source: https://docs.terragrunt.com/features/keep-your-terragrunt-architecture-dry/
- **Per-Unit Remote State:** a unit declares its own `remote_state` block instead of including one shared block. Source: https://docs.terragrunt.com/reference/hcl/blocks/remote_state/
- **Copied Units:** the change adds near-identical unit directories that differ only in values, where a stack fits. Source: https://docs.terragrunt.com/features/stacks/
- **Blind Generate Overwrite:** a `generate` block uses `if_exists = "overwrite"`, so it can replace a file that Terragrunt did not generate. Source: https://docs.terragrunt.com/reference/hcl/blocks/generate/
- **Cache-Relative Path:** a unit reads a file or sets a path relative to the working directory instead of `get_terragrunt_dir()`, and Terragrunt runs the module in a cache directory. Source: https://docs.terragrunt.com/features/units/
- **Bare Parent Lookup:** a config calls `find_in_parent_folders()` with no file name, so it looks for a root `terragrunt.hcl`, not `root.hcl`. Source: https://docs.terragrunt.com/migrate/migrating-from-root-terragrunt-hcl/
- **Oversized Unit:** one unit owns many unrelated resources, so a change to it does not stay in a limited subset of the infrastructure. Source: https://docs.terragrunt.com/features/units/
