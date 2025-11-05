variable "aws_region" {
  description = "AWS region"
  type        = string
  default     = "ap-southeast-2"
}

variable "project_name" {
  description = "Name of the project"
  type        = string
  default     = "ecs-fargate-demo"
}

variable "api_image" {
  description = "Docker image URI for API service"
  type        = string
}

variable "web_image" {
  description = "Docker image URI for web service"
  type        = string
}

variable "environment" {
  description = "Environment name"
  type        = string
  default     = "prod"
}