variable "security_provider" {
  type        = string
  description = "The security provider for the transit hub."
  nullable    = false
  default     = "None"

  validation {
    condition     = var.security_provider == "AzureFirewall" || var.security_provider == "None"
    error_message = "Security provider must be one of 'AzureFirewall' or 'None'."
  }
}

variable "transit_option" {
  type = object({
    params = object({
      remoteVirtualNetworkId = optional(string, null)
      scaleUnits             = optional(number, 0)
    })
    type = string
  })
  description = "The transit option configuration for the transit hub."
  nullable    = false

  validation {
    condition     = var.transit_option.type == "ExpressRoute" || var.transit_option.type == "Gateway" || var.transit_option.type == "Peering"
    error_message = "The transit option type must be one of 'ExpressRoute', 'Gateway', or 'Peering'."
  }

  validation {
    condition     = !(var.transit_option.type == "ExpressRoute" || var.transit_option.type == "Gateway") || var.transit_option.params.scaleUnits > 0
    error_message = "If the transit option is 'ExpressRoute' or 'Gateway', the scale units must be greater than 0."
  }

  validation {
    condition     = !(var.transit_option.type == "Peering") || (var.transit_option.params.remoteVirtualNetworkId != null && can(provider::azapi::parse_resource_id("Microsoft.Network/virtualNetworks", var.transit_option.params.remoteVirtualNetworkId)))
    error_message = "If the transit option is 'Peering', a valid virtual network resource ID must be specified as the remote virtual network ID."
  }
}
