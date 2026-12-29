# Simple Learning Journal

## Chapter 0: S3 interaction

0. Log in to AWS through `aws login`.
1. Create sample files in `resources/`.
2. Copy the file to my test S3 bucket:
    `aws s3 cp resources/test.txt s3://s3-demo-courie-<ACCOUNT-ID>-eu-north-1-an`
    `aws s3 ls s3://s3-demo-courie-<ACCOUNT-ID>-eu-north-1-an`

3. Download the file and check it:
    `aws s3 cp s3://s3-demo-courie-<ACCOUNT-ID>-eu-north-1-an/test.txt resources/downloaded_test.txt`
    `cat resources/downloaded_test.txt`

## Chapter 1: Run an EC2 Instance, connect through SSH, and run a Docker container

Originally the plan was to create it from the AWS console, but it's better to start introducing concepts like Terraform (TF) from the beginning.

1. Generate an SSH key pair:
    `ssh-keygen -t ed25519 -f ~/.ssh/aws_learning_key -N ""`

2. Created a folder in root so we can isolate each TF deployment:
    - `providers.tf`: describes the needed plugins, their versions, and the AWS region.
    - `main.tf`: declares the infrastructure, similar to Docker Compose.

### Login

In my setup, Terraform did not use the credentials from `aws login` directly, so I added `credential_process = aws configure export-credentials --format process` in `~/.aws/config`.

### Terraform commands
__Gemini created a cheatsheet of Terraform commands [within this project](terraform-cheatsheet.md).__

- `terraform validate` checks syntax and internal consistency locally; it doesn't contact AWS. `terraform plan` compares the configuration with state and may contact AWS for lookups, but a successful plan doesn't guarantee that `apply` has every permission it needs.
- `terraform apply` runs it.

After that, the prompt shows the infra to be created and I typed `yes`. Then we can log in through SSH to the EC2 machine and run a default image of nginx so we can check it through the browser.

1. `docker run -d --name my-nginx -p 80:80 nginx`
2. Access it through the web browser: `http://<IP>`
3. Check the logs with: `docker logs -f my-nginx`

### Stop the infra
Run `terraform destroy` to destroy the infra. This is good for tutorials because it doesn't keep machines idle consuming credits.

## Chapter 2: Set up a predictive model on AWS

### Pick a Kaggle Dataset

Since the objective of this tutorial is to learn about AWS and deploy simple demonstrators through Terraform, we'll pick a simple Kaggle project to make a classifier that we'll serve through FastAPI. We will use [Student Early Stress Detection](https://www.kaggle.com/datasets/rishavraj1232/student-early-stress-detection?select=final_student_dataset.csv).

### Train, test, and export the file

We will create a fairly simple predictive model based on trees, since they work well with tabular data. The Jupyter notebook in the root of the chapter created a pickled file with the predictor in the `export/` folder. We also need a description of the file to keep the model's input variables and validation in sync.

For serving, `entrypoint.sh` first runs `fetch_artifacts.py` to download `model.pkl` and `feature_schema.json` from S3, and then `main.py` loads them from local disk (`ARTIFACTS_DIR`) to serve predictions. We also created `test_predict.sh` to try the endpoint locally.

After coding the files, we should upload the assets to S3:
  `aws s3 cp export/model.pkl s3://s3-demo-courie-<ACCOUNT-ID>-eu-north-1-an`
  `aws s3 cp export/feature_schema.json s3://s3-demo-courie-<ACCOUNT-ID>-eu-north-1-an`

### Prepare the Infrastructure files
First, the `Dockerfile` is in the root of the chapter. It is a very simple `python:3.14-slim` base that copies the dependency files, runs `uv`, and copies the source files needed.

For the Terraform files, placed inside `infra/`, we create `providers.tf` to declare the plugins we're going to use—in this case `hashicorp/aws` and `hashicorp/http`. In addition, we create `terraform.tfvars`, which acts like a normal `.env` to provide non-secret config. We also include `variables.tf`, which defines the variables we supply: similar to Pydantic validating JSON, Terraform checks that the supplied values match the declared variables and types.

`main.tf` is where the whole infrastructure is orchestrated. A `data` block is a read-only lookup of something that already exists; Terraform reads it during `plan` or `apply` when it needs the value (like `data.http.my_ip`, which can return a different IP if mine changes). A `resource` is an AWS object that Terraform creates, updates, and destroys.

Both follow the scheme **`resource "<TYPE>" "<LOCAL_NAME>"`** (or `data`). We can give several of these the lowercase local name `"api"` because the local name only has to be unique within each type—so since we have one ECR repo, CloudWatch log group, Security Group, task definition, and ECS service for our API (with the cluster named `"main"`), we don't need to invent different names.

### Deploy and test on AWS

One auth gotcha in my setup: re-running `aws login` could remove the `credential_process` line from `~/.aws/config`. Instead of editing it every time, I can export temporary credentials right before running Terraform:
`eval "$(aws configure export-credentials --format env)"`
*(Those exported env vars expire quickly and override `~/.aws/config`, so run `unset AWS_ACCESS_KEY_ID AWS_SECRET_ACCESS_KEY AWS_SESSION_TOKEN AWS_CREDENTIAL_EXPIRATION` before going back to plain `aws` CLI commands.)*

1. From `02-ml-api/infra/`, initialize, check, and create the ECR repo first (so the registry exists before ECS tries to pull `:latest`):
    `terraform init`
    `terraform validate`
    `terraform plan`
    `terraform apply -target=aws_ecr_repository.api`

2. From `02-ml-api/`, log Docker into ECR, build, tag, and push the image:
    `ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)`
    `REGION="eu-north-1"`
    `REGISTRY="${ACCOUNT_ID}.dkr.ecr.${REGION}.amazonaws.com"`
    `ECR_URL="${REGISTRY}/student-stress-api"`
    `aws ecr get-login-password --region "$REGION" | docker login --username AWS --password-stdin "$REGISTRY"`
    `docker build -t student-stress-api .`
    `docker tag student-stress-api:latest "${ECR_URL}:latest"`
    `docker push "${ECR_URL}:latest"`

3. Back in `02-ml-api/infra/`, deploy the rest of the stack:
    `terraform apply`

4. Test the live endpoint with `./test_live_predict.sh` (looks up the Fargate task's public IP via the AWS CLI and passes it to `test_predict.sh`).
    - Run it as `./test_live_predict.sh` (or `bash`), not `sh`, because `sh` (`dash`) doesn't support `pipefail`.
    - Make sure there are no trailing spaces after `\` line continuations.

5. Check container startup and request logs in CloudWatch:
    `aws logs tail /ecs/student-stress-api --since 15m --region eu-north-1`

*(A full architecture diagram and service summary are in `02-ml-api/README.md`.)*

### Stop the infra

From `02-ml-api/infra/`, run `terraform destroy` (re-running `eval "$(aws configure export-credentials --format env)"` first if needed). Because `force_delete = true` is set on ECR, the pushed images are deleted too—and the S3 bucket stays untouched since it is declared as a `data` lookup rather than a `resource`.

## Chapter 3: Terraform

Chapter 3 was originally meant to be my first contact with Terraform. However, we already used it heavily in Chapter 2 to set up `ECS` and `CloudWatch`. The Chapter 2 `main.tf` has comments explaining the main data sources, resources, and outputs, although not every declaration has its own comment. I think by the end of 2026 nobody is expected to memorize the exact Terraform syntax or documentation; it is more important to understand what to do and how to find the right syntax.

We use this chapter to review the less-explained parts of Terraform so far, especially the commands that make this infrastructure as code work.

| Command | What it does |
| --- | --- |
| `terraform init` | Prepares the folder by downloading required providers and modules and initializing the backend. These projects don't configure a remote backend, so Terraform uses local state. |
| `terraform fmt` | Formats `.tf` files using Terraform's standard style. |
| `terraform validate` | Checks the Terraform files for syntax and consistency errors locally; it doesn't contact AWS. |
| `terraform plan` | Previews what Terraform would create, change, or destroy. It may read AWS data, but doesn't make those infrastructure changes. |
| `terraform apply` | Applies the planned changes to reach the declared configuration, normally after confirmation. |
| `terraform destroy` | Removes resources managed by the current Terraform state; it doesn't remove things only looked up with `data` blocks. |

Terraform stores the mapping between the configuration and managed resources in its state file. Don't edit the state file manually. In these chapters the state is local; we haven't configured a remote backend.

In Chapter 0 I used an S3 bucket. In Chapter 2, Terraform looks up that existing bucket using a `data` block rather than creating it as a `resource`, so it doesn't get deleted by `terraform destroy`.
