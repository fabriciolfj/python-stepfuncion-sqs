# ─────────────────────────────────────────────
# Fila primeira
# ─────────────────────────────────────────────
resource "aws_sqs_queue" "evento_primeira_step" {
  name                       = "sqs-evento-primeira-step"
  visibility_timeout_seconds = 120   # deve ser >= tempo máximo de processamento
  message_retention_seconds  = 86400 # 1 dia
  receive_wait_time_seconds  = 20    # long polling

  tags = {
    Environment = var.environment
    App         = var.app_name
    ManagedBy   = "terraform"
  }
}



resource "aws_sqs_queue_policy" "evento_primeira_step" {
  queue_url = aws_sqs_queue.evento_primeira_step.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "AllowStepFunctionsPublish"
        Effect = "Allow"
        Principal = {
          Service = "states.amazonaws.com"
        }
        Action   = "sqs:SendMessage"
        Resource = aws_sqs_queue.evento_primeira_step.arn
      }
    ]
  })
}


# ─────────────────────────────────────────────
# Fila segunda
# ─────────────────────────────────────────────
resource "aws_sqs_queue" "evento_segunda_step" {
  name                       = "sqs-evento-segunda-step"
  visibility_timeout_seconds = 120   # deve ser >= tempo máximo de processamento
  message_retention_seconds  = 86400 # 1 dia
  receive_wait_time_seconds  = 20    # long polling

  tags = {
    Environment = var.environment
    App         = var.app_name
    ManagedBy   = "terraform"
  }
}



resource "aws_sqs_queue_policy" "evento_segunda_step" {
  queue_url = aws_sqs_queue.evento_segunda_step.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "AllowStepFunctionsPublish"
        Effect = "Allow"
        Principal = {
          Service = "states.amazonaws.com"
        }
        Action   = "sqs:SendMessage"
        Resource = aws_sqs_queue.evento_segunda_step.arn
      }
    ]
  })
}
