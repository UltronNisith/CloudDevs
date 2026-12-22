variable "dev_greeting" {
  description = "The greeting for the dev copy of the module."
  type        = string
  default     = "Hello from dev!"
}

variable "prod_greeting" {
  description = "The greeting for the prod copy of the module."
  type        = string
  default     = "Hello from prod!"
}

variable "output_dir" {
  description = "The folder the module copies write under."
  type        = string
  default     = "/tmp/clouddevs-terraform"
}
