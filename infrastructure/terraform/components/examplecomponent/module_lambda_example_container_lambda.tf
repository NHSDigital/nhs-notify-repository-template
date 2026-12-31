# module "example_container_lambda" {
#   source = "git::https://github.com/NHSDigital/nhs-notify-shared-modules.git//infrastructure/terraform/modules/lambda?ref=7.0.0"

#   project        = var.project
#   environment    = var.environment
#   component      = local.component
#   aws_account_id = var.aws_account_id
#   region         = var.region
#   group          = var.group

#   function_name = "example-container-lambda"
#   description   = "Example container lambda function"

#   kms_key_arn = var.lambda_kms_key_arn

#   package_type           = "Image"
#   architecture           = "x86_64"
#   image_uri              = var.lambda_image_uris["example-container-lambda"]
#   image_repository_names = [var.lambda_ecr_repository_name]

#   memory  = 128
#   timeout = 3


#   log_retention_in_days     = var.log_retention_in_days
#   send_to_firehose          = false
# }
