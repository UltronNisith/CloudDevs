variable "greeting" {
  description = "The greeting written into the welcome file."
  type        = string
  default     = "Hello from Terraform!"
}

variable "app_name" {
  description = "The name of the app, shown in the welcome file."
  type        = string
  default     = "clouddevs"
}

variable "port" {
  description = "The port the app runs on."
  type        = number
  default     = 8000

  validation {
    condition     = var.port >= 1 && var.port <= 65535
    error_message = "The port must be between 1 and 65535."
  }
}

variable "environment" {
  description = "Which environment this is: dev, staging or prod."
  type        = string
  default     = "dev"

  validation {
    condition     = contains(["dev", "staging", "prod"], var.environment)
    error_message = "The environment must be dev, staging or prod."
  }
}

variable "api_token" {
  description = "A secret token. Sensitive: Terraform never prints it, but it is still stored in the state file — see the README."
  type        = string
  default     = ""
  sensitive   = true
}

variable "output_dir" {
  description = "Where the welcome file is written."
  type        = string
  default     = "/tmp/clouddevs-terraform"
}
