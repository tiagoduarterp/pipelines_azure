variable "org_service_url" {
  description = "URL da organizacao Azure DevOps. Exemplo: https://dev.azure.com/minha-organizacao"
  type        = string
}

variable "personal_access_token" {
  description = "PAT do Azure DevOps com permissoes para ler repositorios e gerenciar build definitions."
  type        = string
  sensitive   = true
}

variable "pipelines_project_name" {
  description = "Nome do Azure DevOps Project onde o repo central de pipelines existe."
  type        = string
  default     = "Pipelines"
}

variable "pipelines_repo_name" {
  description = "Nome do repositorio central que contem os YAMLs e templates de pipeline."
  type        = string
  default     = "pipelines_templates"
}

variable "pipelines" {
  description = "Pipelines a criar, usando YAMLs armazenados no repositorio central de pipelines."
  type = map(object({
    project_name   = string
    name           = string
    yml_path       = string
    branch_name    = optional(string, "refs/heads/main")
    queue_on_apply = optional(bool, false)
  }))
  default = {
    solid_foundation = {
      project_name = "Projetos"
      name         = "solid-foundation-build"
      yml_path     = "solid_foundation/azure-pipelines.yml"
    }
  }
}
