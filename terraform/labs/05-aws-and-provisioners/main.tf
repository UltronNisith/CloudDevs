# Find the newest Ubuntu 22.04 image in the region. A data source reads
# information without creating anything.
data "aws_ami" "ubuntu" {
  most_recent = true
  owners      = ["099720109477"] # Canonical (Ubuntu)

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd/ubuntu-jammy-22.04-amd64-server-*"]
  }
}

resource "random_pet" "bucket_suffix" {
  length = 2
}

# A bucket in the main region (Tokyo by default).
resource "aws_s3_bucket" "app" {
  bucket = "clouddevs-app-${random_pet.bucket_suffix.id}"

  tags = {
    Name        = "clouddevs-app"
    Environment = var.environment
  }
}

# The same bucket again, in Oregon, through the aliased provider.
resource "aws_s3_bucket" "app_west" {
  provider = aws.us_west
  bucket   = "clouddevs-app-west-${random_pet.bucket_suffix.id}"

  tags = {
    Name        = "clouddevs-app-west"
    Environment = var.environment
  }
}

resource "aws_instance" "web" {
  ami           = data.aws_ami.ubuntu.id
  instance_type = var.instance_type
  key_name      = var.key_name

  tags = {
    Name        = "clouddevs-web"
    Environment = var.environment
  }

  # How Terraform connects to the server for remote-exec.
  connection {
    type        = "ssh"
    user        = "ubuntu"
    host        = self.public_ip
    private_key = file(pathexpand(var.ssh_key_path))
  }

  # Runs ON the server, while it is being created. Provisioners are a
  # last resort — user_data or Ansible is usually better — but they are
  # the quickest way to run a command on a fresh machine.
  provisioner "remote-exec" {
    inline = [
      "echo 'Hello from remote-exec' > /tmp/hello.txt",
      "sudo apt-get update -y",
    ]
  }

  # Runs on YOUR computer, while the instance is being created.
  provisioner "local-exec" {
    command = "echo 'Instance ${self.public_ip} created at $(date -u +%Y-%m-%dT%H:%M:%SZ)' >> deploy.log"
  }
}

# A local-exec that runs after the instance exists, announcing the deploy.
resource "null_resource" "announce" {
  depends_on = [aws_instance.web]

  provisioner "local-exec" {
    command = "echo 'Deployed clouddevs-web to ${aws_instance.web.public_ip}'"
  }
}
