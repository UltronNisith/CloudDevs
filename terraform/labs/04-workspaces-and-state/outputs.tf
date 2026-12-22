output "welcome_path" {
  description = "Where this workspace's welcome file was written."
  value       = local_file.welcome.filename
}

output "workspace" {
  description = "The workspace this run is for."
  value       = terraform.workspace
}

output "pet_name" {
  description = "The random pet name for this workspace."
  value       = random_pet.name.id
}
