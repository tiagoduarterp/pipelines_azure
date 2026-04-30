variable "project_id" {
  description = "ID do Azure DevOps Project onde o pipeline sera criado."
  type        = string
}

variable "name" {
  description = "Nome do build definition."
  type        = string
}

variable "repository_id" {
  description = "ID do repositorio que contem o YAML do pipeline."
  type        = string
}

variable "branch_name" {
  description = "Branch do repositorio de pipelines onde o YAML existe."
  type        = string
}

variable "yml_path" {
  description = "Caminho do arquivo YAML dentro do repositorio de pipelines."
  type        = string
}
