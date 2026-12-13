resource "aws_elasticache_subnet_group" "this" {
  name       = "${var.name_prefix}-redis"
  subnet_ids = var.private_subnet_ids

  tags = merge(local.tags, { Name = "${var.name_prefix}-redis" })
}

resource "aws_security_group" "redis" {
  name        = "${var.name_prefix}-redis"
  description = "Acesso ao Redis a partir do cluster EKS"
  vpc_id      = var.vpc_id

  tags = merge(local.tags, { Name = "${var.name_prefix}-redis" })
}

resource "aws_vpc_security_group_ingress_rule" "redis" {
  for_each = toset(var.allowed_security_group_ids)

  security_group_id            = aws_security_group.redis.id
  referenced_security_group_id = each.value
  ip_protocol                  = "tcp"
  from_port                    = 6379
  to_port                      = 6379
  description                  = "Redis a partir de ${each.value}"
}

# Autenticação por IAM (Redis 7+): exige TLS em trânsito. O pod gera um token (URL assinada
# com SigV4, vale 15 minutos para abrir a conexão) e o usa como senha do usuário abaixo.
resource "aws_elasticache_user" "default" {
  count = var.iam_auth_enabled ? 1 : 0

  user_id       = "${var.name_prefix}-default-off"
  user_name     = "default"
  access_string = "off +get"
  engine        = "REDIS"

  # O grupo de usuários exige um usuário "default"; este fica desligado.
  no_password_required = true

  tags = merge(local.tags, { Name = "${var.name_prefix}-redis-default" })
}

resource "aws_elasticache_user" "iam" {
  count = var.iam_auth_enabled ? 1 : 0

  # Com IAM, user_id e user_name precisam ser iguais.
  user_id       = var.iam_user_name
  user_name     = var.iam_user_name
  access_string = var.iam_user_access_string
  engine        = "REDIS"

  authentication_mode {
    type = "iam"
  }

  tags = merge(local.tags, { Name = "${var.name_prefix}-redis-${var.iam_user_name}" })
}

resource "aws_elasticache_user_group" "this" {
  count = var.iam_auth_enabled ? 1 : 0

  engine        = "REDIS"
  user_group_id = "${var.name_prefix}-redis"
  user_ids      = [aws_elasticache_user.default[0].user_id, aws_elasticache_user.iam[0].user_id]

  tags = merge(local.tags, { Name = "${var.name_prefix}-redis" })
}

resource "aws_elasticache_replication_group" "this" {
  # Com IAM o ID muda (-iam): o ElastiCache não liga TLS + grupo de usuários em um grupo já criado
  # sem TLS (erro "User group based access control requires encryption-in-transit"), então o grupo
  # é substituído por um novo em vez de modificado.
  replication_group_id = var.iam_auth_enabled ? "${var.name_prefix}-redis-iam" : "${var.name_prefix}-redis"
  description          = "Cache do evaluation-service (${var.name_prefix})"

  engine               = "redis"
  engine_version       = var.engine_version
  node_type            = var.node_type
  port                 = 6379
  parameter_group_name = "default.redis7"

  num_cache_clusters         = var.num_cache_clusters
  automatic_failover_enabled = var.num_cache_clusters > 1
  multi_az_enabled           = var.num_cache_clusters > 1

  subnet_group_name  = aws_elasticache_subnet_group.this.name
  security_group_ids = [aws_security_group.redis.id]

  at_rest_encryption_enabled = true
  transit_encryption_enabled = var.transit_encryption_enabled || var.iam_auth_enabled
  user_group_ids             = var.iam_auth_enabled ? [aws_elasticache_user_group.this[0].user_group_id] : null
  snapshot_retention_limit   = var.snapshot_retention_limit
  apply_immediately          = true

  tags = merge(local.tags, { Name = "${var.name_prefix}-redis", Service = "evaluation-service" })

  lifecycle {
    precondition {
      condition     = !var.iam_auth_enabled || can(regex("^[7-9]", var.engine_version))
      error_message = "A autenticação IAM do ElastiCache exige Redis 7 ou superior (engine_version)."
    }
  }
}
