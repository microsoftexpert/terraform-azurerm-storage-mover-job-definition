###############################################################################
# One Storage Mover job definition: what is copied, from where, to where.
#
#   The keystone is named `this` per this module suite's standalone-module
#   convention. It hangs off the PROJECT, and references the endpoints and the
#   agent BY NAME -- none of which this resource creates or verifies.
###############################################################################

resource "azurerm_storage_mover_job_definition" "this" {
  name                     = var.name
  storage_mover_project_id = var.storage_mover_project_id

  source_name = var.source_name
  target_name = var.target_name

  copy_mode = var.copy_mode

  source_sub_path = var.source_sub_path
  target_sub_path = var.target_sub_path

  agent_name  = var.agent_name
  description = var.description

  dynamic "timeouts" {
    for_each = var.timeouts == null ? [] : [var.timeouts]
    content {
      create = try(timeouts.value.create, null)
      read   = try(timeouts.value.read, null)
      update = try(timeouts.value.update, null)
      delete = try(timeouts.value.delete, null)
    }
  }
}
