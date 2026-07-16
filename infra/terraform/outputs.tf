output "alb_dns_name" {
  value = aws_lb.app.dns_name
}

output "artifact_bucket" {
  value = aws_s3_bucket.artifacts.bucket
}

output "asg_name" {
  value = aws_autoscaling_group.app.name
}
