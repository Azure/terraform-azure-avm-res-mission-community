terraform {
  required_version = "~> 1.5"

  required_providers {
    azapi = {
      source  = "azure/azapi"
      version = "~> 2.14"
    }
  }
}

provider "azurerm" {
  features {}
}

variable "approver_entra_id" {
  type = string
}

# This ensures we have unique CAF compliant names for our resources.
module "naming" {
  source  = "Azure/avm-utl-naming/azure"
  version = "0.2.0"

  custom_override_file = "${path.module}/../naming-overrides.json"
  instance             = 1
  instance_format      = "%02d"
  naming_template_variables = {
    environment = "test"
    location    = var.location
  }
  naming_templates = {
    name = "$${prefix[0]}$${separator}$${environment}$${separator}$${slug}$${separator}$${location}$${separator}$${instance}"
  }
  prefix        = ["avmcmt"]
  unique_length = 0
}

# This is required for resource modules
resource "azapi_resource" "rg" {
  location = var.location # Only limited regions are supported, so hardcoding this
  name     = module.naming.names_by_azure_type["Microsoft.Resources/resourceGroups"].resource_group.name
  type     = "Microsoft.Resources/resourceGroups@2025-04-01"
}

resource "azapi_resource" "log_analytics_ws" {
  location  = var.location
  name      = module.naming.names_by_azure_type["Microsoft.OperationalInsights/workspaces"].operational_insights_workspace.name
  parent_id = azapi_resource.rg.id
  type      = "Microsoft.OperationalInsights/workspaces@2025-07-01"
}

resource "azapi_resource" "vnet" {
  location  = var.location
  name      = module.naming.names_by_azure_type["Microsoft.Network/virtualNetworks"].virtual_network.name
  parent_id = azapi_resource.rg.id
  type      = "Microsoft.Network/virtualNetworks@2026-03-01"
  body = {
    properties = {
      addressSpace = {
        addressPrefixes = ["10.100.0.0/16"]
      }
    }
  }
}

# This is the module call
module "test" {
  source = "../../"

  address_spaces = ["10.0.0.0/16"]
  location       = azapi_resource.rg.location
  name           = module.naming.names_by_azure_type["Microsoft.Mission/communities"].community.name
  parent_id      = azapi_resource.rg.id
  approval_settings = {
    connectionCreation = {
      approvalPolicy           = "Required"
      minimumApproversRequired = 1
      mandatoryApprovers = [
        {
          approverEntraId = var.approver_entra_id
        }
      ]
    }
  }
  dedicated_hubs = {
    hub1 = {
      name        = "test-hub"
      designation = "Pooled"
      # Uses the Community location
    }
    hub2 = {
      name        = "another-hub"
      location    = "eastus"
      designation = "Reserved"
    }
  }
  enable_telemetry = var.enable_telemetry
  firewall_sku     = "Standard"
  governed_service_list = [
    {
      enforcement  = "Enabled"
      option       = "Deny"
      policyAction = "Enforce"
      serviceId    = "AKS"
    },
    {
      enforcement  = "Enabled"
      option       = "Allow"
      policyAction = "Enforce"
      serviceId    = "AppService"
    },
    {
      enforcement  = "Enabled"
      option       = "Allow"
      policyAction = "Enforce"
      serviceId    = "ContainerRegistry"
    },
    {
      enforcement  = "Disabled"
      option       = "ExceptionOnly"
      policyAction = "AuditOnly"
      serviceId    = "CosmosDB"
    },
    {
      enforcement  = "Enabled"
      option       = "Allow"
      policyAction = "Enforce"
      serviceId    = "KeyVault"
    },
    {
      enforcement  = "Enabled"
      option       = "Allow"
      policyAction = "Enforce"
      serviceId    = "MicrosoftSQL"
    },
    {
      enforcement  = "Enabled"
      option       = "Allow"
      policyAction = "Enforce"
      serviceId    = "PostgreSQL"
    },
    {
      enforcement  = "Enabled"
      option       = "Allow"
      policyAction = "Enforce"
      serviceId    = "ServiceBus"
    },
    {
      enforcement  = "Enabled"
      option       = "Allow"
      policyAction = "Enforce"
      serviceId    = "Storage"
    },
    {
      enforcement  = "Enabled"
      option       = "NotApplicable"
      policyAction = "Enforce"
      serviceId    = "Monitoring"
    },
    {
      enforcement  = "Enabled"
      option       = "Allow"
      policyAction = "Enforce"
      serviceId    = "AzureFirewalls"
    },
    {
      enforcement  = "Enabled"
      option       = "Allow"
      policyAction = "Enforce"
      serviceId    = "Insights"
    },
    {
      enforcement  = "Enabled"
      option       = "Allow"
      policyAction = "Enforce"
      serviceId    = "Logic"
    },
    {
      enforcement  = "Enabled"
      option       = "Allow"
      policyAction = "Enforce"
      serviceId    = "PrivateDNSZones"
    },
    {
      enforcement  = "Enabled"
      option       = "Allow"
      policyAction = "Enforce"
      serviceId    = "DataConnectors"
    },
    {
      enforcement  = "Enabled"
      option       = "NotApplicable"
      policyAction = "Enforce"
      serviceId    = "AzureLocal"
    },
  ]
  maintenance_mode_configuration = {
    mode          = "General"
    justification = "Governance"
    principals = [
      {
        id   = "861bff28-2d07-4861-a058-cfbe5e7f04ed"
        type = "User"
      }
    ]
  }
  monitoring_settings = {
    diagnosticDestinations = [
      {
        destinationType           = "CustomWorkspace"
        customWorkspaceResourceId = lower(azapi_resource.log_analytics_ws.id)
        diagnosticSettingsName    = "custom-workspace"
      }
    ]
    flowLogDestination = {
      destinationType = "CommunityWorkspace"
    }
  }
  transit_hubs = {
    express_route = {
      name              = "expressroute-hub"
      security_provider = "AzureFirewall"
      transit_option = {
        type = "ExpressRoute"
        params = {
          scaleUnits = 1
        }
      }
    }
    gateway = {
      name              = "gateway-hub"
      security_provider = "None"
      location          = "centralus"
      transit_option = {
        type = "Gateway"
        params = {
          scaleUnits = 2
        }
      }
    }
    peering = {
      name              = "peering-hub"
      security_provider = "None"
      transit_option = {
        type = "Peering"
        params = {
          remoteVirtualNetworkId = azapi_resource.vnet.id
        }
      }
    }
  }
}
