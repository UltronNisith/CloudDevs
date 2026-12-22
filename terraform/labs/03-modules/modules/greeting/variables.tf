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

variable "output_dir" {
  description = "Where the welcome file is written."
  type        = string
}
