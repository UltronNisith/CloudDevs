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
  content  = "${var.greeting}\n"
  filename = "${var.output_dir}/welcome.txt"
}

# A null_resource creates nothing real. It is here so you can see a
# second resource in the plan and the state, and to show triggers:
# when a trigger value changes, Terraform replaces this resource.
resource "null_resource" "announce" {
  depends_on = [local_file.welcome]

  triggers = {
    greeting = var.greeting
  }
}
