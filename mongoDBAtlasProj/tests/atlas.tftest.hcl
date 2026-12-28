# Terraform 1.7+ mock providers: no credentials or real Atlas API changes.
mock_provider "mongodbatlas" {}

variables {
  atlas_org_id       = "0123456789abcdef01234567"
  allowed_ipv4_cidrs = ["203.0.113.42/32"]
  database_password  = "test-only-fake-password-2026"
}

run "lab_configuration" {
  command = plan

  assert {
    condition     = mongodbatlas_project.lab.org_id == var.atlas_org_id
    error_message = "The new project must belong to the requested organization."
  }

  assert {
    condition = (
      mongodbatlas_advanced_cluster.lab.cluster_type == "REPLICASET" &&
      mongodbatlas_advanced_cluster.lab.replication_specs[0].region_configs[0].electable_specs.instance_size == "M0" &&
      mongodbatlas_advanced_cluster.lab.replication_specs[0].region_configs[0].backing_provider_name == "AWS"
    )
    error_message = "The lab must use an M0 replica set backed by AWS."
  }

  assert {
    condition     = mongodbatlas_project_ip_access_list.client["203.0.113.42/32"].cidr_block == "203.0.113.42/32"
    error_message = "The specified client must be allowlisted."
  }

  assert {
    condition = (
      one(mongodbatlas_database_user.app.roles).role_name == "readWrite" &&
      one(mongodbatlas_database_user.app.roles).database_name == var.database_name
    )
    error_message = "The database user must have only the scoped application role."
  }
}

run "reject_open_network" {
  command = plan

  variables {
    allowed_ipv4_cidrs = ["0.0.0.0/0"]
  }

  expect_failures = [var.allowed_ipv4_cidrs]
}
