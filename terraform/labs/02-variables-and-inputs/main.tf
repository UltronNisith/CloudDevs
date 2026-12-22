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

resource "local_file" "welcome" {
  content = join("\n", [
    var.greeting,
    "App: ${var.app_name}",
    "Environment: ${var.environment}",
    "Port: ${var.port}",
    "",
  ])
  filename = "${var.output_dir}/welcome.txt"
}

# The token is only a trigger here: it shows up as "(sensitive value)"
# in the plan, and it is stored in the state — see the README, step 5.
resource "null_resource" "with_token" {
  triggers = {
    api_token = var.api_token
  }
}
