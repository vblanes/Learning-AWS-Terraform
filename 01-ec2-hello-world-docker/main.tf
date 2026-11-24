# 1. Get my public IP
data "http" "my_ip" {
  url = "https://checkip.amazonaws.com"
}

# 2. Look for last oficial AMAZON AMI
data "aws_ami" "al2023" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["al2023-ami-2023.*-x86_64"]
  }
}

# 3. Register public SSH Key
resource "aws_key_pair" "deployer" {
  key_name = "aws-learning-key"
  # pathexpand because 'file' function can't resolve '~'
  public_key = file(pathexpand("~/.ssh/aws_learning_key.pub"))
}

# 4. Firewall: Allow SSH (port 22)
resource "aws_security_group" "allow_ssh" {
  name        = "allow_ssh_learning"
  description = "Allow SSH inbound traffic from my IP"

  # This allows the SSH connection
  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["${chomp(data.http.my_ip.response_body)}/32"]
  }

  ingress {
    description = "HTTP"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["${chomp(data.http.my_ip.response_body)}/32"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

# 5. EC2 with Docker installed
resource "aws_instance" "docker_host" {
  ami                         = data.aws_ami.al2023.id
  instance_type               = "t3.micro"
  key_name                    = aws_key_pair.deployer.key_name
  vpc_security_group_ids      = [aws_security_group.allow_ssh.id]
  user_data_replace_on_change = true

  # EOF are part of the Heredoc syntax, to open and close a multiline command
  user_data = <<-EOF
              #!/bin/bash
              dnf update -y
              dnf install -y docker
              systemctl start docker
              systemctl enable docker
              usermod -aG docker ec2-user
              EOF

  tags = {
    Name = "aws-learning-docker-host"
  }
}

# 6. Show docker instance IP
output "instance_public_ip" {
  value = aws_instance.docker_host.public_ip
}

output "ssh_command" {
  value = "ssh -i ~/.ssh/aws_learning_key ec2-user@${aws_instance.docker_host.public_ip}"
}

