# Terraform CLI Cheat Sheet

A practical quick-reference guide for essential Terraform commands, common flags, and the standard development workflow.

---

## 1. The Daily Lifecycle Workflow

Every time you work on an AWS Terraform project, follow this 5-step sequence:

```mermaid
flowchart LR
    Init["1. terraform init"] --> Validate["2. terraform validate"]
    Validate --> Plan["3. terraform plan"]
    Plan --> Apply["4. terraform apply"]
    Apply --> Destroy["5. terraform destroy\n(when finished)"]
```

| Command | Purpose | When to Use |
| :--- | :--- | :--- |
| **`terraform init`** | Initializes the working directory, downloads provider plugins (like AWS, HTTP), and sets up backend state. | First time in a folder, or whenever you add/change a provider or module. |
| **`terraform fmt`** | Rewrites your `.tf` files into standard canonical format and indentation. | Before committing or running plan. Clean, uniform styling. |
| **`terraform validate`** | Verifies syntax, attribute names, and internal consistency without contacting AWS. | After making code edits to catch typos early. |
| **`terraform plan`** | Compares your code against existing cloud state and creates an execution preview of additions, changes, and deletions. | Before every apply. Always check what will be created (`+`), changed (`~`), or destroyed (`-`). |
| **`terraform apply`** | Executes the actions defined in the plan to reach the desired state in AWS. Prompts `yes` before proceeding. | When you are satisfied with the `plan`. |
| **`terraform destroy`** | Deletes **all** resources tracked in your Terraform state from AWS. Prompts `yes` before proceeding. | At the end of a tutorial or lab session to guarantee $0 billing. |

---

## 2. Command Details & Useful Flags

### `terraform init`
```bash
# Standard initialization
terraform init

# Upgrade provider plugins to the latest matching version
terraform init -upgrade
```

### `terraform fmt`
```bash
# Format all .tf files in the current directory
terraform fmt

# Recursively format all subdirectories
terraform fmt -recursive

# Check if files need formatting without changing them (exit code 0 if formatted)
terraform fmt -check
```

### `terraform validate`
```bash
# Checks syntax and argument types
terraform validate
```

### `terraform plan`
```bash
# Standard dry-run preview
terraform plan

# Save the exact plan to a file to guarantee the same execution during apply
terraform plan -out=tfplan

# Preview destroying resources without actually deleting them yet
terraform plan -destroy
```

### `terraform apply`
```bash
# Standard apply (prompts you for confirmation: type 'yes')
terraform apply

# Apply a previously saved plan file (executes immediately without prompting)
terraform apply tfplan

# Auto-approve without typing 'yes' (use with caution!)
terraform apply -auto-approve
```

### `terraform destroy`
```bash
# Preview and prompt to tear down all infrastructure
terraform destroy

# Tear down without prompting
terraform destroy -auto-approve
```

---

## 3. Inspection & Debugging Commands

| Command | Purpose | Example |
| :--- | :--- | :--- |
| **`terraform output`** | Displays output values defined in your code after apply. | `terraform output` |
| **`terraform output -raw <name>`** | Extracts just the raw string value (great for bash scripts or piping). | `curl $(terraform output -raw web_url)` |
| **`terraform show`** | Reads and displays the current state file or a saved plan file in human-readable format. | `terraform show` |
| **`terraform console`** | Opens an interactive REPL shell to test Terraform built-in functions, variables, and state lookups. | `echo 'pathexpand("~")' \| terraform console` |
| **`terraform providers`** | Prints a tree of all providers required by the configuration and modules. | `terraform providers` |

---

## 4. State Management Commands

> [!WARNING]
> The state file (`terraform.tfstate`) is Terraform's map of your real cloud infrastructure. Never edit this file manually.

| Command | Purpose |
| :--- | :--- |
| **`terraform state list`** | Lists all resources currently tracked in the state file (e.g., `aws_instance.docker_host`). |
| **`terraform state show <resource>`** | Shows all AWS attributes and metadata for a specific tracked resource. |
| **`terraform refresh`** | Reads current real-world status of resources from AWS and updates the state file (without making changes). |

---

## 5. Cheat Sheet Quick Reference Card

```text
┌─────────────────────────────────────────────────────────────┐
│                   TERRAFORM QUICK CARD                      │
├─────────────────────────────────────────────────────────────┤
│  Setup:      terraform init                                 │
│  Format:     terraform fmt                                  │
│  Validate:   terraform validate                             │
│  Preview:    terraform plan                                 │
│  Deploy:     terraform apply                                │
│  Outputs:    terraform output                               │
│  Inspect:    terraform state list                           │
│  Teardown:   terraform destroy                              │
└─────────────────────────────────────────────────────────────┘
```
