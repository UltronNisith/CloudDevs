output "dev_welcome_path" {
  description = "Where the dev copy wrote its welcome file."
  value       = module.dev_greeting.welcome_path
}

output "prod_welcome_path" {
  description = "Where the prod copy wrote its welcome file."
  value       = module.prod_greeting.welcome_path
}
