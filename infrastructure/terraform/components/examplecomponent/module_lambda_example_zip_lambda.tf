# module "example_zip_lambda" {
#   source = "git::https://github.com/NHSDigital/nhs-notify-shared-modules.git//infrastructure/terraform/modules/lambda?ref=7.0.0"

#   function_name = "example-zip-lambda"
#   description   = "An example zip lambda function"

#   aws_account_id = var.aws_account_id
#   component      = local.component
#   environment    = var.environment
#   project        = var.project
#   region         = var.region
#   group          = var.group

#   log_retention_in_days = var.log_retention_in_days
#   kms_key_arn           = var.lambda_kms_key_arn

#   iam_policy_document = {
#     body = data.aws_iam_policy_document.example_zip_lambda.json
#   }

#   function_s3_bucket      = local.acct.s3_buckets["lambda_function_artefacts"]["id"]
#   function_zip_file       = "../../../../lambdas/example-lambda/dist/example-lambda.zip"
#   handler_function_name   = "handler"
#   runtime                 = "nodejs24.x"
#   memory                  = 128
#   timeout                 = 5
#   send_to_firehose        = false

#   enable_lambda_insights   = false

#   lambda_env_vars = {
#   }
# }

# data "aws_iam_policy_document" "example_zip_lambda" {
#   statement {
#     sid    = "KMSPermissions"
#     effect = "Allow"

#     actions = [
#       "kms:Decrypt",
#       "kms:GenerateDataKey",
#     ]

#     resources = [
#       var.lambda_kms_key_arn,
#     ]
#   }
# }
