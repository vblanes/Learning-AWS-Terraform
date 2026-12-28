variable "aws_region" {
  description = "AWS region for deployement"
  type        = string
  default     = "eu-north-1"

}

variable "s3_bucket_name" {
  description = "Existing S3 bucket containing the model and the schema"
  type        = string
}

variable "s3_prefix" {
  description = "Optional folder prefix inside S3"
  type        = string
  default     = ""
}
