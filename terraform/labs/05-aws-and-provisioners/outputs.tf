output "instance_public_ip" {
  description = "The public IP of the web server."
  value       = aws_instance.web.public_ip
}

output "bucket_name" {
  description = "The name of the app bucket in the main region."
  value       = aws_s3_bucket.app.bucket
}

output "bucket_name_west" {
  description = "The name of the app bucket in us-west-2."
  value       = aws_s3_bucket.app_west.bucket
}
