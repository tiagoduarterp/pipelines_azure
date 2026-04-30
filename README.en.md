# Azure DevOps Pipeline Templates + IaC

Repository for versioning reusable YAML templates and Terraform code to create Azure DevOps pipelines.

## Goal

Centralize pipeline files in a single repository (`Pipelines/pipelines_templates`) and allow pipelines to appear in target Azure DevOps Projects, such as `Projetos`, `Bolinha`, or others.

Application code remains in its Azure DevOps repositories. This GitHub repository should contain:

- Pipeline templates and YAML files under `pipelines/`.
- Terraform code to create/manage pipelines under `pipelines_iac/`.
- Documentation.
- A minimal Node.js app under `solid_foundation/` as an example only.

Do not version nested `.git/` directories from copied repositories, real `.tfvars` files, `terraform.tfstate`, or tokens.

## Structure

```text
.
├── pipelines/
│   ├── build-pipeline.yml
│   └── solid_foundation/
│       └── azure-pipelines.yml
├── pipelines_iac/
│   ├── data.tf
│   ├── main.tf
│   ├── outputs.tf
│   ├── providers.tf
│   ├── variables.tf
│   ├── versions.tf
│   ├── terraform.tfvars.example
│   ├── environments/
│   │   └── prd.tfvars.example
│   └── modules/
│       └── build_definition/
└── solid_foundation/
    ├── index.js
    ├── package.json
    ├── package-lock.json
    └── .eslintrc.json
```

`solid_foundation/` is only a local Node.js application example. In Azure DevOps, the real application repository remains `Projetos/solid_foundation`.

## How It Works

Terraform creates an `azuredevops_build_definition` in the project configured in each `var.pipelines` item.

The YAML used by the pipeline comes from the central repository:

```text
Project: Pipelines
Repo:    pipelines_templates
Branch:  defined by branch_name
Path:    defined by yml_path
```

Current example:

```hcl
pipelines = {
  solid_foundation = {
    project_name   = "Projetos"
    name           = "solid-foundation-build"
    yml_path       = "solid_foundation/azure-pipelines.yml"
    branch_name    = "refs/heads/master"
    queue_on_apply = false
  }
}
```

This creates the `solid-foundation-build` pipeline in the `Projetos` project, while the YAML remains in `Pipelines/pipelines_templates` at `solid_foundation/azure-pipelines.yml`.

## Triggers

The `solid_foundation` YAML uses:

```yaml
trigger: none
```

This prevents commits to the templates repository (`pipelines_templates`) from triggering the application pipeline.

The pipeline is triggered by the application repository:

```yaml
resources:
  repositories:
    - repository: solid_foundation
      type: git
      name: Projetos/solid_foundation
      ref: refs/heads/main
      trigger:
        branches:
          include:
            - main
            - release/*
```

Therefore, commits to `Projetos/solid_foundation` on `main` or `release/*` trigger the pipeline.

## Running Terraform

Create a local file from the example:

```bash
cp pipelines_iac/environments/prd.tfvars.example pipelines_iac/environments/prd.tfvars
```

Do not commit this file. It is ignored by `.gitignore`.

Prefer passing the PAT through an environment variable:

```bash
export AZDO_PERSONAL_ACCESS_TOKEN="<your-pat>"
```

Run:

```bash
cd pipelines_iac
terraform init
terraform workspace new prd || terraform workspace select prd
terraform plan \
  -var-file=environments/prd.tfvars \
  -var="personal_access_token=$AZDO_PERSONAL_ACCESS_TOKEN"
terraform apply \
  -var-file=environments/prd.tfvars \
  -var="personal_access_token=$AZDO_PERSONAL_ACCESS_TOKEN"
```

## Creating a New Pipeline

1. Create a new directory in the templates repository:

```text
pipelines/bolinha/azure-pipelines.yml
```

2. Configure the YAML to point to the application repository:

```yaml
trigger: none

resources:
  repositories:
    - repository: bolinha
      type: git
      name: Bolinha/bolinha
      ref: refs/heads/main
      trigger:
        branches:
          include:
            - main
            - release/*

extends:
  template: ../build-pipeline.yml
  parameters:
    nodeVersion: '20.x'
    repositoryAlias: bolinha
    workingDirectory: $(Build.SourcesDirectory)/bolinha
```

3. Add the pipeline to your local `prd.tfvars`:

```hcl
pipelines = {
  solid_foundation = {
    project_name   = "Projetos"
    name           = "solid-foundation-build"
    yml_path       = "solid_foundation/azure-pipelines.yml"
    branch_name    = "refs/heads/master"
    queue_on_apply = false
  }

  bolinha = {
    project_name   = "Bolinha"
    name           = "bolinha-build"
    yml_path       = "bolinha/azure-pipelines.yml"
    branch_name    = "refs/heads/master"
    queue_on_apply = false
  }
}
```

4. Run `terraform plan` and `terraform apply`.

## Testing Pipelines on a Separate Branch

To develop a new pipeline without affecting the main branch of `pipelines_templates`:

```bash
cd pipelines
git checkout -b feature/bolinha-pipeline
```

Create or update `pipelines/bolinha/azure-pipelines.yml`, then commit and push:

```bash
git add bolinha/azure-pipelines.yml
git commit -m "Add bolinha pipeline"
git push -u origin feature/bolinha-pipeline
```

In your local `prd.tfvars`, point the test pipeline to the feature branch:

```hcl
bolinha = {
  project_name   = "Bolinha"
  name           = "bolinha-build-dev"
  yml_path       = "bolinha/azure-pipelines.yml"
  branch_name    = "refs/heads/feature/bolinha-pipeline"
  queue_on_apply = true
}
```

After stabilizing:

1. Merge `feature/bolinha-pipeline` into `master`.
2. Change `branch_name` to `refs/heads/master`.
3. Adjust the final pipeline name if needed.
4. Run `terraform apply` again.

## Optional Queue on Apply

Each pipeline can request an initial run through the Azure DevOps API:

```hcl
queue_on_apply = true
```

Use this only when you want to queue a run while creating/updating the pipeline. The recommended default is `false`.

## Security

- Never commit `personal_access_token`.
- Never commit `terraform.tfstate`, `terraform.tfstate.d/`, or backups.
- For CI, store the PAT as an Azure DevOps secret variable or GitHub secret.
- In production, prefer a remote Terraform backend, such as Azure Storage.

## Local Validation

```bash
cd pipelines_iac
terraform fmt -recursive
terraform init -backend=false
terraform validate
```
