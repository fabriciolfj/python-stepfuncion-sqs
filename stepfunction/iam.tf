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
        Resource = "*"
      }
    ]
  })
}

resource "aws_iam_role_policy" "stepfunctions_invoke_sm" {
  name = "policy-sf-invoke-sm-${var.app_name}"
  role = aws_iam_role.stepfunctions_role.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "InvokeSegundaSM"
        Effect = "Allow"
        Action = [
          "states:StartExecution",
          "states:SendTaskSuccess",
          "states:SendTaskFailure"
        ]
        Resource = "*"
      }
    ]
  })
}
