# ─────────────────────────────────────────────
# Definição da State Machine (ASL)
# Autoria em YAML → convertida para JSON pelo Terraform
# O Step Functions só aceita JSON; o yamldecode faz a ponte
# ─────────────────────────────────────────────
locals {
  state_machine_definition = jsonencode(
    yamldecode(
      templatefile("${path.module}/state_machine.yml", {
        sqs_queue_url = aws_sqs_queue.evento_step.url
      })
    )
  )
}

resource "aws_sfn_state_machine" "evento_pessoa" {
  name     = "sf-${var.app_name}-${var.environment}"
  role_arn = aws_iam_role.stepfunctions_role.arn

  definition = local.state_machine_definition

  # Logging opcional — recomendado para debug
  logging_configuration {
    log_destination        = "${aws_cloudwatch_log_group.stepfunctions.arn}:*"
    include_execution_data = true
    level                  = "ALL" # ERROR | FATAL | ALL
  }

  tags = {
    Environment = var.environment
    App         = var.app_name
    ManagedBy   = "terraform"
  }

  depends_on = [
    aws_iam_role_policy.stepfunctions_sqs,
    aws_cloudwatch_log_group.stepfunctions,
  ]
}

# ─────────────────────────────────────────────
# CloudWatch Log Group para a State Machine
# ─────────────────────────────────────────────
resource "aws_cloudwatch_log_group" "stepfunctions" {
  name              = "/aws/states/sf-${var.app_name}-${var.environment}"
  retention_in_days = 30

  tags = {
    Environment = var.environment
    App         = var.app_name
    ManagedBy   = "terraform"
  }
}

# Permissão adicional para o SF escrever no CloudWatch
resource "aws_iam_role_policy" "stepfunctions_logs" {
  name = "policy-sf-logs-${var.app_name}"
  role = aws_iam_role.stepfunctions_role.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "logs:CreateLogDelivery",
          "logs:CreateLogGroup",
          "logs:CreateLogStream",
          "logs:DescribeLogGroups",
          "logs:DescribeLogStreams",
          "logs:DescribeResourcePolicies",
          "logs:GetLogDelivery",
          "logs:ListLogDeliveries",
          "logs:PutLogEvents",
          "logs:PutResourcePolicy",
          "logs:UpdateLogDelivery"
        ]
        Resource = "*"
      }
    ]
  })
}
