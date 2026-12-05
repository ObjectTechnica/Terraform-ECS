output "logs_key_arn" {
  description = "ARN of the CMK for CloudWatch Logs, ECS Exec and SNS."
  value       = aws_kms_key.logs.arn
}

output "data_key_arn" {
  description = "ARN of the CMK for application data at rest."
  value       = aws_kms_key.data.arn
}
