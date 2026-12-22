terraform {
  required_version = ">= 1.5"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.6"
    }
    null = {
      source  = "hashicorp/null"
      version = "~> 3.2"
    }
  }
}

# The main provider: region and profile both come from variables.
# Leave aws_profile empty (null) to use the default credential chain:
# AWS_ACCESS_KEY_ID / AWS_SECRET_ACCESS_KEY, then the "default" profile,
# then the machine's IAM role.
provider "aws" {
  region  = var.aws_region
  profile = var.aws_profile
}

# A second provider of the same kind, for another region.
# Resources use it with: provider = aws.us_west
provider "aws" {
  alias   = "us_west"
  region  = "us-west-2"
  profile = var.aws_profile
}
