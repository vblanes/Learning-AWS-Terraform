# Data sources look up information about things that already exist.
# Terraform reads them during plan/apply when it needs their values.
# Each data source returns different attributes; check the provider docs for details.
data "http" "my_ip" {
  url = "https://checkip.amazonaws.com"
}

data "aws_vpc" "default" {
  default = true
}

data "aws_subnets" "default" {
  filter {
    name   = "vpc-id"
    values = [data.aws_vpc.default.id]
  }
}

data "aws_s3_bucket" "models" {
  bucket = var.s3_bucket_name
}

# Create an ECR repository for the API container image.
# Mutable tags let us push a new image using an existing tag such as latest.
# force_delete lets Terraform delete the repository even when it contains images.
resource "aws_ecr_repository" "api" {
  name                 = "student-stress-api"
  image_tag_mutability = "MUTABLE"
  force_delete         = true
}

# Store the container logs in CloudWatch Logs for 7 days.
resource "aws_cloudwatch_log_group" "api" {
  name              = "/ecs/student-stress-api"
  retention_in_days = 7
}

# Trust policy: specifies WHO may assume this role.
# Allows the ECS Tasks service principal to request temporary credentials
# for this role from AWS STS.
# Analogy: ECS Tasks shows its service ID at the "passport office";
# STS issues temporary credentials, and the role's permissions define
# what those credentials allow.
data "aws_iam_policy_document" "ecs_assume_role" {
  statement {
    # sts:AssumeRole is the AWS STS action used to assume a role.
    actions = ["sts:AssumeRole"]
    principals {
      type = "Service"
      # AWS service principal representing ECS Tasks.
      identifiers = ["ecs-tasks.amazonaws.com"]
    }
  }
}

# Create the task execution role; the trust policy above lets ECS Tasks assume it.
resource "aws_iam_role" "ecs_execution" {
  name               = "student-stress-api-execution-role"
  assume_role_policy = data.aws_iam_policy_document.ecs_assume_role.json
}

# Attach AWS's reusable ECS task execution policy to this role.
# It grants setup permissions such as pulling images and sending logs.
resource "aws_iam_role_policy_attachment" "ecs_execution" {
  role       = aws_iam_role.ecs_execution.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AmazonECSTaskExecutionRolePolicy"
}

# Create the task role that ECS Tasks can assume for the application.
resource "aws_iam_role" "ecs_task" {
  name               = "student-stress-api-task-role"
  assume_role_policy = data.aws_iam_policy_document.ecs_assume_role.json
}

# Give the task role permission to read objects from the model S3 bucket.
resource "aws_iam_role_policy" "s3_read_models" {
  name = "s3-read-models"
  role = aws_iam_role.ecs_task.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect   = "Allow"
        Action   = ["s3:GetObject"]
        Resource = "${data.aws_s3_bucket.models.arn}/*"
      }
    ]
  })
}

# A security group is a stateful firewall associated with a VPC network interface.
resource "aws_security_group" "api" {
  name        = "student-stress-api-sg"
  description = "Allow FastAPI traffic on port 8000 from my ip"
  vpc_id      = data.aws_vpc.default.id

  # Allow TCP traffic to the API on port 8000, only from my current public IPv4 address (/32).
  ingress {
    description = "FastAPI"
    from_port   = 8000
    to_port     = 8000
    protocol    = "tcp"
    cidr_blocks = ["${chomp(data.http.my_ip.response_body)}/32"]
  }

  # Allow all outbound IPv4 traffic. Security groups also allow response traffic for permitted inbound connections.
  egress {
    description = "Allow outbound (ECR, S3, CloudWatch)"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

# An ECS cluster is a logical group where ECS manages services and tasks; it is not a code folder or a network.
resource "aws_ecs_cluster" "main" {
  name = "aws-learning-cluster"
}

resource "aws_ecs_task_definition" "api" {
  family = "student-stress-api"
  # Gives the task its own network interface in the VPC; required by Fargate.
  network_mode = "awsvpc"
  # This task definition is for Fargate.
  requires_compatibilities = ["FARGATE"]
  cpu                      = "256" # 0.25 vCPU (smallest Fargate size)
  memory                   = "512" # 0.5 GB RAM
  # Used by ECS/Fargate for setup operations such as pulling the image and sending logs.
  execution_role_arn = aws_iam_role.ecs_execution.arn
  # Used by application code inside the container when it calls AWS services.
  task_role_arn = aws_iam_role.ecs_task.arn
  # Describes how ECS runs the already-built container image, similar to a Compose service definition.
  container_definitions = jsonencode([
    {
      name      = "student-stress-api"
      image     = "${aws_ecr_repository.api.repository_url}:latest"
      essential = true

      portMappings = [
        {
          containerPort = 8000
          protocol      = "tcp"
        }
      ]

      environment = [
        { name = "MODEL_S3_BUCKET", value = data.aws_s3_bucket.models.id },
        { name = "MODEL_S3_PREFIX", value = var.s3_prefix },
        { name = "AWS_DEFAULT_REGION", value = var.aws_region }
      ]

      logConfiguration = {
        logDriver = "awslogs"
        options = {
          awslogs-group         = aws_cloudwatch_log_group.api.name
          awslogs-region        = var.aws_region
          awslogs-stream-prefix = "ecs"
        }
      }
    }
  ])
}

resource "aws_ecs_service" "api" {
  name            = "student-stress-api"
  cluster         = aws_ecs_cluster.main.id
  task_definition = aws_ecs_task_definition.api.arn
  desired_count   = 1
  launch_type     = "FARGATE"

  network_configuration {
    subnets          = data.aws_subnets.default.ids
    security_groups  = [aws_security_group.api.id]
    assign_public_ip = true
  }
}

# Output blocks expose useful values from this Terraform configuration after apply.
# They are not AWS resources; view them with `terraform output` or use them from another Terraform module.
output "ecr_repository_url" {
  value = aws_ecr_repository.api.repository_url
}

output "ecs_cluster_name" {
  value = aws_ecs_cluster.main.name
}

output "ecs_service_name" {
  value = aws_ecs_service.api.name
}

output "log_group_name" {
  value = aws_cloudwatch_log_group.api.name
}


