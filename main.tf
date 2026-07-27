# 1. DynamoDB table for our stock data
resource "aws_dynamodb_table" "stock_data" {
  name           = "DailyStockPrices"
  billing_mode   = "PAY_PER_REQUEST" 
  hash_key       = "TickerSymbol"    # for example "AMD" or "Lenovo"
  range_key      = "Date"            # Das Abrufdatum

  attribute {
    name = "TickerSymbol"
    type = "S" # String
  }

  attribute {
    name = "Date"
    type = "S" # String
  }
}

# 2. The IAM role for our Lambda function
resource "aws_iam_role" "lambda_exec_role" {
  name = "stock_tracker_lambda_role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action = "sts:AssumeRole"
      Effect = "Allow"
      Principal = {
        Service = "lambda.amazonaws.com"
      }
    }]
  })
}

# 3. The permission allowing Lambda to write to our DynamoDB
resource "aws_iam_role_policy" "lambda_dynamodb_policy" {
  name = "lambda_dynamodb_write"
  role = aws_iam_role.lambda_exec_role.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "dynamodb:PutItem"
        ]
        # The lambda function may ONLY write to this one table
        Resource = aws_dynamodb_table.stock_data.arn 
      },
      {
        # Enables writing logs to CloudWatch
        Effect = "Allow"
        Action = [
          "logs:CreateLogGroup",
          "logs:CreateLogStream",
          "logs:PutLogEvents"
        ]
        Resource = "arn:aws:logs:*:*:*"
      }
    ]
  })
}

# 4. Create an archive from our local Python script
data "archive_file" "lambda_zip" {
  type        = "zip"
  source_file = "${path.module}/fetch_stocks.py"
  output_path = "${path.module}/fetch_stocks.zip"
}

# 5. Define the AWS Lambda function
resource "aws_lambda_function" "stock_fetcher" {
  filename         = data.archive_file.lambda_zip.output_path
  function_name    = "FetchStockPrices"
  role             = aws_iam_role.lambda_exec_role.arn
  handler          = "fetch_stocks.lambda_handler"
  
  # Using a lightweight, current Python runtime
  runtime          = "python3.12"
  
  # Ensure Terraform updates the Lambda if the Python code changes
  source_code_hash = data.archive_file.lambda_zip.output_base64sha256

  # FinOps/Performance: Keep memory low, timeout short
  memory_size = 128
  timeout     = 10
  
  environment {
    variables = {
      TABLE_NAME = aws_dynamodb_table.stock_data.name
    }
  }
}

# 6. EventBridge Rule (Cron job) to trigger the Lambda daily
resource "aws_cloudwatch_event_rule" "daily_trigger" {
  name                = "trigger-stock-fetcher-daily"
  description         = "Fires every day at 18:00 UTC (after market close)"
  # Runs daily at 18:00 UTC (Adjust if needed)
  schedule_expression = "cron(0 18 * * ? *)" 
}

# 7. Link the EventBridge rule to our Lambda function
resource "aws_cloudwatch_event_target" "lambda_target" {
  rule      = aws_cloudwatch_event_rule.daily_trigger.name
  target_id = "TriggerLambda"
  arn       = aws_lambda_function.stock_fetcher.arn
}

# 8. Grant EventBridge permission to invoke the Lambda function
resource "aws_lambda_permission" "allow_eventbridge" {
  statement_id  = "AllowExecutionFromCloudWatch"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.stock_fetcher.function_name
  principal     = "events.amazonaws.com"
  source_arn    = aws_cloudwatch_event_rule.daily_trigger.arn
}"# Trigger PR fÅr Infracost" 
