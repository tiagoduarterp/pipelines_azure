data "azuredevops_project" "pipelines" {
  name = var.pipelines_project_name
}

data "azuredevops_project" "target_projects" {
  for_each = toset(distinct([
    for pipeline in var.pipelines : pipeline.project_name
  ]))

  name = each.value
}

data "azuredevops_git_repository" "pipelines" {
  project_id = data.azuredevops_project.pipelines.id
  name       = var.pipelines_repo_name
}
