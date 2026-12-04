resource "azapi_resource" "this" {
  type      = "Microsoft.Mission/communities/transitHubs@2026-04-01"
  name      = var.name
  parent_id = var.parent_id
  location  = var.location
  tags      = var.tags

  body = {
    properties = {
      securityProvider = var.security_provider
      # state            = "string"
      transitOption = var.transit_option
    }
  }

  timeouts {
    # Hub may contain a Firewall which can easily take more than 30 minutes to deploy
    create = "2h"
    update = "2h"
    delete = "2h"
  }
}
