# ☁️ Azure **Storage Mover Job Definition** Terraform Module

> What a storage mover actually copies — a source, a target, a copy mode and an agent — targeting
> `hashicorp/azurerm ~> 4.0`.

[![Terraform](https://img.shields.io/badge/Terraform-%3E%3D1.12.0-7B42BC?logo=terraform&logoColor=white)](https://developer.hashicorp.com/terraform)
[![azurerm](https://img.shields.io/badge/azurerm-~%3E%204.0-0078D4?logo=microsoftazure&logoColor=white)](https://registry.terraform.io/providers/hashicorp/azurerm/latest)
[![Module](https://img.shields.io/badge/module-v1.0.0-1F6FEB)](#)
[![Type](https://img.shields.io/badge/type-standalone-8957E5)](#)
[![Resources](https://img.shields.io/badge/resources-1-2E7D32)](#)
[![Risk](https://img.shields.io/badge/risk-Mirror%20deletes%20at%20the%20target-B45309)](#)

---

## 🧩 Overview

- 🎯 Defines a copy: a source endpoint, a target endpoint, a copy mode, optional sub-paths and an agent.
- 🔴 **`copy_mode` is required, and `Mirror` DELETES at the target** — it makes the target match the source,
  so anything removed at the source is removed at the target on the next run.
- 🔴 **`copy_mode` updates in place.** Changing `Additive` to `Mirror` is a one-word edit with **no
  replacement** in the plan, after which the job starts deleting.
- 🔴 **It hangs off the PROJECT, not the mover** — the only child in this family that does, while the
  endpoints and agent it references hang off the mover. Both are Resource ID strings.
- 🔴 **The endpoints and agent are referenced by NAME**, checked for non-emptiness and nothing else. No
  existence check, no direction check, no same-mover check.
- ⚠️ **Three arguments update in place** — `copy_mode`, `agent_name`, `description` — more than any sibling.
  So re-pointing at a different endpoint **replaces** the job, while re-assigning the agent does not.
- ⚠️ **There is no schedule and no trigger here.** Creating a job definition starts no copy.
- 🏷️ Carries no `tags` and no `location`.

> 💡 **Why it matters:** everything else in this family is a container or a pointer. This is the record that
> decides what happens to data — and its most consequential setting is a required string with two values,
> one of which deletes, that changes in place.

---

## ❤️ Support this project

If this module saved you time:

- ⭐ **Star the repository** — it helps other people find it.
- 💼 **Connect on LinkedIn** — [linkedin.com/in/microsoftexpert](https://linkedin.com/in/microsoftexpert)
- ☕ **Buy me a coffee** — [buymeacoffee.com/microsoftexpert](https://buymeacoffee.com/microsoftexpert)

---

## 🗺️ Where this fits in the family

```mermaid
flowchart TB
  MV["terraform-azurerm-storage-mover"]
  PRJ["terraform-azurerm-storage-mover-project"]
  THIS["terraform-azurerm-storage-mover-job-definition"]
  SRC["terraform-azurerm-storage-mover-source-endpoint"]
  TGT["terraform-azurerm-storage-mover-target-endpoint"]
  AGT["terraform-azurerm-storage-mover-agent"]
  RUN["a RUN, started outside Terraform, which is what actually copies"]

  MV -->|"id"| PRJ
  MV -->|"id"| SRC
  MV -->|"id"| TGT
  MV -->|"id"| AGT
  PRJ -->|"id, as storage_mover_project_id, the ONLY id this record takes"| THIS
  SRC -.->|"name, as source_name, never validated"| THIS
  TGT -.->|"name, as target_name, never validated"| THIS
  AGT -.->|"name, as agent_name, optional and UPDATABLE"| THIS
  THIS -.->|"defines but does not start"| RUN

  classDef me fill:#0078D4,stroke:#004578,stroke-width:2px,color:#ffffff
  classDef target fill:#004578,stroke:#00243d,stroke-width:2px,color:#ffffff
  classDef sib fill:#eef3f8,stroke:#9db4c9,color:#1a2733

  class THIS me
  class RUN target
  class MV,PRJ,SRC,TGT,AGT sib
```

**This closes the storage-mover family at six of six.** Note the arrow shapes: one solid edge carries a
Resource ID from the *project*, and three dotted edges carry **names** from records that hang off the
*mover*. That mixture is the family's defining awkwardness, and it all converges here.

---

## 🧬 What this module builds

```mermaid
flowchart TB
  PJ["storage_mover_project_id, force-new, the PROJECT not the mover"]
  NM["name, force-new"]
  SN["source_name, force-new, a NAME never validated"]
  TN["target_name, force-new, a NAME never validated"]
  CM["copy_mode, REQUIRED and UPDATABLE, Additive or Mirror"]
  SP["source_sub_path and target_sub_path, force-new"]
  AG["agent_name, optional and UPDATABLE"]
  THIS["azurerm_storage_mover_job_definition.this"]
  OMIR["copy_mode_is_mirror, true when this job DELETES"]
  OUPD["updatable_fields, three of them"]
  ONOSCHED["no_schedule_or_trigger_is_configured_here"]
  ONOVAL["the_endpoints_are_referenced_by_name_and_never_validated"]
  OAGBUG["clearing_the_agent_name_sends_an_empty_string"]

  PJ --> THIS
  NM --> THIS
  SN --> THIS
  TN --> THIS
  CM --> THIS
  SP --> THIS
  AG --> THIS
  THIS --> OMIR
  THIS --> OUPD
  THIS --> ONOSCHED
  THIS --> ONOVAL
  THIS --> OAGBUG

  classDef me fill:#0078D4,stroke:#004578,stroke-width:2px,color:#ffffff
  classDef target fill:#004578,stroke:#00243d,stroke-width:2px,color:#ffffff
  classDef sib fill:#eef3f8,stroke:#9db4c9,color:#1a2733

  class THIS me
  class OMIR target
  class PJ,NM,SN,TN,CM,SP,AG,OUPD,ONOSCHED,ONOVAL,OAGBUG sib
```

**Resource inventory**

| Resource | Count | Notes |
|---|---|---|
| `azurerm_storage_mover_job_definition` | 1 (`this`) | defines a copy; starts none |

```
/subscriptions/SUB/resourceGroups/RG/providers/Microsoft.StorageMover/storageMovers/MOVER/projects/PROJECT/jobDefinitions/NAME
```

---

## ✅ Provider / Versions

| Requirement | Value |
|---|---|
| Terraform | `>= 1.12.0` |
| `hashicorp/azurerm` | `~> 4.0` |
| Provider block | **None in this module** — the caller configures the provider, its authentication, and the mandatory `features {}` block |
| Resources created | 1 |

**Schema notes that bite**

- 🔴 **`copy_mode` is Required with no default**, compared case-sensitively against `Additive` and `Mirror`.
  **`Mirror` is the destructive one.**
- 🔴 **`copy_mode` is updatable**, so a job goes from non-destructive to deleting without a replacement in
  the plan.
- 🔴 **`storage_mover_project_id` is the PROJECT's ID.** Every sibling takes the mover's; this one does not.
- 🔴 **`source_name`, `target_name` and `agent_name` carry `StringIsNotEmpty` only.** Nothing checks
  existence, direction or ownership — and since source and target endpoints share one namespace on the
  mover, a source endpoint's name is an ordinary string in `target_name`.
- 🔴 **A provider defect: `agent_name` is assigned twice in the update**, under the same condition, and the
  second assignment wins. Clearing the argument therefore sends an **empty string** rather than removing the
  property.
- ⚠️ **Force-new:** `name`, `storage_mover_project_id`, `source_name`, `target_name`, `source_sub_path`,
  `target_sub_path`. **Updatable:** `copy_mode`, `agent_name`, `description`.
- ⚠️ **No schedule, no trigger, no run argument.**
- ⚠️ **The sub-paths carry only a not-empty check.** Under `Mirror`, `target_sub_path` is the scope within
  which deletion happens.
- ⚠️ **`name` follows the same regex as the project and both endpoints** — but **not** the agent.
- ✅ **The update is a read-modify-write**; **a requires-import guard is present**, feature-flag-wrapped;
  **the delete polls**; **every argument is read back**, so a `copy_mode` changed outside Terraform surfaces
  as drift.
- ✅ **All four timeouts exist** — 30m create, 5m read, 30m update, 30m delete. None bounds a running copy.

---

## 🔑 Required Azure RBAC Roles / Permissions

Least-privilege, at the smallest scope that works:

- **`Contributor` on the storage mover**, or a custom role granting write and delete on
  `Microsoft.StorageMover/storageMovers/projects/jobDefinitions`. ARM management-plane calls.
- ⚠️ **No permission on the source or target is involved.** The copy runs under the **agent's** identity.
- 🔴 **Whoever can update this resource can turn `Additive` into `Mirror`** — converting a non-destructive
  job into one that deletes at the target, in place, with no replacement to signal it. **Treat write access
  here as data-deletion authority** and scope it accordingly.

> 🔓 **This module handles no credential** and emits none.

---

## Azure Prerequisites

- An existing **storage mover** and, inside it, a **project**.
- A **source endpoint** and a **target endpoint** on that mover; and to run, a registered **agent**.
- The **`Microsoft.StorageMover` resource provider registered** on the subscription.
- The caller configures `provider "azurerm" { features {} }`, authentication, and the subscription.

---

## 📁 Module Structure

```
terraform-azurerm-storage-mover-job-definition/
├── providers.tf     # required_version, pinned azurerm ~> 4.0, no provider block
├── variables.tf     # 10 typed inputs, 18 validations, the universal timeouts tail
├── main.tf          # the keystone `this`, dynamic timeouts
├── outputs.tf       # 36 outputs: id first, then identity, then posture flags
├── README.md        # this file
├── SCOPE.md         # the cross-module contract
├── LICENSE          # MIT
└── .gitignore
```

---

## ⚙️ Quick Start

```hcl
module "archive_job" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-storage-mover-job-definition.git?ref=v1.0.0"

  storage_mover_project_id = module.project.id # the PROJECT, not the mover
  name                     = "archive-nightly"

  # Endpoint NAMES, not ids.
  source_name = module.nfs_source.name
  target_name = module.blob_target.name
  agent_name  = module.agent.name

  copy_mode = "Additive" # removes nothing; "Mirror" deletes at the target
}
```

> 🔴 **`Additive` is the safe choice and there is no default** — the provider requires the argument, so the
> mode is always a stated decision rather than an inherited one.

---

## 🔌 Cross-Module Contract

**Consumes**

| Input | Type | Source |
|---|---|---|
| `storage_mover_project_id` | `string` | `terraform-azurerm-storage-mover-project` → `id` |
| `source_name` | `string` | `terraform-azurerm-storage-mover-source-endpoint` → `name` |
| `target_name` | `string` | `terraform-azurerm-storage-mover-target-endpoint` → `name` |
| `agent_name` | `string` | `terraform-azurerm-storage-mover-agent` → `name` |

**Emits**

| Output | Description |
|---|---|
| `id` | Resource ID of the job definition (first) |
| `copy_mode_is_mirror` | **Computed** — true when this job deletes |
| `updatable_fields` | The three that change in place |
| `has_no_agent_assigned` | **Computed** |
| `clearing_the_agent_name_sends_an_empty_string` | Constant `true` |
| `no_schedule_or_trigger_is_configured_here` | Constant `true` |

---

## 📚 Example Library

<details><summary><strong>1 · A safe, re-runnable archive job</strong></summary>

```hcl
module "archive_job" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-storage-mover-job-definition.git?ref=v1.0.0"

  storage_mover_project_id = module.project.id
  name                     = "archive-nightly"

  source_name = module.nfs_source.name
  target_name = module.blob_target.name
  agent_name  = module.agent.name

  copy_mode   = "Additive"
  description = "Nightly archive lift, additive"
}
```

> ✅ **`Additive` removes nothing**, so re-running is safe and a file deleted at the source stays at the
> target. `copy_mode_is_mirror` is `false`.

</details>

<details><summary><strong>2 · 🔴 What Mirror actually does</strong></summary>

```hcl
copy_mode = "Mirror"
```

> 🔴 **Mirror makes the target MATCH the source.** Anything no longer present at the source is **deleted at
> the target** on the next run — including anything deleted at the source by accident, and including
> anything deleted at the source *because a previous run of something else removed it*.

> ⚠️ **The target sub-path is the deletion scope.** With `target_sub_path = "landed/2025"`, a mirroring job
> reconciles inside that path — so widening the sub-path widens what can be deleted.

> ℹ️ `copy_mode_is_mirror` and `mirror_mode_deletes_at_the_target` are both emitted so a review can see the
> destructive setting as a value rather than having to interpret a plan diff.

> 💡 Use `Additive` unless the target genuinely must be a replica. A mirror is a synchronisation, not a
> backup — it faithfully reproduces deletions.

</details>

<details><summary><strong>3 · 🔴 The one-word edit with no replacement</strong></summary>

```hcl
# Before -- safe:
copy_mode = "Additive"

# After -- this job now DELETES, and the plan shows an in-place update.
copy_mode = "Mirror"
```

```
~ resource "azurerm_storage_mover_job_definition" "this" {
    ~ copy_mode = "Additive" -> "Mirror"
  }
```

> 🔴 **That is the entire plan.** No replacement, no destroy, nothing to catch the eye — and the next run
> starts removing files at the target.

> 🔒 **This is why write access here is data-deletion authority.** Anyone who can apply an update to this
> resource can convert a safe job into a deleting one, and the diff is a single line.

> ℹ️ `copy_mode_updates_in_place` is emitted as a constant precisely because the plan does not make the
> significance obvious.

</details>

<details><summary><strong>4 · 🔴 The parent that is not the mover</strong></summary>

```hcl
# CORRECT -- the PROJECT's id:
storage_mover_project_id = module.project.id

# REJECTED at plan -- the mover's id, which every sibling takes:
storage_mover_project_id = module.mover.id
```

> 🔴 **This is the only child in the family whose parent is a project.** The source endpoint, the target
> endpoint and the agent all take `storage_mover_id`.

> ✅ **This module refuses the mover's ID with a message that says so**, because both values are Resource ID
> strings and nothing else would catch the mistake — the anchored pattern requires a `/projects/<name>`
> segment.

</details>

<details><summary><strong>5 · 🔴 Three names, none of them checked</strong></summary>

```hcl
source_name = module.nfs_source.name   # correct
target_name = module.nfs_source.name   # WRONG -- and accepted at plan
agent_name  = module.agent.name
```

> 🔴 **The provider checks these for non-emptiness and nothing else.** It does not confirm that an endpoint
> of that name exists, that it belongs to this job's mover, or — crucially — **that it points the right
> direction**.

> 🔴 **Source and target endpoints share one namespace on the mover**, so a source endpoint's name is an
> entirely ordinary string in `target_name`. Nothing offline can catch it.

> ✅ **This module refuses a Resource ID in any of the three**, which is the probable mistake it *can*
> detect — passing `module.nfs_source.id` instead of `.name`.

> 💡 The real control is compositional: take each name from the module that owns that endpoint, and name
> endpoints by direction so a transposition is visible on the page.

</details>

<details><summary><strong>6 · A job with no agent yet</strong></summary>

```hcl
module "staged_job" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-storage-mover-job-definition.git?ref=v1.0.0"

  storage_mover_project_id = module.project.id
  name                     = "archive-nightly"

  source_name = module.nfs_source.name
  target_name = module.blob_target.name

  copy_mode = "Additive"
  # agent_name omitted -- nothing will run this yet.
}
```

> ℹ️ `has_no_agent_assigned` is `true`. The provider accepts it, so this module reports rather than refuses:
> defining a job ahead of the agent that will run it is a legitimate staging step.

> ✅ **The agent can be added later without replacing the job**, because `agent_name` updates in place —
> unlike the endpoint names.

</details>

<details><summary><strong>7 · 🔴 Removing an agent does not do what it looks like</strong></summary>

```hcl
# Before:
agent_name = module.agent.name

# After -- the argument is removed entirely.
# agent_name = ...
```

> 🔴 **The provider assigns `agent_name` twice in its update function**, under the same `HasChange`
> condition, and the second assignment overwrites the first. So clearing the argument sends an **empty
> string** rather than removing the property.

> ⚠️ **What the service does with an empty agent name is not something this module can determine** — only
> what the provider sends, which is verifiable from its source. `clearing_the_agent_name_sends_an_empty_string`
> states exactly that and no more.

> 💡 If detaching an agent matters operationally, verify the result out of band rather than trusting the
> apply.

</details>

<details><summary><strong>8 · What replaces the job and what does not</strong></summary>

```hcl
output "job_change_planning" {
  value = {
    force_new = module.archive_job.force_new_fields
    updatable = module.archive_job.updatable_fields
  }
}
```

```
force_new = ["name", "storage_mover_project_id", "source_name", "target_name",
             "source_sub_path", "target_sub_path"]
updatable = ["copy_mode", "agent_name", "description"]
```

> ⚠️ **Re-pointing a job at a different endpoint replaces it; re-assigning the agent does not.** That
> asymmetry is useful — a rebuilt agent can be swapped without touching the job — but it is the opposite of
> what most people guess.

> 🔴 **Note what sits in the updatable column**: the destructive setting. Three updatable arguments is more
> than any sibling in this family, where only `description` changes in place.

</details>

<details><summary><strong>9 · Sub-paths, and what they scope</strong></summary>

```hcl
module "partial_job" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-storage-mover-job-definition.git?ref=v1.0.0"

  storage_mover_project_id = module.project.id
  name                     = "archive-2025-only"

  source_name = module.nfs_source.name
  target_name = module.blob_target.name
  agent_name  = module.agent.name

  copy_mode       = "Mirror"
  source_sub_path = "archive/2025"
  target_sub_path = "landed/2025"
}
```

> ⚠️ **Under `Mirror`, `target_sub_path` is the deletion scope.** Reconciliation happens inside it, so
> widening the sub-path widens what a mirroring job may delete.

> ℹ️ **The provider applies only a not-empty check to both sub-paths** — no path validation, no leading-slash
> rule, and no check that either path exists. Omitting them copies from and into the endpoint roots.

> 🔴 **Both are force-new.** Narrowing or widening the scope of an existing job replaces it.

</details>

<details><summary><strong>10 · Several jobs in one project</strong></summary>

```hcl
locals {
  jobs = {
    archive = { src_path = "archive", dst_path = "archive" }
    finance = { src_path = "finance", dst_path = "finance" }
  }
}

module "jobs" {
  source   = "git::https://github.com/microsoftexpert/terraform-azurerm-storage-mover-job-definition.git?ref=v1.0.0"
  for_each = local.jobs

  storage_mover_project_id = module.project.id
  name                     = "job-${each.key}"

  source_name = module.nfs_source.name
  target_name = module.blob_target.name
  agent_name  = module.agent.name

  copy_mode       = "Additive"
  source_sub_path = each.value.src_path
  target_sub_path = each.value.dst_path
}
```

> 💡 **Several jobs can share one pair of endpoints** and differ only by sub-path — which is the usual way
> to split a large migration into reviewable pieces.

> 🔴 **Every map key must satisfy the name regex** once prefixed, because the result becomes the job name.

> ⚠️ Sharing one agent across jobs is legal; whether it is wise depends on how much the agent can carry.

</details>

<details><summary><strong>11 · Adopting a job definition that already exists</strong></summary>

```bash
terraform import 'module.archive_job.azurerm_storage_mover_job_definition.this' \
  "/subscriptions/SUB/resourceGroups/RG/providers/Microsoft.StorageMover/storageMovers/mover-exit/projects/boston-exit/jobDefinitions/archive-nightly"
```

> ✅ **A create refuses to overwrite an existing job definition of the same name** — the provider reads
> first and returns a requires-import error.

> ⚠️ **That guard is wrapped in a provider feature flag the CALLER configures** in its own `features {}`
> block.

> ✅ **Import recovers everything**, because every argument is read back — including `copy_mode`, so an
> imported job's destructiveness is visible immediately rather than assumed.

</details>

<details><summary><strong>12 · 🏗️ End-to-end composition</strong></summary>

```hcl
module "rg" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-resource-group.git?ref=v1.0.0"

  name     = "rg-migration"
  location = "eastus"
}

module "mover" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-storage-mover.git?ref=v1.0.0"

  name                = "mover-datacentre-exit"
  resource_group_name = module.rg.name
  location            = module.rg.location
}

module "project" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-storage-mover-project.git?ref=v1.0.0"

  storage_mover_id = module.mover.id
  name             = "boston-exit"
}

module "storage" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-storage-account.git?ref=v1.0.0"

  name                = "stgarchive01"
  resource_group_name = module.rg.name
  location            = module.rg.location
}

module "archive" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-storage-container.git?ref=v1.0.0"

  name               = "archive-landing"
  storage_account_id = module.storage.id
}

module "nfs_source" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-storage-mover-source-endpoint.git?ref=v1.0.0"

  storage_mover_id = module.mover.id
  name             = "boston-nfs"

  host   = "nfs01.boston.internal"
  export = "/exports/archive"
}

module "blob_target" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-storage-mover-target-endpoint.git?ref=v1.0.0"

  storage_mover_id = module.mover.id
  name             = "archive-landing"

  storage_account_id     = module.storage.id
  storage_container_name = module.archive.name
}

data "azurerm_arc_machine" "boston" {
  name                = "boston-host-01"
  resource_group_name = "rg-onprem"
}

module "agent" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-storage-mover-agent.git?ref=v1.0.0"

  storage_mover_id = module.mover.id
  name             = "agent-boston-01"

  arc_virtual_machine_id   = data.azurerm_arc_machine.boston.id
  arc_virtual_machine_uuid = data.azurerm_arc_machine.boston.vm_uuid
}

# THE JOB -- this module. All six pieces are now present.
module "archive_job" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-storage-mover-job-definition.git?ref=v1.0.0"

  storage_mover_project_id = module.project.id # the PROJECT
  name                     = "archive-nightly"

  source_name = module.nfs_source.name # NAMES, not ids
  target_name = module.blob_target.name
  agent_name  = module.agent.name

  copy_mode = "Additive"
}

output "migration" {
  value = {
    job          = module.archive_job.name
    mode         = module.archive_job.copy_mode
    deletes      = module.archive_job.copy_mode_is_mirror
    unassigned   = module.archive_job.has_no_agent_assigned
    still_manual = module.archive_job.no_schedule_or_trigger_is_configured_here
  }
}
```

> ✅ **This is the complete storage-mover family** — mover, project, both endpoints, agent and job
> definition. Six modules, and this is the only one that describes what happens to data.

> 🔴 **`still_manual` is `true`.** Even fully assembled, nothing copies until a run is started, and starting
> one is outside Terraform.

> ⚠️ **The agent still needs data-plane write access** to the target container, granted separately — scope
> it with `module.blob_target.target_container_resource_id`.

</details>

---

## 📥 Inputs

**Parent** — `storage_mover_project_id` (required, force-new, **the project, not the mover**).
**Identity** — `name` (required, force-new).
**What is copied** — `source_name`, `target_name` (required, force-new, both **names**); `source_sub_path`,
`target_sub_path` (optional, force-new).
**How** — `copy_mode` (**required**, updatable, `Additive`|`Mirror`).
**Who** — `agent_name` (optional, **updatable**).
**Optional** — `description` (updatable).
**Tail** — `timeouts`. There is no `tags` argument and no `location`.

<details><summary><strong>Full schemas</strong></summary>

```hcl
variable "copy_mode" {
  type = string # REQUIRED, no default. "Additive" | "Mirror", case-SENSITIVE.
                # Mirror DELETES at the target. Updates IN PLACE.
}

variable "source_name" {
  type = string # a NAME, not an id. Not-empty is the provider's ONLY rule.
}

variable "agent_name" {
  type    = string # a NAME. UPDATABLE, unlike the endpoint names.
  default = null   # clearing it sends "" -- a provider defect, see outputs
}

variable "timeouts" {
  type = object({
    create = optional(string)
    read   = optional(string)
    update = optional(string)
    delete = optional(string)
  })
  default = null
}
```

</details>

---

## 🧾 Outputs

| Output | Description | Notes |
|---|---|---|
| `id` | Resource ID of the job definition | first |
| `name` | The job definition's name | |
| `storage_mover_project_id` | The parent **project** | |
| `project_name` | Parsed from the project ID | |
| `storage_mover_id` | **Computed** grandparent mover | name-resolution scope |
| `storage_mover_name` | Parsed from the project ID | |
| `resource_group_name` | Parsed from the project ID | |
| `subscription_id` | Parsed from the project ID | |
| `source_name` | The source endpoint, by name | |
| `target_name` | The target endpoint, by name | |
| `copy_mode` | `Additive` or `Mirror` | security |
| `source_sub_path` | Scope within the source, or null | |
| `target_sub_path` | Scope within the target, or null | deletion scope under Mirror |
| `agent_name` | The assigned agent, or null | |
| `description` | Free text, or null | |
| `copy_mode_is_mirror` | **Computed** | security |
| `mirror_mode_deletes_at_the_target` | Constant `true` | security |
| `copy_mode_updates_in_place` | Constant `true` | change planning |
| `this_suite_cannot_make_copy_mode_safe_by_default` | Constant `true` | |
| `no_schedule_or_trigger_is_configured_here` | Constant `true` | design |
| `the_endpoints_are_referenced_by_name_and_never_validated` | Constant `true` | composition |
| `has_no_agent_assigned` | **Computed** | |
| `clearing_the_agent_name_sends_an_empty_string` | Constant `true` | provider defect |
| `the_agent_can_be_reassigned_without_replacing_the_job` | Constant `true` | |
| `force_new_fields` | Six of nine | change planning |
| `updatable_fields` | The three that change in place | change planning |
| `the_id_is_built_only_from_force_new_fields` | Constant `true` | |
| `replacing_the_parent_project_destroys_this_job_definition` | Constant `true` | blast radius |
| `the_name_rule_is_shared_with_the_project_and_both_endpoints_but_not_the_agent` | Constant `true` | naming |
| `create_refuses_an_existing_job_definition` | Constant `true` by default | |
| `the_import_guard_can_be_disabled_by_a_provider_feature` | Constant `true` | |
| `all_configured_fields_are_read_back_so_drift_is_detectable` | Constant `true` | drift |
| `the_delete_polls_for_completion` | Constant `true` | |
| `all_four_timeouts_are_honoured_here` | Constant `true` | |
| `fields_azure_returns_on_read` | Where drift is detectable | drift |
| `this_resource_supports_no_azure_resource_tags` | Constant `true` | tagging |

There is no secret on this resource, so nothing is redacted.

---

## 🧠 Architecture Notes

**Everything else in this family is a container or a pointer; this is the record that decides what happens
to data.** And its most consequential setting is a required string with two values, one of which deletes.
`Mirror` makes the target match the source, so a file removed at the source — deliberately or by
accident — is removed at the target on the next run. `Additive` removes nothing. The provider supplies no
default, which means this suite's secure-by-default rule has nothing to act on: there is no empty call to
make safe. The module compensates the three ways available to it — it validates the value set, it names the
destructive member inside the error message, and it emits the choice as a boolean so a review reads a value
rather than interpreting a diff.

**The mode also updates in place, and that is the part worth pausing on.** Changing `Additive` to `Mirror`
produces a single-line plan with no replacement, after which the job starts deleting. Nothing about that
plan looks dangerous. It follows that write access to this resource is data-deletion authority, and the
permissions section says so rather than leaving it implied.

**This is the only child in the family whose parent is a project**, while the endpoints and the agent it
references all hang off the mover — so a composition passes one Resource ID and three names, and each of the
four is a string. The module anchors the project ID tightly enough to reject the mover's, which is the one
mistake in that set it can actually detect. The three names it cannot: the provider checks them for
non-emptiness and nothing else, so nothing confirms an endpoint of that name exists, belongs to this mover,
or points the right direction. That last one matters more than it sounds, because source and target
endpoints share a single namespace — a source endpoint's name is a perfectly ordinary string in
`target_name`.

**The force-new split is the opposite of most people's intuition.** Re-pointing a job at a different
endpoint replaces it, because the endpoint names are force-new; re-assigning the **agent** does not, because
`agent_name` updates in place. That is genuinely useful — a failed or rebuilt agent is swapped with an edit
rather than a recreate. Three updatable arguments is more than any sibling in this family, where only
`description` changes, and one of the three is the destructive mode.

**One provider defect is reported rather than worked around.** The update function assigns `agent_name`
twice under the same condition, and the second assignment overwrites the first — so clearing the argument
sends an empty string instead of removing the property. A module cannot change what the provider sends, and
the honest response is to name it precisely: the output states what is verifiable from the source, and
declines to claim what the service does with an empty agent name.

**Finally, nothing here starts anything.** There is no schedule, no trigger and no run argument. A correct,
fully-wired job definition proves that the definition exists — the copy is started and tracked somewhere
else entirely, which is why that fact is emitted as a constant rather than left for a reader to notice by
its absence.

---

## 🧱 Design Principles

| Concern | This module's position | Why |
|---|---|---|
| `copy_mode` | **required by the provider**, so no safe default is possible — stated explicitly | this suite's secure-by-default rule needs an empty call, and there is none |
| The destructive value | **named inside the error message** and emitted as a boolean | a review should read a value, not interpret a diff |
| In-place mode change | emitted as a **constant** | the plan is one line and looks harmless |
| The project ID | **anchored** so the mover's is refused | it is the one mistake in the parent/name set that is detectable |
| The three names | validated only against a **Resource ID paste** | their real correctness is unverifiable offline, and the module says so |
| The provider defect | **reported**, not worked around | a module cannot change what the provider sends; hiding it would be worse |
| `updatable_fields` | emitted **alongside** `force_new_fields` | here the interesting fact is what does *not* replace |

> 🔒 The security-relevant control on this resource is not a setting to harden — it is who may update it.
> `Mirror` deletes, and it is one word away from `Additive` with no replacement in the plan.

---

## 🚀 Runbook

```bash
terraform init -backend=false
terraform validate
terraform fmt -check
```

Pin the module with `?ref=v1.0.0` — never a branch. This module is plan-only from a workstation; a human
applies from CI.

---

## 🧪 Testing

`terraform validate` and `terraform fmt -check` are the offline proof gate. All 18 `validation {}` blocks
fire at plan. Each was exercised with a negative fixture that fires it and a positive fixture that does
not, driven from `.tfvars` files through `terraform console` — which, unlike `terraform validate` on a
*calling* configuration, does evaluate root-module variable validations. A parse guard runs first, because a
fixture that fails to parse reports exactly like a check that did not fire.

**19 negative fixtures fired the checks they targeted, and 9 positive fixtures passed clean.** The negatives
cover the project ID four ways — including **the mover's ID passed as the project's**, which the anchoring
catches — all three name rules, a Resource ID pasted into each of `source_name`, `target_name` and
`agent_name`, both sub-paths, and `copy_mode` three ways: a wrong value and **two wrong cases**, proving the
near-miss message fires rather than the enum message.

The positives prove the boundaries: a **one-character** and a **sixty-four-character** name, a name
beginning with a digit, both legal copy modes, **an omitted agent** (reported, not refused), and **relative
sub-paths**, because the provider imposes no path shape.

The computed outputs were driven through the same harness: `copy_mode_is_mirror` in both states,
`has_no_agent_assigned` in both states, and the parsed project, mover, resource group and **composed mover
Resource ID**.

What only a real `plan`/`apply` exercises: whether the project exists and the requires-import guard.

What **nothing** exercises — and no validation could — is whether the named endpoints and agent exist, point
the right direction, or belong to this mover. That is why
`the_endpoints_are_referenced_by_name_and_never_validated` is emitted rather than implied.

---

## 💬 Example Output

```
id                                = ".../projects/boston-exit/jobDefinitions/archive-nightly"
name                              = "archive-nightly"
project_name                      = "boston-exit"
storage_mover_name                = "mover-exit"
source_name                       = "boston-nfs"
target_name                       = "archive-landing"
copy_mode                         = "Additive"
agent_name                        = "agent-boston-01"
copy_mode_is_mirror               = false
has_no_agent_assigned             = false
force_new_fields                  = ["name", "storage_mover_project_id", "source_name", "target_name", "source_sub_path", "target_sub_path"]
updatable_fields                  = ["copy_mode", "agent_name", "description"]
```

---

## 🔍 Troubleshooting

| Symptom | Cause | Fix |
|---|---|---|
| Files disappeared at the target | `copy_mode` is `Mirror`, which deletes | Check `copy_mode_is_mirror`; use `Additive` unless a replica is intended |
| A one-line plan changed the job's behaviour | `copy_mode` updates in place | Expected; treat update rights here as deletion rights |
| `copy_mode must be exactly` | A value outside the pair | Legal values are `Additive` and `Mirror` |
| `copy_mode differs from a legal value only by case` | `mirror` or `ADDITIVE` | The comparison is exact |
| `is the MOVER's Resource ID` | The mover's ID was passed as the project's | This is the only child that hangs off a project |
| The job fails on an endpoint that exists | The name points at the wrong direction or another mover | Nothing validates the names; check them by hand |
| `source_name is an Azure Resource ID` | `.id` was passed instead of `.name` | All three references take names |
| Nothing ever copies | There is no schedule or trigger on this resource | Runs are started outside Terraform |
| The job never runs | No agent is assigned | Check `has_no_agent_assigned` |
| Removing `agent_name` did not detach the agent | The provider sends an empty string, not a removal | Verify out of band; see example 7 |
| Changing an endpoint planned a replacement | The endpoint names are force-new | Expected; the agent name is not |
| The job vanished after an unrelated change | The project or the mover was replaced | The cascade runs two levels up |

---

## 🔗 Related Docs

- [`azurerm_storage_mover_job_definition`](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/storage_mover_job_definition)
- [`azurerm_storage_mover_project`](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/storage_mover_project)
- [`azurerm_storage_mover_source_endpoint`](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/storage_mover_source_endpoint)
- [Azure Storage Mover overview](https://learn.microsoft.com/azure/storage-mover/service-overview)
- Sibling modules: `terraform-azurerm-storage-mover`, `terraform-azurerm-storage-mover-project`,
  `terraform-azurerm-storage-mover-source-endpoint`, `terraform-azurerm-storage-mover-target-endpoint`,
  `terraform-azurerm-storage-mover-agent`
- This module's `SCOPE.md`

---

> 💙 *"Infrastructure as Code should be standardized, consistent, and secure."*
