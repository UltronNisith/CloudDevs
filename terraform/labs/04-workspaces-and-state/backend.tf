terraform {
  # The backend is where the state notebook lives. "local" is the
  # default: a terraform.tfstate file next to your code. Lab 4 part 2
  # swaps this for the S3 backend in backend-s3.tf.example.
  backend "local" {
    path = "terraform.tfstate"
  }
}
