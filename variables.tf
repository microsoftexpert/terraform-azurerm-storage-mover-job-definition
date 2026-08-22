###############################################################################
# azurerm_storage_mover_job_definition
#
#   What a storage mover actually copies: a source endpoint, a target endpoint,
#   a copy mode and optionally an agent. This is the record every other resource
#   in the family exists to support.
#
#   SIX FACTS THAT DECIDE HOW THIS MODULE IS WRITTEN. Each was confirmed
#   against the pinned 4.x provider schema and this resource's source.
#
#   1. IT HANGS OFF THE PROJECT, NOT THE MOVER. `storage_mover_project_id` is
#      the parent -- while the endpoints and the agent it references hang off
#      the MOVER. It is the only child in this family with a different parent.
#
#   2. THE ENDPOINTS AND THE AGENT ARE REFERENCED BY NAME, and those names are
#      checked for non-emptiness and NOTHING ELSE. A name that matches no
#      endpoint is accepted at plan.
#
#   3. `copy_mode` IS REQUIRED AND UPDATABLE, and one of its two values is
#      DESTRUCTIVE. Mirror makes the target match the source, which means
#      deleting at the target what is no longer at the source. Changing
#      Additive to Mirror updates IN PLACE -- a one-word edit, no replacement,
#      and the next run starts deleting.
#
#   4. THREE ARGUMENTS UPDATE IN PLACE -- `copy_mode`, `agent_name` and
#      `description` -- which is more than any sibling in this family, where
#      only `description` does. Everything else is force-new, so re-pointing a
#      job at a different ENDPOINT replaces it while re-assigning the AGENT
#      does not.
#
#   5. THERE IS NO SCHEDULE AND NO TRIGGER on this resource. Creating a job
#      definition starts no copy.
#
#   6. THIS RESOURCE SUPPORTS NO AZURE RESOURCE TAGS and no `location`. Tag the
#      storage mover instead.
###############################################################################

variable "storage_mover_project_id" {
  description = <<-EOT
    Resource ID of the PROJECT this job definition belongs to. REQUIRED and FORCE-NEW.

    THIS IS THE PROJECT, NOT THE MOVER. Every other child in this family takes `storage_mover_id`; this one
    takes the project's ID, and both are Resource ID strings, so passing the mover's here type-checks and
    fails at apply. Pass the storage-mover-project module's `id` output.

    REPLACING THE PROJECT DESTROYS THIS JOB DEFINITION, and replacing the MOVER destroys the project -- so
    the cascade runs two levels above this record and is not visible from here.
  EOT
  type        = string

  validation {
    condition     = length(trimspace(var.storage_mover_project_id)) > 0
    error_message = "storage_mover_project_id must not be empty or whitespace."
  }

  validation {
    condition     = can(regex("^/subscriptions/[^/]+/resourceGroups/[^/]+/providers/Microsoft[.]StorageMover/storageMovers/[^/]+/projects/[^/]+$", var.storage_mover_project_id))
    error_message = "storage_mover_project_id must be a storage mover PROJECT Resource ID, anchored at both ends: /subscriptions/<sub>/resourceGroups/<rg>/providers/Microsoft.StorageMover/storageMovers/<mover>/projects/<project>. Pass the storage-mover-project module's `id` output."
  }

  validation {
    condition     = !can(regex("^/subscriptions/[^/]+/resourceGroups/[^/]+/providers/Microsoft[.]StorageMover/storageMovers/[^/]+$", var.storage_mover_project_id))
    error_message = "storage_mover_project_id is the MOVER's Resource ID, not a project's. This is the one child in the family that hangs off a PROJECT -- the endpoints and the agent take the mover's id, and this one does not."
  }

  validation {
    condition     = !endswith(var.storage_mover_project_id, "/")
    error_message = "storage_mover_project_id ends with a trailing slash, which would be parsed as an empty final segment."
  }
}

variable "name" {
  description = <<-EOT
    Name of the job definition. REQUIRED and FORCE-NEW.

    THE PROVIDER'S RULE IS `^[0-9a-zA-Z][-_0-9a-zA-Z]{0,63}$` -- 1 to 64 characters, beginning with a LETTER
    OR DIGIT, then letters, digits, HYPHENS and UNDERSCORES. No dots, and no leading separator.

    FOUR OF THE MOVER'S FIVE CHILDREN SHARE THIS RULE -- this resource, the project and both endpoints. The
    AGENT is the sole exception, applying no pattern at all, so a name legal on an agent can be illegal here.
  EOT
  type        = string

  validation {
    condition     = can(regex("^[0-9a-zA-Z][-_0-9a-zA-Z]{0,63}$", var.name))
    error_message = "name must be 1 to 64 characters, begin with a letter or digit, and contain only letters, digits, hyphens and underscores -- this mirrors the provider's own regex exactly. The agent resource in the same family applies no pattern at all, so a name legal there can be illegal here."
  }

  validation {
    condition     = !can(regex("^[-_]", var.name))
    error_message = "name begins with a hyphen or underscore. The provider's regex requires the FIRST character to be a letter or digit, though hyphens and underscores are permitted after it."
  }

  validation {
    condition     = !can(regex("[.]", var.name))
    error_message = "name contains a dot. The provider's regex permits letters, digits, hyphens and underscores only."
  }
}

variable "source_name" {
  description = <<-EOT
    NAME of the source endpoint to read from. REQUIRED and FORCE-NEW.

    IT IS A NAME, NOT A RESOURCE ID, and the provider checks only that it is not empty. Nothing verifies that
    an endpoint of this name exists, that it is a SOURCE endpoint rather than a target, or that it belongs to
    the same mover. A name matching nothing is accepted at plan and fails when the job runs.

    PASS THE SOURCE ENDPOINT MODULE'S `name` OUTPUT, not its `id`. Both are strings, so the wrong one
    type-checks.

    RE-POINTING A JOB AT A DIFFERENT ENDPOINT REPLACES IT, because this field is force-new -- unlike
    `agent_name`, which updates in place.
  EOT
  type        = string

  validation {
    condition     = length(trimspace(var.source_name)) > 0
    error_message = "source_name must not be empty or whitespace -- this mirrors the provider's own check, which is the only one it applies to this field."
  }

  validation {
    condition     = !startswith(trimspace(var.source_name), "/subscriptions/")
    error_message = "source_name is an Azure Resource ID. This field takes the source endpoint's NAME -- pass the source-endpoint module's `name` output, not its `id`."
  }
}

variable "target_name" {
  description = <<-EOT
    NAME of the target endpoint to write to. REQUIRED and FORCE-NEW.

    IT IS A NAME, NOT A RESOURCE ID, checked only for non-emptiness. Nothing verifies that an endpoint of
    this name exists, that it is a TARGET endpoint rather than a source, or that it belongs to the same
    mover.

    THAT LAST POINT MATTERS MORE THAN IT LOOKS. Source and target endpoints share one collection on the
    mover, so both names live in the same namespace -- and passing a SOURCE endpoint's name here is a
    perfectly ordinary string that nothing offline can catch.

    PASS THE TARGET ENDPOINT MODULE'S `name` OUTPUT, not its `id`.
  EOT
  type        = string

  validation {
    condition     = length(trimspace(var.target_name)) > 0
    error_message = "target_name must not be empty or whitespace -- this mirrors the provider's own check, which is the only one it applies to this field."
  }

  validation {
    condition     = !startswith(trimspace(var.target_name), "/subscriptions/")
    error_message = "target_name is an Azure Resource ID. This field takes the target endpoint's NAME -- pass the target-endpoint module's `name` output, not its `id`."
  }
}

variable "copy_mode" {
  description = <<-EOT
    How the copy reconciles source and target. REQUIRED -- the provider gives it no default, so there is no
    empty call for this suite's secure-by-default rule to make safe, and the choice must be stated.

    `Additive` -- copies new and changed files to the target and REMOVES NOTHING. Safe to re-run.

    `Mirror` -- makes the target MATCH the source, which means DELETING at the target anything no longer
    present at the source. That is the destructive value.

    COMPARED CASE-SENSITIVELY. `mirror` and `MIRROR` are both rejected.

    IT UPDATES IN PLACE. Changing `Additive` to `Mirror` is a one-word edit with no replacement and no
    warning beyond the plan line -- and the next run begins deleting. Treat that edit as a data-loss change
    and review it as one; the module emits `copy_mode_is_mirror` so a review can see the state rather than
    read the diff.
  EOT
  type        = string

  validation {
    condition     = contains(["Additive", "Mirror"], var.copy_mode)
    error_message = "copy_mode must be exactly \"Additive\" or \"Mirror\", case-sensitively -- this mirrors the provider's own list. \"Additive\" removes nothing; \"Mirror\" DELETES at the target whatever is no longer at the source."
  }

  validation {
    condition = (
      contains(["Additive", "Mirror"], var.copy_mode)
      || !contains(["additive", "mirror"], lower(trimspace(var.copy_mode)))
    )
    error_message = "copy_mode differs from a legal value only by case or surrounding whitespace. The provider compares these exactly, so \"mirror\" is rejected where \"Mirror\" is accepted -- and note that \"Mirror\" is the DESTRUCTIVE one."
  }
}

variable "source_sub_path" {
  description = <<-EOT
    Sub-path within the source endpoint to copy from. OPTIONAL, and null by default, which copies from the
    endpoint's root.

    THE PROVIDER CHECKS ONLY THAT IT IS NOT EMPTY when set -- no path validation, no leading-slash rule, and
    no check that the sub-path exists. This module refuses only whitespace.

    IT IS FORCE-NEW. Narrowing or widening the scope of an existing job replaces it.
  EOT
  type        = string
  default     = null

  validation {
    condition     = var.source_sub_path == null ? true : length(trimspace(var.source_sub_path)) > 0
    error_message = "source_sub_path must not be empty or whitespace -- this mirrors the provider's own check. To copy from the endpoint's root, OMIT the argument rather than passing an empty string."
  }
}

variable "target_sub_path" {
  description = <<-EOT
    Sub-path within the target endpoint to copy into. OPTIONAL, and null by default, which copies into the
    endpoint's root.

    THE PROVIDER CHECKS ONLY THAT IT IS NOT EMPTY when set. This module refuses only whitespace.

    IT IS FORCE-NEW, and it interacts with `copy_mode`: under `Mirror`, the sub-path is the scope within
    which deletion happens, so changing it changes what a mirroring job will delete.
  EOT
  type        = string
  default     = null

  validation {
    condition     = var.target_sub_path == null ? true : length(trimspace(var.target_sub_path)) > 0
    error_message = "target_sub_path must not be empty or whitespace -- this mirrors the provider's own check. To copy into the endpoint's root, OMIT the argument rather than passing an empty string."
  }
}

variable "agent_name" {
  description = <<-EOT
    NAME of the agent that should run this job. OPTIONAL, and null by default.

    IT IS A NAME, NOT A RESOURCE ID, checked only for non-emptiness. Pass the agent module's `name` output.

    IT UPDATES IN PLACE, unlike the endpoint names -- so an agent can be re-assigned without replacing the
    job definition. That asymmetry is deliberate on the provider's part and useful: a failed or replaced
    agent can be swapped without touching the job.

    CLEARING IT DOES NOT REMOVE THE PROPERTY. The provider's update assigns this field twice, and the second
    assignment overwrites the first -- so setting it back to null sends an EMPTY STRING rather than removing
    the agent. What the service does with an empty agent name is not something this module can determine;
    what it sends is verifiable, and is emitted as an output.

    WITHOUT AN AGENT the job has nothing to run it. The provider accepts that, and this module reports it
    rather than refusing, because a job defined ahead of its agent is a legitimate thing to declare.
  EOT
  type        = string
  default     = null

  validation {
    condition     = var.agent_name == null ? true : length(trimspace(var.agent_name)) > 0
    error_message = "agent_name must not be empty or whitespace -- this mirrors the provider's own check. To leave the job unassigned, OMIT the argument (or pass null) rather than passing an empty string."
  }

  validation {
    condition     = var.agent_name == null ? true : !startswith(trimspace(var.agent_name), "/subscriptions/")
    error_message = "agent_name is an Azure Resource ID. This field takes the agent's NAME -- pass the agent module's `name` output, not its `id`."
  }
}

variable "description" {
  description = <<-EOT
    Free-text description of the job definition. OPTIONAL, and null by default.

    ONE OF THREE ARGUMENTS THAT UPDATE IN PLACE, alongside `copy_mode` and `agent_name`.

    THE UPDATE IS A READ-MODIFY-WRITE: the provider fetches the job definition, overwrites the changed
    fields and PUTs the whole object back, so a property changed outside Terraform is preserved rather than
    reverted.

    The provider checks only that the value is not empty when set. There is no length limit in the schema
    and this module does not invent one.
  EOT
  type        = string
  default     = null

  validation {
    condition     = var.description == null ? true : length(trimspace(var.description)) > 0
    error_message = "description must not be empty or whitespace -- this mirrors the provider's own check. To configure no description at all, OMIT the argument (or pass null) rather than passing an empty string."
  }
}

###############################################################################
# Universal tail
#   azurerm_storage_mover_job_definition exposes NO `tags` argument and no
#   `location` -- confirmed field by field against the pinned schema -- so the
#   tail is `timeouts` only. Tag the STORAGE MOVER instead.
###############################################################################

variable "timeouts" {
  description = <<-EOT
    Optional per-operation timeouts as Go duration strings such as "30m" or "1h30m". Leave null for the
    provider defaults, which on this resource are create 30m, read 5m, update 30m and delete 30m.

    ALL FOUR KEYS EXIST ON THIS RESOURCE -- confirmed against the pinned schema rather than assumed, because
    they are NOT uniform across this provider. A key this object declares that the resource does not expose
    would be silently DISCARDED by Terraform's type conversion rather than reported.

    NONE OF THESE COVERS A RUNNING COPY. They bound the calls that define the job, not the transfer, which
    is started and tracked outside this resource entirely.
  EOT
  type = object({
    create = optional(string)
    read   = optional(string)
    update = optional(string)
    delete = optional(string)
  })
  default = null
}
