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
    random = {
      source  = "hashicorp/random"
      version = "~> 3.6"
    }
  }
}

# A random pet name, kept stable per workspace: the keepers say
# "only make a new name when the workspace changes".
resource "random_pet" "name" {
  keepers = {
    workspace = terraform.workspace
  }
}

resource "local_file" "welcome" {
  content = join("\n", [
    var.greeting,
    "Workspace: ${terraform.workspace}",
    "Pet name: ${random_pet.name.id}",
    "",
  ])
  filename = "${var.output_dir}/${terraform.workspace}-welcome.txt"
}

resource "null_resource" "announce" {
  depends_on = [local_file.welcome]

  triggers = {
    workspace = terraform.workspace
  }
}
