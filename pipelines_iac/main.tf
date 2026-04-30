module "build_definitions" {
  source   = "./modules/build_definition"
  for_each = var.pipelines

  project_id    = data.azuredevops_project.target_projects[each.value.project_name].id
  name          = each.value.name
  repository_id = data.azuredevops_git_repository.pipelines.id
  branch_name   = each.value.branch_name
  yml_path      = each.value.yml_path
}

resource "null_resource" "queue_pipeline" {
  for_each = {
    for key, pipeline in var.pipelines : key => pipeline
    if pipeline.queue_on_apply
  }

  triggers = {
    pipeline_id = module.build_definitions[each.key].id
    config_hash = sha1(jsonencode({
      project_name = each.value.project_name
      name         = each.value.name
      yml_path     = each.value.yml_path
      branch_name  = each.value.branch_name
    }))
  }

  provisioner "local-exec" {
    environment = {
      AZDO_PAT = var.personal_access_token
    }

    command = <<EOT
curl -fsS -u ":$AZDO_PAT" \
  -H "Content-Type: application/json" \
  -X POST \
  "${trimsuffix(var.org_service_url, "/")}/${urlencode(each.value.project_name)}/_apis/build/builds?api-version=7.1" \
  -d "{\"definition\":{\"id\":${module.build_definitions[each.key].id}}}"
EOT
  }
}
