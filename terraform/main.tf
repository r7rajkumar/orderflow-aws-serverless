terraform {
  required_version = ">= 1.5"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
    archive = {
      source  = "hashicorp/archive"
      version = "~> 2.0"
    }
  }
}

provider "aws" {
  region = var.aws_region
}

data "archive_file" "ingest_order" {
  type        = "zip"
  source_dir  = "${path.module}/../lambdas/ingest_order"
  output_path = "${path.module}/zips/ingest_order.zip"
}

data "archive_file" "process_order" {
  type        = "zip"
  source_dir  = "${path.module}/../lambdas/process_order"
  output_path = "${path.module}/zips/process_order.zip"
}

data "archive_file" "save_dynamo" {
  type        = "zip"
  source_dir  = "${path.module}/../lambdas/save_dynamo"
  output_path = "${path.module}/zips/save_dynamo.zip"
}

data "archive_file" "save_s3" {
  type        = "zip"
  source_dir  = "${path.module}/../lambdas/save_s3"
  output_path = "${path.module}/zips/save_s3.zip"
}

data "archive_file" "notify" {
  type        = "zip"
  source_dir  = "${path.module}/../lambdas/notify"
  output_path = "${path.module}/zips/notify.zip"
}
