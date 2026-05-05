output "state_machine_arn" {
  description = "ARN da State Machine"
  value       = aws_sfn_state_machine.evento_pessoa.arn
}

output "state_machine_name" {
  description = "Nome da State Machine"
  value       = aws_sfn_state_machine.evento_pessoa.name
}

output "sqs_queue_url" {
  description = "URL da fila SQS principal"
  value       = aws_sqs_queue.evento_step.url
}

output "sqs_queue_arn" {
  description = "ARN da fila SQS principal"
  value       = aws_sqs_queue.evento_step.arn
}

output "sqs_dlq_url" {
  description = "URL da Dead Letter Queue"
  value       = aws_sqs_queue.evento_step_dlq.url
}

output "python_app_role_arn" {
  description = "ARN da role IAM para a app Python"
  value       = aws_iam_role.python_app_role.arn
}
