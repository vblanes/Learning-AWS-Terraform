# Learning Plan: AWS and Terraform

November 16, 2026 · Vicent Blanes

## Objective

In about 12 weeks, at 5-7 hours per week, go from zero in cloud to having a machine learning model deployed on AWS, with infrastructure in Terraform and automated deployment. In the end, you will have a GitHub repository to showcase in interviews and, optionally, a certification.

**Starting point:** You already master Docker, Linux, NGINX, GitLab CI, and FastAPI, and you are reading *Designing Data-Intensive Applications*. A large part of the work is learning the managed cloud versions of technologies you already know.

**How to use this plan:** Each phase has an objective, recommended resources, actionable checklist items, and a "definition of done." The week timelines are orientative: what matters is meeting the completion criteria of each phase before moving on to the next.

## Before You Start: Account and Costs

Open a new account with the **Free Tier**: start with $100 in credits (expandable to $200). If you forget to turn something off, it is deducted from the credits rather than billed to your card ([AWS Builder Center](https://builder.aws.com/content/3BlPcDGddaB6WkPvUf1LIy1rzIm/everything-you-need-to-know-to-get-started-with-aws-free-tier)). In exchange, the account closes after 6 months or when credits run out, so this plan is designed to fit within that timeframe.

- [x] Enable MFA on the root account and do not use it for daily work.
- [ ] Create a working user with IAM Identity Center and configure the AWS CLI v2 with that profile.
- [x] Always work in the same region, such as `eu-west-1` (Ireland), where almost all services are available and nearly all tutorials work.
- [x] Create a budget in AWS Budgets with email alerts to track how quickly you consume credits.

**What consumes the most without realizing it:** NAT Gateways, Load Balancers (they charge hourly even without traffic), running RDS databases, and public IPv4 addresses. Get into the habit of destroying everything at the end of each session; in Phase 3, Terraform will handle this with a single command.

## Phase 1: AWS Fundamentals (Weeks 1-2)

Objective: Understand the core building blocks and deploy something you already know how to build onto an AWS machine.

**Primary Resource:** The *AWS Cloud Practitioner Essentials* course on [AWS Skill Builder](https://skillbuilder.aws/), free and only a few hours long.

**Concepts to Master:**

- Regions and Availability Zones.
- IAM: Users, roles, and policies. This is the hardest part initially and the most frequently asked in interviews.
- Basic Networking (VPC): Public and private subnets, and security groups.
- Core Services: EC2 (virtual machines), S3 (storage), RDS (databases), and CloudWatch (logs and metrics).

**Tasks:**

- [x] Complete the Skill Builder course.
- [x] Create an S3 bucket and upload/download files exclusively using the AWS CLI.
- [ ] Launch a small EC2 instance, connect via SSH, run one of your Docker containers on it, and destroy it when finished.
- [ ] While reading *DDIA*, map the AWS service that implements each concept: for example, RDS Multi-AZ replication in the chapter on replication.

**Done when:** You can explain the difference between an IAM user and an IAM role, and you have run your container successfully on EC2.

## Phase 2: Deploying the Model Manually (Weeks 3-5)

Objective: Take a custom model into production on AWS using the web console, understanding each component. This is your portfolio project, so build it in a public GitHub repository from day one.

**Architecture:**

1. Train a model locally using a public dataset, tracking experiments with MLflow.
2. Save the trained model artifact to **S3**.
3. Serve it with FastAPI inside a Docker container image pushed to **ECR** (AWS container registry).
4. Run the image on **ECS with Fargate** (serverless containers) that loads the model from S3 on startup using permissions from an **IAM role** (never hardcoded keys).
5. Stream logs to **CloudWatch**. Optionally, store predictions in **RDS PostgreSQL**.

**Tasks:**

- [ ] Select a public, non-healthcare dataset so the project also fits generalist data/ML engineering roles.
- [ ] Train the model and save artifacts to S3.
- [ ] Build the FastAPI Docker image and push it to ECR.
- [ ] Create the ECS Fargate cluster and service, and verify the `/predict` endpoint responds.
- [ ] Review request logs in CloudWatch.
- [ ] Diagram the architecture in the repository README.

**Caution:** Many older tutorials use AWS App Runner for this, but AWS closed App Runner to new customers on April 30, 2026 ([agentdeals.dev](https://agentdeals.dev/aws-free-tier-2026)). For lightweight workloads, the alternative is **AWS Lambda** with container images. If you place a load balancer in front of ECS, remember it charges hourly: tear it down after each study session.

**Done when:** Anyone can send a request to your endpoint and receive a prediction, and the README clearly explains the architecture.

## Phase 3: Terraform (Weeks 6-8)

Objective: Rewrite all the infrastructure from Phase 2 in Terraform so it can be provisioned and destroyed with a single command.

**Primary Resource:** The official [HashiCorp AWS Tutorials](https://developer.hashicorp.com/terraform/tutorials/aws-get-started), free and hands-on.

**Concepts to Master:**

- Providers, resources, variables, and outputs.
- The lifecycle: `init`, `plan`, `apply`, and `destroy`.
- State (`terraform.tfstate`): What it is, why you never edit it manually, and how to store it remotely in an S3 bucket with state locking to prevent corruption.
- Modules: How to structure your code and reuse community modules, such as `terraform-aws-modules`.

**Tasks:**

- [ ] Complete HashiCorp's introductory tutorials.
- [ ] Start simple: Define the model's S3 bucket in Terraform.
- [ ] Add the ECR repository, IAM roles, ECS cluster and service, and CloudWatch log groups.
- [ ] Migrate Terraform state to a remote S3 backend.
- [ ] Destroy everything and recreate it from scratch to confirm nothing depends on manual console configurations.
- [ ] Integrate `terraform fmt` and `terraform validate` as pre-commit checks.

**Done when:** `terraform apply` provisions the entire project in an empty AWS account, and `terraform destroy` tears it down without leaving any orphan resources.

## Phase 4: MLOps and Automated Deployment (Weeks 9-11)

Objective: Ensure repository changes are automatically tested, built, and deployed, and that the model can be retrained and monitored.

**Supporting Resource:** The free [MLOps Zoomcamp by DataTalks.Club](https://github.com/DataTalksClub/mlops-zoomcamp). Covers experiment tracking, orchestration, deployment, and monitoring; follow it at your own pace using the GitHub materials.

**Tasks:**

- [ ] Build a CI/CD pipeline (GitHub Actions) to run tests, build the Docker image, and push it to ECR.
- [ ] Configure pull requests to show `terraform plan` output, and automatically apply changes on merge to `main`.
- [ ] Connect the pipeline to AWS using OIDC (OpenID Connect) without storing long-lived access keys in secrets.
- [ ] Version models in S3 and log each version in MLflow.
- [ ] Schedule periodic retraining (e.g., an ECS scheduled task triggered by EventBridge).
- [ ] Set up a CloudWatch alarm to notify you if the endpoint fails or response latency degrades.

**Done when:** Pushing to `main` deploys the new version without touching the AWS console, and you receive automated alerts if errors occur.

## Phase 5: Certification and Resume/CV (Week 12 onwards)

Objective: Translate your practical knowledge into visible credibility for recruiters.

**Certification (optional):** The best fit for your profile is the **AWS Certified Machine Learning Engineer – Associate**. The older ML Specialty covered in many legacy courses was retired on March 31, 2026 ([AWS](https://aws.amazon.com/en/certification/certified-machine-learning-specialty)). Before purchasing study materials, verify the active exam code on AWS, as MLA-C01 was being transitioned to MLA-C02. The exam covers SageMaker extensively (which isn't used in your project), so dedicate separate study time to it; Free Tier credits can also be used to experiment with SageMaker.

**Tasks:**

- [ ] Decide whether to sit for the exam and schedule a test date to set a clear deadline.
- [ ] Add a Projects section to your CV linking to the GitHub repo with 2-3 bullet points describing the architecture.
- [ ] Add AWS and Terraform to your skills on your CV, Manfred, and LinkedIn at your genuine proficiency level.
- [ ] Prepare a 2-minute elevator pitch of the project for interviews: the problem, the architecture, key design decisions, and trade-offs.

**Done when:** A recruiter looking at your profile sees verified, practical cloud experience backed by public GitHub code.

## Resources

| Resource | Purpose | Cost | Phase |
| --- | --- | --- | --- |
| [AWS Skill Builder](https://skillbuilder.aws/) | AWS Fundamentals (Cloud Practitioner Essentials) and certification prep | Free | 1 and 5 |
| [Terraform AWS Tutorials](https://developer.hashicorp.com/terraform/tutorials/aws-get-started) | Learn Terraform from scratch | Free | 3 |
| [MLOps Zoomcamp](https://github.com/DataTalksClub/mlops-zoomcamp) | Experiment tracking, deployment, and model monitoring | Free | 4 |
| *Designing Data-Intensive Applications* | Deep theory behind distributed systems and managed services | Book | All |
| AWS Free Tier | Hands-on practice with zero cost risk | $100-$200 in credits | All |

## Sources

- [Everything you need to know to get started with AWS Free Tier](https://builder.aws.com/content/3BlPcDGddaB6WkPvUf1LIy1rzIm/everything-you-need-to-know-to-get-started-with-aws-free-tier), AWS Builder Center
- [AWS Certified Machine Learning – Specialty](https://aws.amazon.com/en/certification/certified-machine-learning-specialty), Retirement notice, AWS
- [AWS Free Tier Complete Guide 2026](https://agentdeals.dev/aws-free-tier-2026), App Runner deprecation
