resource "mongodbatlas_project" "lab" {
  org_id = var.atlas_org_id
  name   = var.project_name
}

# Atlas provisions and operates this MongoDB replica set on shared AWS infrastructure.
# M0 is intentionally fixed: this lab does not provision dedicated paid instances.
resource "mongodbatlas_advanced_cluster" "lab" {
  project_id   = mongodbatlas_project.lab.id
  name         = var.cluster_name
  cluster_type = "REPLICASET"

  replication_specs = [
    {
      region_configs = [
        {
          electable_specs = {
            instance_size = "M0"
          }
          provider_name         = "TENANT"
          backing_provider_name = "AWS"
          region_name           = var.atlas_region
          priority              = 7
        }
      ]
    }
  ]
}

# Explicit allowlist of public client addresses; no internet-wide access.
resource "mongodbatlas_project_ip_access_list" "client" {
  for_each = var.allowed_ipv4_cidrs

  project_id = mongodbatlas_project.lab.id
  cidr_block = each.value
  comment    = "Portfolio lab client"
}

# A separate SCRAM database user with database- and cluster-scoped access.
resource "mongodbatlas_database_user" "app" {
  project_id         = mongodbatlas_project.lab.id
  username           = var.database_username
  auth_database_name = "admin"

  # Provider 2.19+ and Terraform 1.11+ support write-only passwords.
  password_wo         = var.database_password
  password_wo_version = var.database_password_version

  roles {
    role_name     = "readWrite"
    database_name = var.database_name
  }

  scopes {
    name = mongodbatlas_advanced_cluster.lab.name
    type = "CLUSTER"
  }
}
