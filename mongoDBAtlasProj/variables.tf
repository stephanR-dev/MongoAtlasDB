variable "atlas_org_id" {
  description = "ID of the existing MongoDB Atlas organization."
  type        = string

  validation {
    condition     = can(regex("^[0-9a-fA-F]{24}$", var.atlas_org_id))
    error_message = "Use a 24-character hexadecimal Atlas organization ID."
  }
}

variable "project_name" {
  description = "Name of the new, isolated Atlas project."
  type        = string
  default     = "mongodb-atlas-lab"

  validation {
    condition     = can(regex("^[a-zA-Z0-9][a-zA-Z0-9_.-]{0,63}$", var.project_name))
    error_message = "Use 1–64 letters, digits, dots, underscores or hyphens; start with a letter or digit."
  }
}

variable "cluster_name" {
  description = "Name of the free-tier MongoDB cluster."
  type        = string
  default     = "portfolio-cluster"

  validation {
    condition     = can(regex("^[a-zA-Z0-9][a-zA-Z0-9-]{0,21}[a-zA-Z0-9]$", var.cluster_name))
    error_message = "Use 2–23 letters, digits or hyphens; begin and end with a letter or digit."
  }
}

variable "atlas_region" {
  description = "Atlas AWS region that supports M0 clusters (not an AWS region code)."
  type        = string
  default     = "EU_CENTRAL_1"

  validation {
    condition     = can(regex("^[A-Z]+(_[A-Z]+)*_[0-9]+$", var.atlas_region))
    error_message = "Use an Atlas region such as EU_CENTRAL_1 or US_EAST_1."
  }
}

variable "allowed_ipv4_cidrs" {
  description = "Public client IPv4 addresses in /32 CIDR notation. Broad network access is deliberately disallowed."
  type        = set(string)

  validation {
    condition = length(var.allowed_ipv4_cidrs) > 0 && alltrue([
      for cidr in var.allowed_ipv4_cidrs :
      can(cidrnetmask(cidr)) && try(tonumber(split("/", cidr)[1]) == 32, false)
    ])
    error_message = "Specify one or more valid IPv4 /32 addresses, never 0.0.0.0/0."
  }
}

variable "database_name" {
  description = "Application database; the database user has readWrite access only to this database."
  type        = string
  default     = "portfolio_demo"

  validation {
    condition = (
      can(regex("^[a-z][a-z0-9_]{0,62}$", var.database_name)) &&
      !contains(["admin", "local", "config"], var.database_name)
    )
    error_message = "Use a lowercase application database name, not admin, local or config."
  }
}

variable "database_username" {
  description = "Dedicated application database user."
  type        = string
  default     = "portfolio_app"

  validation {
    condition     = can(regex("^[a-zA-Z][a-zA-Z0-9_-]{0,63}$", var.database_username))
    error_message = "Use a simple username starting with a letter."
  }
}

variable "database_password" {
  description = "Database password supplied via TF_VAR_database_password, never committed to Git."
  type        = string
  sensitive   = true
  ephemeral   = true

  validation {
    condition     = length(var.database_password) >= 16 && length(var.database_password) <= 128
    error_message = "Use a strong database password of 16–128 characters."
  }
}

variable "database_password_version" {
  description = "Increment when rotating the write-only database password."
  type        = number
  default     = 1

  validation {
    condition     = var.database_password_version >= 1 && floor(var.database_password_version) == var.database_password_version
    error_message = "Password version must be a positive integer."
  }
}
