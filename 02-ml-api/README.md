# Chapter 2: ML API on AWS (ECS Fargate + S3 + ECR + Terraform)

This is the second chapter in the learning AWS project. We train, test, and serialize a tabular ML model locally (`train_test_export.ipynb`) and serve it online through FastAPI on AWS using Terraform.

## Architecture Overview

```mermaid
flowchart TB
    User["Client / Browser / test_predict.sh"]
    TF["Terraform (infra/)"]

    subgraph AWS["AWS Cloud (eu-north-1)"]
        subgraph DefaultVPC["Default VPC + Security Group (TCP 8000 from my_ip/32)"]
            subgraph ECS["ECS Cluster: aws-learning-cluster (Fargate 0.25 vCPU / 0.5 GB)"]
                Task["Container: student-stress-api\nentrypoint.sh -> fetch_artifacts.py -> uvicorn :8000"]
            end
        end

        ECR["Amazon ECR\nstudent-stress-api:latest"]
        S3["Amazon S3 (existing bucket)\nmodel.pkl + feature_schema.json"]
        CW["CloudWatch Logs\n/ecs/student-stress-api (7 days)"]
        ExecRole["IAM Execution Role\nAmazonECSTaskExecutionRolePolicy"]
        TaskRole["IAM Task Role\ns3:GetObject on model bucket"]
    end

    TF -.->|"Creates / Destroys"| ECR
    TF -.->|"Creates / Destroys"| ECS
    TF -.->|"Creates / Destroys"| CW
    TF -.->|"Creates / Destroys"| ExecRole
    TF -.->|"Creates / Destroys"| TaskRole

    ExecRole -.->|"Allows Fargate control plane"| ECR
    ExecRole -.->|"Allows Fargate control plane"| CW
    TaskRole -.->|"Allows boto3 inside container"| S3

    ECR -->|"1. Pull Docker image"| Task
    S3 -->|"2. Download artifacts on boot"| Task
    Task -->|"3. Stream logs (awslogs)"| CW
    User -->|"4. POST /predict (port 8000)"| Task
```

## Services Summary

| Service | Resource / Name | Purpose |
| :--- | :--- | :--- |
| **Amazon S3** | Existing bucket (`var.s3_bucket_name`) | Stores `model.pkl` and `feature_schema.json` outside Git and outside the Docker image. |
| **Amazon ECR** | `student-stress-api` | Private Docker registry storing the FastAPI container image (`force_delete = true`). |
| **IAM Execution Role** | `student-stress-api-execution-role` | Used by AWS Fargate itself to pull the image from ECR and write logs to CloudWatch. |
| **IAM Task Role** | `student-stress-api-task-role` | Used by `fetch_artifacts.py` (`boto3`) inside the container with `s3:GetObject` only. |
| **VPC & Security Group** | Default VPC + `student-stress-api-sg` | Runs in public subnets with `assign_public_ip = true` (no ALB/NAT cost). Allows TCP `8000` only from `my_ip/32`. |
| **Amazon ECS (Fargate)** | `aws-learning-cluster` / `student-stress-api` | Serverless container runtime (`256` CPU / `512` MB, `desired_count = 1`) serving FastAPI on port `8000`. |
| **CloudWatch Logs** | `/ecs/student-stress-api` | Stores container startup and request logs with a 7-day retention policy. |
| **Terraform** | `infra/providers.tf`, `variables.tf`, `main.tf` | Declares, plans, creates, and destroys the stack (`aws` + `http` providers). |

## Container Startup Flow

```mermaid
sequenceDiagram
    participant ECS as ECS Fargate
    participant SH as entrypoint.sh
    participant S3 as Amazon S3
    participant API as FastAPI (uvicorn)

    ECS->>SH: Start container
    SH->>S3: python fetch_artifacts.py (via IAM Task Role)
    S3-->>SH: model.pkl + feature_schema.json -> /app/artifacts
    SH->>API: exec uvicorn main:app --host 0.0.0.0 --port 8000
    API->>API: Build dynamic Pydantic schema + load model in lifespan
    Note over API: Ready for GET /health & POST /predict
```

## Repo Files

- `train_test_export.ipynb` — Trains the `GradientBoostingClassifier` and exports `export/model.pkl` + `export/feature_schema.json`.
- `fetch_artifacts.py` — Downloads artifacts from S3 (when `MODEL_S3_BUCKET` is set) or checks local `ARTIFACTS_DIR`.
- `schemas.py` — Builds `StudentFeatures` dynamically from `feature_schema.json` using `pydantic.create_model()`.
- `main.py` — Loads `model.pkl` once via FastAPI `lifespan` and exposes `/health` and `/predict`.
- `entrypoint.sh` — Runs `fetch_artifacts.py`, then `exec uvicorn main:app --host 0.0.0.0 --port 8000`.
- `Dockerfile` / `.dockerignore` — Builds a slim `python:3.14-slim` image with `uv` (production deps only).
- `test_predict.sh` — Sends sample `/health` and `/predict` requests to local or ECS URLs.
- `infra/` — Terraform stack for ECR, IAM, CloudWatch, Security Group, and ECS Fargate.
