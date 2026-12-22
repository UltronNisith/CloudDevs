variable "aws_region" {
  description = "The AWS region to create things in."
  type        = string
  default     = "ap-northeast-1"
}

variable "aws_profile" {
  description = "The AWS profile to use (a name in ~/.aws/credentials). Leave empty to use the default credential chain."
  type        = string
  default     = null
}

variable "instance_type" {
  description = "The EC2 instance type for the web server."
  type        = string
  default     = "t2.micro"
}

variable "key_name" {
  description = "The name of an existing EC2 key pair, for SSH access to the instance."
  type        = string
  default     = ""
}

variable "ssh_key_path" {
  description = "The private key file matching the key pair (pathexpand understands ~)."
  type        = string
  default     = "~/.ssh/id_ed25519"
}

variable "environment" {
  description = "Which environment this is: dev, staging or prod."
  type        = string
  default     = "dev"
}

variable "db_password" {
  description = "A database password, if the setup needs one. Sensitive: never printed, never committed — see the README for the four ways to pass it in."
  type        = string
  default     = ""
  sensitive   = true
}
