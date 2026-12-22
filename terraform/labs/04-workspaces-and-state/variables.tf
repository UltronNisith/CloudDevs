variable "greeting" {
  description = "The greeting written into the welcome file."
  type        = string
  default     = "Hello from Terraform!"
}

variable "output_dir" {
  description = "Where the welcome files are written."
  type        = string
  default     = "/tmp/clouddevs-terraform"
}
