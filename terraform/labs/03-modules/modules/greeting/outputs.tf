output "welcome_path" {
  description = "Where the welcome file was written."
  value       = local_file.welcome.filename
}

output "greeting" {
  description = "The greeting in the welcome file."
  value       = var.greeting
}
