# Simple Learning Journal

## S3 interaction

0. login to the AWS through `aws login` 
1. Create a sample files in resources/
2. Copy the file to my test S3: 
    `aws s3 cp resources/test.txt s3://s3-demo-courie-376914807310-eu-north-1-an` 
    `aws s3 ls s3://s3-demo-courie-376914807310-eu-north-1-an`

3. Download the file and check it
    `aws s3 cp s3://s3-demo-courie-376914807310-eu-north-1-an/test.txt resources/downloaded_test.txt`
    `cat resources/downloaded_test.txt`

## Run an EC2 Instance, connect through ssh and run a Docker container

Originally the plan was to create it from the AWS console but it's better to start introducing cocepts like Terraform (TF) from the beggining

1. Generar un par de claves SSH
    `ssh-keygen -t ed25519 -f ~/.ssh/aws_learning_key -N ""`

2. Created a folder in root so we can isolate each TF deployement
    - providers.tf: describe the needed plugins, their version and the AWS region
    - main.tf: Declare the infrastructure, such as Docker Compose

### Login

by default Terraform does not share the AWS Login terminal program. i have added the `credential_process = aws configure export-credentials --format process` in `~/.aws/config` 

### Terraform commands
__Gemeni created a cheatsheet of Terraform command [within this project at](terraform-cheatsheet.md)__

`terraform validate`checks if the infra definition is correct
`tarreform apply` runs it

After that the prompt shows the infra to be crated and i typed "Yes". After that we can login through ssh to the EC2 machine and we'll proceed to install a default image of nginx so we can check it through the browser. 

1. `docker run -d --name my-nginx -p 80:80 nginx`
2. Acees through the web browser `http://<IP>`
3. We can check the logs through `ocker logs -f my-nginx`



### Stop the infra
Run `terraform destroy` to destroy the infra. This is good for tutorials because doesn't keep the machines IDLE consuming credits. 
