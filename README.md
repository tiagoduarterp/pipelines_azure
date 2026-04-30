# Azure DevOps Pipelines Templates + IaC

Repositorio para versionar templates YAML reutilizaveis e Terraform para criar pipelines no Azure DevOps.

## Objetivo

Centralizar os arquivos de pipeline em um unico repositorio (`Pipelines/pipelines_templates`) e permitir que os pipelines aparecam nos Azure DevOps Projects de destino, como `Projetos`, `Bolinha` ou outros.

O codigo das aplicacoes continua nos seus repositorios Azure DevOps. Este repositorio GitHub deve guardar:

- Templates e YAMLs de pipeline em `pipelines/`.
- Terraform de criacao/gestao das pipelines em `pipelines_iac/`.
- Documentacao.
- Um app Node.js minimo em `solid_foundation/` apenas como exemplo.

Nao versionar `.git/` internos de repositorios copiados, arquivos `.tfvars` reais, `terraform.tfstate` ou tokens.

## Estrutura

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

`solid_foundation/` e somente um exemplo local de aplicacao Node.js. No Azure DevOps, o repo real da aplicacao continua sendo `Projetos/solid_foundation`.

## Como Funciona

O Terraform cria um `azuredevops_build_definition` no project configurado em cada item de `var.pipelines`.

O YAML usado pela pipeline vem do repo central:

```text
Project: Pipelines
Repo:    pipelines_templates
Branch:  definida em branch_name
Path:    definido em yml_path
```

Exemplo atual:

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

Isso cria a pipeline `solid-foundation-build` no project `Projetos`, mas o YAML fica em `Pipelines/pipelines_templates`, no caminho `solid_foundation/azure-pipelines.yml`.

## Triggers

O YAML de `solid_foundation` usa:

```yaml
trigger: none
```

Isso evita que commits no repo de templates (`pipelines_templates`) acionem a pipeline da aplicacao.

O acionamento ocorre pelo repo da aplicacao:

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

Assim, commits no repo `Projetos/solid_foundation` em `main` ou `release/*` acionam a pipeline.

## Executando o Terraform

Crie um arquivo local a partir do exemplo:

```bash
cp pipelines_iac/environments/prd.tfvars.example pipelines_iac/environments/prd.tfvars
```

Nao commite esse arquivo. Ele e ignorado pelo `.gitignore`.

Prefira passar o PAT por variavel de ambiente:

```bash
export AZDO_PERSONAL_ACCESS_TOKEN="<seu-pat>"
```

Execute:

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

## Criando Uma Nova Pipeline

1. Crie um novo diretorio no repo de templates:

```text
pipelines/bolinha/azure-pipelines.yml
```

2. Configure o YAML apontando para o repo da aplicacao:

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

3. Adicione a pipeline no `prd.tfvars` local:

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

4. Rode `terraform plan` e `terraform apply`.

## Testando Pipelines Em Branch Separada

Para desenvolver uma nova pipeline sem afetar a branch principal do `pipelines_templates`:

```bash
cd pipelines
git checkout -b feature/bolinha-pipeline
```

Crie ou altere `pipelines/bolinha/azure-pipelines.yml`, faca commit e push:

```bash
git add bolinha/azure-pipelines.yml
git commit -m "Add bolinha pipeline"
git push -u origin feature/bolinha-pipeline
```

No `prd.tfvars` local, aponte a pipeline de teste para a branch:

```hcl
bolinha = {
  project_name   = "Bolinha"
  name           = "bolinha-build-dev"
  yml_path       = "bolinha/azure-pipelines.yml"
  branch_name    = "refs/heads/feature/bolinha-pipeline"
  queue_on_apply = true
}
```

Depois de estabilizar:

1. Faca merge da branch `feature/bolinha-pipeline` para `master`.
2. Altere `branch_name` para `refs/heads/master`.
3. Ajuste o nome final da pipeline, se necessario.
4. Rode `terraform apply` novamente.

## Queue Opcional No Apply

Cada pipeline pode pedir uma primeira execucao via API do Azure DevOps:

```hcl
queue_on_apply = true
```

Use isso apenas quando quiser enfileirar uma run ao criar/atualizar a pipeline. O padrao recomendado e `false`.

## Seguranca

- Nunca commitar `personal_access_token`.
- Nunca commitar `terraform.tfstate`, `terraform.tfstate.d/` ou backups.
- Para CI, guarde o PAT como secret variable no Azure DevOps ou secret do GitHub.
- Em producao, prefira backend remoto para Terraform state, por exemplo Azure Storage.

## Validacao Local

```bash
cd pipelines_iac
terraform fmt -recursive
terraform init -backend=false
terraform validate
```
