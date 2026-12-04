mock_provider "azapi" {
  mock_data "azapi_resource" {}
  mock_data "azapi_client_config" {
    defaults = {
      subscription_resource_id = "/subscriptions/00000000-0000-0000-0000-000000000000"
    }
  }
}

variables {
  name             = "unit-test-transit-hub"
  parent_id        = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/test-rg/providers/Microsoft.Mission/communities/test-community"
  enable_telemetry = false
}

run "valid_expressroute" {
  command = plan

  variables {
    transit_option = {
      type = "ExpressRoute"
      params = {
        scaleUnits = 1
      }
    }
  }
}

run "valid_gateway" {
  command = plan

  variables {
    transit_option = {
      type = "Gateway"
      params = {
        scaleUnits = 1
      }
    }
  }
}

run "valid_peering" {
  command = plan

  variables {
    transit_option = {
      type = "Peering"
      params = {
        remoteVirtualNetworkId = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/test-rg/providers/Microsoft.Network/virtualNetworks/test-vnet"
      }
    }
  }
}

run "invalid_peering_bad_resource_id" {
  command = plan

  variables {
    transit_option = {
      type = "Peering"
      params = {
        remoteVirtualNetworkId = "invalid-resource-id"
      }
    }
  }

  expect_failures = [var.transit_option]
}

run "invalid_peering_missing_remote_vnet_id" {
  command = plan

  variables {
    transit_option = {
      type = "Peering"
      params = {
        remoteVirtualNetworkId = null
      }
    }
  }

  expect_failures = [var.transit_option]
}
