# Smell pack: hcl-iac

Terraform and OpenTofu configuration: `*.tf`, `*.tofu`, `*.tfvars`. Each smell is a `judgement` finding, written as "Possible <name>". A smell marked `(house)` has no published source.

- **Count Over Distinct Instances:** a resource or module uses `count` where the instances differ in more than an index, so a change to the list shifts the address of each later instance. Source: https://developer.hashicorp.com/terraform/language/style
- **Gratuitous Meta-Argument:** `count` or `for_each` makes one block create instances that are not nearly identical, and the reader must trace each instance to see what exists. Source: https://developer.hashicorp.com/terraform/language/style
- **Undocumented Interface:** a new variable or output has no description, or a description that does not say its purpose. Source: https://developer.hashicorp.com/terraform/language/style, https://developer.hashicorp.com/terraform/language/modules/develop/structure
- **Secret In State:** a sensitive value goes through a variable or a resource argument, and the change does not show how that value stays out of plain-text state. Source: https://developer.hashicorp.com/terraform/language/style
- **Provider In Child Module:** a module that other modules call declares its own `provider` block. Source: https://developer.hashicorp.com/terraform/language/modules/develop/providers
- **Relative Source In Example:** an example calls its module by a relative path, so it does not use the address that an external caller uses. Source: https://developer.hashicorp.com/terraform/language/modules/develop/structure
- **Accidental Public Module:** a nested module under `modules/` gets a `README.md`, which marks it as usable by external callers. Source: https://developer.hashicorp.com/terraform/language/modules/develop/structure
- **Type In Resource Name:** a resource name repeats its resource type, which the address already carries. Source: https://developer.hashicorp.com/terraform/language/style
- **Rename Without Move:** a resource or module address changes with no `moved` block, so the plan destroys the old object and creates a new one. (house)
- **Environment Baked Into Module:** a reusable module contains a value for one environment, such as an account ID, a region, or a CIDR, instead of an input. (house)
