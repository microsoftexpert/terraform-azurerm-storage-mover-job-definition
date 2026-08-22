# SCOPE — terraform-azurerm-storage-mover-job-definition

## Design intent

Defines **what a storage mover actually copies** — a source endpoint, a target endpoint, a copy mode and
optionally an agent — as the keystone `azurerm_storage_mover_job_definition` named `this`. This is the
record every other resource in the family exists to support, and the last of the six to be authored.

The module exists to state three things. **`copy_mode` is required, updatable, and one of its two values
deletes**: `Mirror` makes the target match the source, so changing `Additive` to `Mirror` is a one-word
in-place edit after which the next run starts removing files. **The endpoints and the agent are referenced
by NAME**, checked for non-emptiness and nothing else — no existence check, no direction check, no
same-mover check. And **three arguments update in place** — more than any sibling, where only `description`
does — so re-pointing a job at a different endpoint replaces it while re-assigning the agent does not.

## In scope

- `azurerm_storage_mover_job_definition` — keystone `this` (single).

## Out of scope / consumed by id

- The **project**, consumed by Resource ID, owned by `terraform-azurerm-storage-mover-project`. 🔴 Note this
  is the **project**, not the mover — the only child in the family with that parent.
- The **source endpoint**, consumed **by name**, owned by
  `terraform-azurerm-storage-mover-source-endpoint`.
- The **target endpoint**, consumed **by name**, owned by
  `terraform-azurerm-storage-mover-target-endpoint`.
- The **agent**, consumed **by name**, owned by `terraform-azurerm-storage-mover-agent`.
- 🔴 **The run itself.** There is no schedule, trigger or run argument on this resource. Creating a job
  definition starts no copy, and what starts one is outside Terraform's reach entirely.
- 🔴 **The data at either end.** Nothing here reads the source, writes the target, or verifies that either
  endpoint points anywhere real.

## Consumes

| Input | Type | Source module |
|---|---|---|
| `storage_mover_project_id` | `string` | `terraform-azurerm-storage-mover-project` output `id` |
| `source_name` | `string` | `terraform-azurerm-storage-mover-source-endpoint` output `name` |
| `target_name` | `string` | `terraform-azurerm-storage-mover-target-endpoint` output `name` |
| `agent_name` | `string` | `terraform-azurerm-storage-mover-agent` output `name` |

> 🔴 **One ID and three names.** Passing an `id` where a `name` belongs type-checks as a string and fails at
> apply; passing the mover's ID where the project's belongs does the same.

## 🔑 Required Azure RBAC Roles / Permissions

Least-privilege, at the smallest scope that works:

- **`Contributor` on the storage mover**, or a custom role granting write and delete on
  `Microsoft.StorageMover/storageMovers/projects/jobDefinitions`. These are ARM management-plane calls.
- ⚠️ **No permission on the source or target is involved.** The copy is performed by the **agent**, under
  the agent's own identity, and that access is granted elsewhere. Creating this record grants nothing.
- 🔴 **Whoever can update this resource can turn `Additive` into `Mirror`** — that is, can convert a
  non-destructive job into one that deletes at the target — with an in-place edit and no replacement in the
  plan. Treat write access here as data-deletion authority.

> 🔓 **This module handles no credential** and emits none.

## Azure Prerequisites

- An existing **storage mover** and, inside it, a **project**.
- A **source endpoint** and a **target endpoint** on that mover, and — to run — a registered **agent**.
- The **`Microsoft.StorageMover` resource provider registered** on the subscription.
- The caller configures the `provider "azurerm" { features {} }` block, authentication, and the
  subscription.

## Emits

| Output | Description | Consumed by |
|---|---|---|
| `id` | Resource ID of the job definition | review |
| `name` | The job definition's name | review |
| `storage_mover_project_id` | The parent **project**, as configured | review |
| `project_name` | Parsed from the project ID | review |
| `storage_mover_id` | **Computed** — the grandparent mover, the scope the names resolve in | review |
| `storage_mover_name` | Parsed from the project ID | review |
| `resource_group_name` | Parsed from the project ID | review |
| `subscription_id` | Parsed from the project ID | review |
| `source_name` | The source endpoint, by name | review |
| `target_name` | The target endpoint, by name | review |
| `copy_mode` | `Additive` or `Mirror` | **security review** |
| `source_sub_path` | Scope within the source, or null | review |
| `target_sub_path` | Scope within the target, or null | review |
| `agent_name` | The assigned agent, or null | review |
| `description` | Free text, or null | review |
| `copy_mode_is_mirror` | **Computed** | **security review** |
| `mirror_mode_deletes_at_the_target` | Constant true | **security review** |
| `copy_mode_updates_in_place` | Constant true | **change planning** |
| `this_suite_cannot_make_copy_mode_safe_by_default` | Constant true | design rationale |
| `no_schedule_or_trigger_is_configured_here` | Constant true | **design review** |
| `the_endpoints_are_referenced_by_name_and_never_validated` | Constant true | **composition review** |
| `has_no_agent_assigned` | **Computed** | operational review |
| `clearing_the_agent_name_sends_an_empty_string` | Constant true | **provider defect** |
| `the_agent_can_be_reassigned_without_replacing_the_job` | Constant true | change planning |
| `force_new_fields` | Six of nine | change planning |
| `updatable_fields` | The three that change in place | **change planning** |
| `the_id_is_built_only_from_force_new_fields` | Constant true | change planning |
| `replacing_the_parent_project_destroys_this_job_definition` | Constant true | **blast radius** |
| `the_name_rule_is_shared_with_the_project_and_both_endpoints_but_not_the_agent` | Constant true | naming policy |
| `create_refuses_an_existing_job_definition` | Constant true by default | adoption review |
| `the_import_guard_can_be_disabled_by_a_provider_feature` | Constant true | adoption review |
| `all_configured_fields_are_read_back_so_drift_is_detectable` | Constant true | drift review |
| `the_delete_polls_for_completion` | Constant true | review |
| `all_four_timeouts_are_honoured_here` | Constant true | review |
| `fields_azure_returns_on_read` | Where drift is detectable | drift review |
| `this_resource_supports_no_azure_resource_tags` | Constant true | tagging policy |

> There is no secret on this resource, so nothing is redacted and no fingerprint is emitted.

## Provider gotchas

- 🔴 **`copy_mode` is Required, has no provider default, and `Mirror` deletes at the target.** It is also
  **updatable**, so the change from safe to destructive is an in-place edit with no replacement to signal
  it. The values are compared case-sensitively.
- 🔴 **This is the only child that hangs off the PROJECT.** It takes `storage_mover_project_id`; the
  endpoints and the agent take `storage_mover_id`. Both are Resource ID strings.
- 🔴 **`source_name`, `target_name` and `agent_name` carry `StringIsNotEmpty` and nothing else.** Nothing
  checks existence, direction, or that the named record belongs to this job's mover — and because source and
  target endpoints share one namespace, a source endpoint's name is an ordinary string in `target_name`.
- 🔴 **A provider defect: `agent_name` is assigned twice in the update**, under the same `HasChange`
  condition, and the second assignment overwrites the first. Setting the argument back to null therefore
  sends an **empty string** rather than removing the property. What the service does with that is not
  determinable from here; what the provider sends is.
- ⚠️ **Force-new: `name`, `storage_mover_project_id`, `source_name`, `target_name`, `source_sub_path`,
  `target_sub_path`.** Updatable: `copy_mode`, `agent_name`, `description` — three, where every sibling in
  this family has one.
- ⚠️ **There is no schedule or trigger argument.** Creating a job definition starts no copy.
- ⚠️ **`source_sub_path` and `target_sub_path` carry only a not-empty check** — no path validation. Under
  `Mirror`, the target sub-path is the scope within which deletion happens.
- ⚠️ **`name` follows the same regex as the project and both endpoints** — but **not** the agent.
- ✅ **The update is a read-modify-write**, so an out-of-band change is preserved rather than reverted.
- ✅ **A requires-import guard is present**, feature-flag-wrapped.
- ✅ **The delete polls for completion.**
- ✅ **Every argument is read back on refresh**, including `copy_mode` — so a mode changed outside Terraform
  does surface as drift.
- **All four timeouts exist** (30m create, 5m read, 30m update, 30m delete). None bounds a running copy.
- **No `tags`, no `location`.**

## Design decisions

- Per this module suite's standalone-module convention, the single keystone resource is named `this` and the
  Resource ID is emitted first.
- 🔴 **`copy_mode` gets the full treatment this suite reserves for a required security-relevant argument.**
  The provider makes it Required with no default, so there is no empty call to make safe — the module says
  so explicitly, validates the value set, **names the destructive member inside the error message**, and
  emits the choice as a boolean so a review reads a value rather than a diff.
- 🔴 **The provider's double-assignment defect is REPORTED, not worked around.** A module cannot change what
  the provider sends, and pretending otherwise would be worse than naming it. The output states precisely
  what is verifiable — that an empty string is sent — and declines to claim what the service does with it.
- **The endpoint and agent names are validated only for the probable mistake** — a Resource ID passed where
  a name belongs. Their real correctness is unverifiable offline, and the module says so rather than
  approximating a check.
- **`storage_mover_id` is computed from the project's ID and emitted**, because the names in this resource
  resolve within the mover, not the project — so a reader checking a name needs the mover's scope and would
  otherwise have to reconstruct it.
- **`updatable_fields` is emitted alongside `force_new_fields`**, which is unusual in this library. It earns
  its place here because the interesting fact is not which changes replace the resource but which do
  *not* — one of them being the destructive setting.
- All argument, default, force-new, timeout and validation facts are confirmed against the live provider
  schema and this resource's source at the pinned 4.x line — including the `copy_mode` enum, the force-new
  split, the double assignment in the update, the read-modify-write and the polling delete, none of which
  appear in the binary schema.
