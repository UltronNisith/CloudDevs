resource "local_file" "welcome" {
  content = join("\n", [
    var.greeting,
    "App: ${var.app_name}",
    "",
  ])
  filename = "${var.output_dir}/welcome.txt"
}

resource "null_resource" "announce" {
  depends_on = [local_file.welcome]

  triggers = {
    greeting = var.greeting
  }
}
