output "primary_endpoint" {
  description = "Host do nó primário"
  value       = aws_elasticache_replication_group.this.primary_endpoint_address
}

output "port" {
  description = "Porta do Redis"
  value       = aws_elasticache_replication_group.this.port
}

output "redis_url" {
  description = "REDIS_URL do evaluation-service"
  value = format(
    "%s://%s:%d/0",
    var.transit_encryption_enabled || var.iam_auth_enabled ? "rediss" : "redis",
    aws_elasticache_replication_group.this.primary_endpoint_address,
    aws_elasticache_replication_group.this.port,
  )
}

output "security_group_id" {
  description = "Security Group do Redis"
  value       = aws_security_group.redis.id
}

output "replication_group_id" {
  description = "ID do grupo de replicação (entra no token IAM como host assinado)"
  value       = aws_elasticache_replication_group.this.replication_group_id
}

output "replication_group_arn" {
  description = "ARN do grupo de replicação (elasticache:Connect)"
  value       = aws_elasticache_replication_group.this.arn
}

output "iam_user_name" {
  description = "Usuário IAM do Redis (null sem iam_auth_enabled)"
  value       = try(aws_elasticache_user.iam[0].user_name, null)
}

output "iam_user_arn" {
  description = "ARN do usuário IAM do Redis (elasticache:Connect; null sem iam_auth_enabled)"
  value       = try(aws_elasticache_user.iam[0].arn, null)
}
