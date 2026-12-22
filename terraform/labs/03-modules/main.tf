terraform {
  required_version = ">= 1.5"

  required_providers {
    local = {
      source  = "hashicorp/local"
      version = "~> 2.5"
    }
    null = {
      source  = "hashicorp/null"
      version = "~> 3.2"
    }
  }
}

module "dev_greeting" {
  source = "./modules/greeting"

  greeting   = var.dev_greeting
  app_name   = "clouddevs"
  output_dir = "${var.output_dir}/dev"
}

module "prod_greeting" {
  source = "./modules/greeting"

  greeting   = var.prod_greeting
  app_name   = "clouddevs"
  output_dir = "${var.output_dir}/prod"
}
