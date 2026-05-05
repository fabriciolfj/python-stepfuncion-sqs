# ─────────────────────────────────────────────
# IAM Role — Step Functions
# ─────────────────────────────────────────────
resource "aws_iam_role" "stepfunctions_role" {
  name = "role-sf-${var.app_name}-${var.environment}"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          Service = "states.amazonaws.com"
        }
        Action = "sts:AssumeRole"
      }
    ]
  })

  tags = {
    Environment = var.environment
    App         = var.app_name
    ManagedBy   = "terraform"
  }
}

resource "aws_iam_role_policy" "stepfunctions_sqs" {
  name = "policy-sf-sqs-${var.app_name}"
  role = aws_iam_role.stepfunctions_role.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "PublishToSQS"
        Effect = "Allow"
        Action = [
          "sqs:SendMessage"
        ]
        Resource = aws_sqs_queue.evento_step.arn
      }
    ]
  })
}

# ─────────────────────────────────────────────
# IAM Role — Python App (EC2, EKS, ECS ou local via profile)
# ─────────────────────────────────────────────
resource "aws_iam_role" "python_app_role" {
  name = "role-app-${var.app_name}-${var.environment}"

  # Ajuste o Principal conforme o runtime da app:
  # EC2 → "ec2.amazonaws.com"
  # Lambda → "lambda.amazonaws.com"
  # Para EKS com IRSA, remova assume_role_policy e use o módulo IRSA
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          Service = "ec2.amazonaws.com"
        }
        Action = "sts:AssumeRole"
      }
    ]
  })

  tags = {
    Environment = var.environment
    App         = var.app_name
    ManagedBy   = "terraform"
  }
}

resource "aws_iam_role_policy" "python_app_policy" {
  name = "policy-app-${var.app_name}"
  role = aws_iam_role.python_app_role.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      # Invocar a state machine
      {
        Sid    = "StartExecution"
        Effect = "Allow"
        Action = [
          "states:StartExecution"
        ]
        Resource = aws_sfn_state_machine.evento_pessoa.arn
      },
      # Consumir a fila SQS
      {
        Sid    = "ConsumeSQS"
        Effect = "Allow"
        Action = [
          "sqs:ReceiveMessage",
          "sqs:DeleteMessage",
          "sqs:GetQueueAttributes"
        ]
        Resource = aws_sqs_queue.evento_step.arn
      },
      # Fechar o callback da Step Function
      {
        Sid    = "TaskCallback"
        Effect = "Allow"
        Action = [
          "states:SendTaskSuccess",
          "states:SendTaskFailure",
          "states:SendTaskHeartbeat"
        ]
        Resource = "*" # taskToken não tem ARN próprio
      }
    ]
  })
}

# Instance profile para EC2 (se aplicável)
resource "aws_iam_instance_profile" "python_app" {
  name = "profile-app-${var.app_name}-${var.environment}"
  role = aws_iam_role.python_app_role.name
}
