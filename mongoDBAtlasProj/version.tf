terraform {
  required_version = ">= 1.11.0, < 2.0.0"

  required_providers {
    mongodbatlas = {
      source  = "mongodb/mongodbatlas"
      version = "2.19.0"
    }
  }
}
