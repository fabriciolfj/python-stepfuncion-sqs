output "state_machine_primeira_arn" {
  description = "ARN da State Machine"
  value       = aws_sfn_state_machine.primeira_sm.arn
}

output "state_machine_segunda_arn" {
  description = "ARN da State Machine"
  value       = aws_sfn_state_machine.segunda_sm.arn
}
