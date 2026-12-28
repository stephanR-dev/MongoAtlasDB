output "project_id" {
  description = "ID of the isolated MongoDB Atlas project."
  value       = mongodbatlas_project.lab.id
}

output "cluster_name" {
  description = "Name of the MongoDB Atlas cluster."
  value       = mongodbatlas_advanced_cluster.lab.name
}

output "connection_string_srv" {
  description = "MongoDB SRV URL without database credentials."
  value       = mongodbatlas_advanced_cluster.lab.connection_strings[0].standard_srv
}

output "database_name" {
  description = "Name of the application database."
  value       = var.database_name
}

output "database_username" {
  description = "Name of the scoped application database user."
  value       = mongodbatlas_database_user.app.username
}
