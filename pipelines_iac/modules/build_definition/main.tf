resource "azuredevops_build_definition" "this" {
  project_id = var.project_id
  name       = var.name

  repository {
    repo_type   = "TfsGit"
    repo_id     = var.repository_id
    branch_name = var.branch_name
    yml_path    = var.yml_path
  }

  ci_trigger {
    use_yaml = true
  }

  features {
    skip_first_run = false
  }
}
