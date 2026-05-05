# ─────────────────────────────────────────────
# Fila principal: recebe eventos da Step Function
# ─────────────────────────────────────────────
resource "aws_sqs_queue" "evento_step" {
  name                       = "sqs-evento-step"
  visibility_timeout_seconds = 120   # deve ser >= tempo máximo de processamento
  message_retention_seconds  = 86400 # 1 dia
  receive_wait_time_seconds  = 20    # long polling

  redrive_policy = jsonencode({
    deadLetterTargetArn = aws_sqs_queue.evento_step_dlq.arn
    maxReceiveCount     = 3
  })

  tags = {
    Environment = var.environment
    App         = var.app_name
    ManagedBy   = "terraform"
  }
}

# ─────────────────────────────────────────────
# Dead Letter Queue
# ─────────────────────────────────────────────
resource "aws_sqs_queue" "evento_step_dlq" {
  name                      = "sqs-evento-step-dlq"
  message_retention_seconds = 1209600 # 14 dias

  tags = {
    Environment = var.environment
    App         = var.app_name
    ManagedBy   = "terraform"
  }
}

# ─────────────────────────────────────────────
# Política da fila: permite que o Step Functions publique
# ─────────────────────────────────────────────
resource "aws_sqs_queue_policy" "evento_step" {
  queue_url = aws_sqs_queue.evento_step.id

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
        Resource = aws_sqs_queue.evento_step.arn
        Condition = {
          ArnEquals = {
            "aws:SourceArn" = aws_sfn_state_machine.evento_pessoa.arn
          }
        }
      }
    ]
  })
}
