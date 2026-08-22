###############################################################################
# Outputs
#
#   The Resource ID first, then the identity, then the facts a reader cannot
#   see in the plan.
#
#   There is no secret on this resource. The data-plane credentials belong to
#   the agent, not here, so nothing is redacted.
###############################################################################

locals {
  # storage_mover_project_id is validated against an anchored pattern, so these
  # indices are safe:
  #   /subscriptions/<2>/resourceGroups/<4>/providers/<6>/storageMovers/<8>/projects/<10>
  project_parts = split("/", var.storage_mover_project_id)

  project_subscription_id     = local.project_parts[2]
  project_resource_group_name = local.project_parts[4]
  mover_name                  = local.project_parts[8]
  project_name                = local.project_parts[10]

  storage_mover_id = join("/", slice(local.project_parts, 0, 9))
}

output "id" {
  description = "Resource ID of the job definition."
  value       = azurerm_storage_mover_job_definition.this.id
}

output "name" {
  description = "Name of the job definition."
  value       = azurerm_storage_mover_job_definition.this.name
}

output "storage_mover_project_id" {
  description = "Resource ID of the parent PROJECT, as configured. This is the one child in the family whose parent is a project rather than the mover."
  value       = azurerm_storage_mover_job_definition.this.storage_mover_project_id
}

output "project_name" {
  description = "Name of the parent project, parsed from its Resource ID."
  value       = local.project_name
}

output "storage_mover_id" {
  description = "Resource ID of the grandparent storage mover, composed from the project's ID. Emitted because the endpoints and the agent this job references all hang off the MOVER, not the project -- so this is the scope their names are resolved within."
  value       = local.storage_mover_id
}

output "storage_mover_name" {
  description = "Name of the grandparent storage mover, parsed from the project's Resource ID."
  value       = local.mover_name
}

output "resource_group_name" {
  description = "Resource group holding the mover and this job definition, parsed from the project's Resource ID."
  value       = local.project_resource_group_name
}

output "subscription_id" {
  description = "Subscription holding the mover and this job definition, parsed from the project's Resource ID."
  value       = local.project_subscription_id
}

output "source_name" {
  description = "Name of the source endpoint this job reads from, as configured. A NAME, never validated against any endpoint that exists."
  value       = azurerm_storage_mover_job_definition.this.source_name
}

output "target_name" {
  description = "Name of the target endpoint this job writes to, as configured. A NAME, never validated against any endpoint that exists -- and because source and target endpoints share one namespace on the mover, a source endpoint's name is an ordinary string here."
  value       = azurerm_storage_mover_job_definition.this.target_name
}

output "copy_mode" {
  description = "How the copy reconciles source and target: Additive removes nothing, Mirror deletes at the target whatever is no longer at the source."
  value       = azurerm_storage_mover_job_definition.this.copy_mode
}

output "source_sub_path" {
  description = "Sub-path within the source endpoint, or null for its root."
  value       = azurerm_storage_mover_job_definition.this.source_sub_path
}

output "target_sub_path" {
  description = "Sub-path within the target endpoint, or null for its root. Under Mirror this is also the scope within which deletion happens."
  value       = azurerm_storage_mover_job_definition.this.target_sub_path
}

output "agent_name" {
  description = "Name of the agent assigned to run this job, or null. Unlike the endpoint names, this one updates in place."
  value       = azurerm_storage_mover_job_definition.this.agent_name
}

output "description" {
  description = "Free-text description, or null. One of three arguments that update in place."
  value       = azurerm_storage_mover_job_definition.this.description
}

###############################################################################
# Posture: facts that are consequential, invisible in state, and inferable
# from nothing else in the plan.
###############################################################################

output "copy_mode_is_mirror" {
  description = "TRUE when this job DELETES at the target. Mirror makes the target match the source, which means removing anything the source no longer has; Additive removes nothing. This is emitted as its own flag because a review should be able to see the destructive setting as a value rather than find it in a plan diff -- and because the field updates in place, so the change from safe to destructive is a one-word edit with no replacement."
  value       = azurerm_storage_mover_job_definition.this.copy_mode == "Mirror"
}

output "mirror_mode_deletes_at_the_target" {
  description = "Constant true, and the reason `copy_mode` deserves review attention. Under Mirror, files removed at the source are removed at the target on the next run -- including files removed at the source by accident. Additive is the re-runnable choice; Mirror is the one that makes the target's contents a consequence of the source's history."
  value       = true
}

output "copy_mode_updates_in_place" {
  description = "Constant true. Changing Additive to Mirror does NOT replace the job definition -- the provider's update sends the new mode and the next run behaves differently. There is no replacement in the plan to draw attention to it, which is why the mode is also emitted as a boolean."
  value       = true
}

output "this_suite_cannot_make_copy_mode_safe_by_default" {
  description = "Constant true. The provider marks `copy_mode` Required and supplies no default, so there is no empty call for this suite's secure-by-default rule to act on -- the caller must state the mode. The module compensates the three ways available to it: it validates the value set, it names the destructive member inside the error message, and it emits the choice as a flag."
  value       = true
}

output "no_schedule_or_trigger_is_configured_here" {
  description = "Constant true. This resource has no schedule, no trigger and no run argument of any kind -- creating a job definition starts no copy and moves no data. What starts a run is outside this resource, so a correct-looking job definition proves only that the definition exists."
  value       = true
}

output "the_endpoints_are_referenced_by_name_and_never_validated" {
  description = "Constant true, and the sharpest edge here. `source_name`, `target_name` and `agent_name` are bare names checked only for non-emptiness. Nothing confirms that an endpoint or agent of that name exists, that it belongs to this job's mover, or -- for the endpoints -- that it is the right DIRECTION. Since source and target endpoints share one namespace on the mover, passing a source endpoint's name as `target_name` is an ordinary string no offline check can catch."
  value       = true
}

output "has_no_agent_assigned" {
  description = "True when `agent_name` was omitted, in which case nothing is assigned to run this job. The provider accepts it, so this is reported rather than refused -- a job defined ahead of its agent is a legitimate thing to declare -- but it will not run until an agent is named."
  value       = azurerm_storage_mover_job_definition.this.agent_name == null
}

output "clearing_the_agent_name_sends_an_empty_string" {
  description = "Constant true, and a defect in the provider rather than in this module. The update assigns `agent_name` in two separate branches under the same condition, and the second overwrites the first -- so setting the argument back to null sends an EMPTY STRING instead of removing the property. What the service does with an empty agent name is not something this module can determine; what the provider sends is verifiable from its source, and this is it. To be certain an agent is detached, verify it out of band."
  value       = true
}

output "the_agent_can_be_reassigned_without_replacing_the_job" {
  description = "Constant true, and a useful asymmetry. `agent_name` updates in place while `source_name` and `target_name` are force-new -- so swapping a failed or rebuilt agent is an edit, whereas re-pointing the job at a different endpoint destroys and recreates it."
  value       = true
}

output "force_new_fields" {
  description = "Arguments whose change REPLACES this job definition rather than updating it. Note what is NOT here: copy_mode, agent_name and description all update in place, which means the destructive setting and the agent assignment both change without a replacement to signal them."
  value       = ["name", "storage_mover_project_id", "source_name", "target_name", "source_sub_path", "target_sub_path"]
}

output "updatable_fields" {
  description = "Arguments that change in place. Three is more than any sibling in this family, where only `description` updates -- and one of the three is the destructive copy mode."
  value       = ["copy_mode", "agent_name", "description"]
}

output "the_id_is_built_only_from_force_new_fields" {
  description = "Constant true, and a clean result rather than a warning. The Resource ID is derived from the project's ID and this job's name, and both are force-new -- so no edit can make the provider compute an ID that differs from the one in state."
  value       = true
}

output "replacing_the_parent_project_destroys_this_job_definition" {
  description = "Constant true, and the cascade runs two levels. Both of the project's non-description arguments are force-new, so editing either replaces the project and destroys this job. One level further up, replacing the MOVER destroys the project and, with it, this. The destroy frequently appears in a different configuration from the one that caused it."
  value       = true
}

output "the_name_rule_is_shared_with_the_project_and_both_endpoints_but_not_the_agent" {
  description = "Constant true. This resource, the project, the source endpoint and the target endpoint all validate `name` against the same regex -- 1 to 64 characters, beginning with a letter or digit, then letters, digits, hyphens and underscores. The AGENT alone applies no pattern. Four agree and one differs, which is the worst shape for an assumption: three agreeing examples make the exception look like the rule."
  value       = true
}

output "create_refuses_an_existing_job_definition" {
  description = "Constant true by default. The create reads first and returns a requires-import error if a job definition of this name already exists in the project, rather than overwriting it."
  value       = true
}

output "the_import_guard_can_be_disabled_by_a_provider_feature" {
  description = "Constant true. That guard is wrapped in a provider feature flag the CALLER configures in its own features block, and a module cannot see or override it. With the flag set, a create silently adopts an existing job definition instead of refusing."
  value       = true
}

output "all_configured_fields_are_read_back_so_drift_is_detectable" {
  description = "Constant true. The read returns the source and target names, the copy mode, both sub-paths, the agent name and the description, so every argument this module sets is compared against reality on refresh -- including the copy mode, which means a mode changed outside Terraform does show up."
  value       = true
}

output "the_delete_polls_for_completion" {
  description = "Constant true. The delete waits for the service to finish rather than returning as soon as the request is accepted, so the delete timeout is a real deadline and a destroy does not race a following create of the same name."
  value       = true
}

output "all_four_timeouts_are_honoured_here" {
  description = "Constant true. Create, read, update and delete each declare their own deadline -- 30 minutes, 5 minutes, 30 minutes and 30 minutes. None of them bounds a running copy, which this resource neither starts nor tracks."
  value       = true
}

output "fields_azure_returns_on_read" {
  description = "Fields the provider reads back from the service, and therefore where drift is detectable."
  value       = ["source_name", "target_name", "copy_mode", "source_sub_path", "target_sub_path", "agent_name", "description"]
}

output "this_resource_supports_no_azure_resource_tags" {
  description = "Constant true. The pinned schema exposes no tags argument and no location on this resource, confirmed field by field. Apply tagging policy to the storage mover, bearing in mind that Azure tags never cascade to children."
  value       = true
}
