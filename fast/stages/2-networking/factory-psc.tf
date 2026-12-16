/**
 * Copyright 2026 Google LLC
 *
 * Licensed under the Apache License, Version 2.0 (the "License");
 * you may not use this file except in compliance with the License.
 * You may obtain a copy of the License at
 *
 *      http://www.apache.org/licenses/LICENSE-2.0
 *
 * Unless required by applicable law or agreed to in writing, software
 * distributed under the License is distributed on an "AS IS" BASIS,
 * WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
 * See the License for the specific language governing permissions and
 * limitations under the License.
 */

# tfdoc:file:description PSC endpoints factory.

locals {
  _ctx_vpc_addresses = merge(
    local.ctx.addresses,
    local.ctx_addresses.internal,
    local.ctx_addresses.psc
  )
  _psc_address_links = merge(
    {
      for k, v in local._psc_global_apis :
      "_psc/${v.vpc_key}/global_apis/${v.key}" => (
        google_compute_global_address.psc_global_apis[k].self_link
      ) if v.address_create
    },
    {
      for k, v in local._psc_published_services :
      "_psc/${v.vpc_key}/published_services/${v.key}" => (
        google_compute_address.psc_published_services[k].self_link
      ) if v.address_create
    },
    {
      for k, v in local._psc_regional_apis :
      "_psc/${v.vpc_key}/regional_apis/${v.key}" => (
        google_compute_address.psc_regional_apis[k].id
      ) if v.address_create
    }
  )
  _psc_ctx = {
    addresses = {
      for k, v in local._ctx_vpc_addresses : "$addresses:${k}" => v
    }
    locations = {
      for k, v in local.ctx.locations : "$locations:${k}" => v
    }
    networks = {
      for k, v in local.ctx_vpcs.self_links : "$networks:${k}" => v
    }
    project_ids = {
      for k, v in local.ctx_projects.project_ids : "$project_ids:${k}" => v
    }
    subnets = {
      for k, v in local.ctx_vpcs.subnets_by_vpc : "$subnets:${k}" => v
    }
  }
  _psc_global_apis = merge([
    for vpc_key, vpc in local._psc_vpcs : {
      for k, v in vpc.global_apis : "${vpc_key}/${k}" => {
        address        = v.address
        address_create = try(v.address_create, true)
        description    = try(v.description, null)
        key            = k
        labels         = try(v.labels, null)
        name           = try(v.name, null)
        network        = v.network
        project_id     = vpc.project_id
        vpc_key        = vpc_key
      }
    }
  ]...)
  _psc_published_services = merge([
    for vpc_key, vpc in local._psc_vpcs : {
      for k, v in vpc.published_services : "${vpc_key}/${k}" => {
        address        = try(v.address, null)
        address_create = try(v.address_create, true)
        description    = try(v.description, null)
        key            = k
        labels         = try(v.labels, null)
        name           = try(v.name, null)
        project_id     = vpc.project_id
        region         = v.region
        subnetwork     = v.subnetwork
        vpc_key        = vpc_key
      }
    }
  ]...)
  _psc_regional_apis = merge([
    for vpc_key, vpc in local._psc_vpcs : {
      for k, v in vpc.regional_apis : "${vpc_key}/${k}" => {
        address        = try(v.address, null)
        address_create = try(v.address_create, true)
        description    = try(v.description, null)
        key            = k
        labels         = try(v.labels, null)
        name           = try(v.name, null)
        project_id     = vpc.project_id
        region         = v.region
        subnetwork     = v.subnetwork
        vpc_key        = vpc_key
      }
    }
  ]...)
  # Use merge(try(..., null)) rather than coalesce(obj, {}) so heterogeneous
  # yamldecode() objects (different optional keys) do not fail type
  # unification, missing or null blocks become {}, and non-map values error.
  _psc_vpcs = {
    for k, v in local.vpcs : k => {
      global_apis        = merge(try(v.psc_endpoints.global_apis, null))
      project_id         = v.project_id
      published_services = merge(try(v.psc_endpoints.published_services, null))
      regional_apis      = merge(try(v.psc_endpoints.regional_apis, null))
    } if length(v.psc_endpoints) > 0
  }
  ctx_all_addresses = merge(
    local.ctx_psc_and_vpc_addresses,
    local.ctx_nva.ilb_addresses
  )
  ctx_psc_and_vpc_addresses = merge(
    local._ctx_vpc_addresses,
    local.ctx_psc_endpoints
  )
  # PSC addresses live outside module.vpc-psc-endpoints: iterating over or
  # dynamically indexing a for_each module binds local.ctx_psc_endpoints to
  # module.vpc-psc-endpoints (close), pulling all PSC endpoints into every
  # downstream consumer (see issue #4515).
  ctx_psc_endpoints = merge(
    {
      for k, v in local._psc_global_apis :
      "${v.vpc_key}/global_apis/${v.key}" => (
        v.address_create
        ? google_compute_global_address.psc_global_apis[k].address
        : (
          v.address == null
          ? null
          : lookup(local._psc_ctx.addresses, v.address, v.address)
        )
      )
    },
    {
      for k, v in local._psc_published_services :
      "${v.vpc_key}/published_services/${v.key}" => (
        v.address_create
        ? google_compute_address.psc_published_services[k].address
        : (
          v.address == null
          ? null
          : lookup(local._psc_ctx.addresses, v.address, v.address)
        )
      )
    },
    {
      for k, v in local._psc_regional_apis :
      "${v.vpc_key}/regional_apis/${v.key}" => (
        v.address_create
        ? google_compute_address.psc_regional_apis[k].address
        : (
          v.address == null
          ? null
          : lookup(local._psc_ctx.addresses, v.address, v.address)
        )
      )
    }
  )
}

# Declared inline on the default google provider rather than via
# modules/net-address to keep zero-diff moved blocks from v61.0.0
# (net-address uses google-beta on internal_addresses) and avoid
# internal_addresses output key collisions on address.name.

resource "google_compute_global_address" "psc_global_apis" {
  for_each = {
    for k, v in local._psc_global_apis : k => v if v.address_create
  }
  project = lookup(
    local._psc_ctx.project_ids, each.value.project_id, each.value.project_id
  )
  name = coalesce(each.value.name, each.value.key)
  address = lookup(
    local._psc_ctx.addresses, each.value.address, each.value.address
  )
  address_type = "INTERNAL"
  description  = coalesce(each.value.description, "Terraform managed.")
  labels       = each.value.labels
  purpose      = "PRIVATE_SERVICE_CONNECT"
  network = lookup(
    local._psc_ctx.networks, each.value.network, each.value.network
  )
}

resource "google_compute_address" "psc_published_services" {
  for_each = {
    for k, v in local._psc_published_services : k => v if v.address_create
  }
  project = lookup(
    local._psc_ctx.project_ids, each.value.project_id, each.value.project_id
  )
  name = coalesce(each.value.name, each.value.key)
  address = (
    each.value.address == null
    ? null
    : lookup(local._psc_ctx.addresses, each.value.address, each.value.address)
  )
  address_type = "INTERNAL"
  description  = coalesce(each.value.description, "Terraform managed.")
  labels       = each.value.labels
  region = lookup(
    local._psc_ctx.locations, each.value.region, each.value.region
  )
  subnetwork = lookup(
    local._psc_ctx.subnets, each.value.subnetwork, each.value.subnetwork
  )
}

resource "google_compute_address" "psc_regional_apis" {
  for_each = {
    for k, v in local._psc_regional_apis : k => v if v.address_create
  }
  project = lookup(
    local._psc_ctx.project_ids, each.value.project_id, each.value.project_id
  )
  name = coalesce(each.value.name, each.value.key)
  address = (
    each.value.address == null
    ? null
    : lookup(local._psc_ctx.addresses, each.value.address, each.value.address)
  )
  address_type = "INTERNAL"
  description  = coalesce(each.value.description, "Terraform managed.")
  labels       = each.value.labels
  region = lookup(
    local._psc_ctx.locations, each.value.region, each.value.region
  )
  subnetwork = lookup(
    local._psc_ctx.subnets, each.value.subnetwork, each.value.subnetwork
  )
}

module "vpc-psc-endpoints" {
  source     = "../../../modules/net-psc-endpoint"
  for_each   = local._psc_vpcs
  project_id = each.value.project_id
  global_apis = {
    for k, v in each.value.global_apis : k => merge(v, {
      address = (
        local._psc_global_apis["${each.key}/${k}"].address_create
        ? "$addresses:_psc/${each.key}/global_apis/${k}"
        : v.address
      )
      address_create = false
    })
  }
  published_services = {
    for k, v in each.value.published_services : k => merge(v, {
      address = (
        local._psc_published_services["${each.key}/${k}"].address_create
        ? "$addresses:_psc/${each.key}/published_services/${k}"
        : try(v.address, null)
      )
      address_create = false
    })
  }
  regional_apis = {
    for k, v in each.value.regional_apis : k => merge(v, {
      address = (
        local._psc_regional_apis["${each.key}/${k}"].address_create
        ? "$addresses:_psc/${each.key}/regional_apis/${k}"
        : try(v.address, null)
      )
      address_create = false
    })
  }
  context = {
    addresses = merge(
      local._ctx_vpc_addresses,
      local._psc_address_links
    )
    locations           = local.ctx.locations
    networks            = local.ctx_vpcs.self_links
    project_ids         = local.ctx_projects.project_ids
    service_attachments = local.ctx.service_attachments
    subnets             = local.ctx_vpcs.subnets_by_vpc
  }
}
