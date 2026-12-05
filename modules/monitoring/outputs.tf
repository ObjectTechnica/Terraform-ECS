output "alarm_topic_arn" {
  description = "SNS topic receiving alarm notifications."
  value       = aws_sns_topic.alarms.arn
}
