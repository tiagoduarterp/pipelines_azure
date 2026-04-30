output "pipeline_ids" {
  description = "IDs dos build definitions criados, indexados pela chave de var.pipelines."
  value = {
    for key, pipeline in module.build_definitions : key => pipeline.id
  }
}

output "pipeline_urls" {
  description = "URLs para abrir os pipelines criados, indexadas pela chave de var.pipelines."
  value = {
    for key, pipeline in module.build_definitions : key => "${trimsuffix(var.org_service_url, "/")}/${urlencode(var.pipelines[key].project_name)}/_build?definitionId=${pipeline.id}"
  }
}
