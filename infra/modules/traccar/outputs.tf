output "ecs_cluster_name" {

  value = aws_ecs_cluster.traccar.name

}

output "task_definition_family" {

  value = aws_ecs_task_definition.traccar.family

}

output "service_name" {
  value = aws_ecs_service.traccar.name
}