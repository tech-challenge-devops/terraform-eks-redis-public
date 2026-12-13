variable "name_prefix" {
  description = "Prefixo dos recursos (ex.: togglemaster-dev)"
  type        = string
}

variable "vpc_id" {
  description = "VPC do cluster"
  type        = string
}

variable "private_subnet_ids" {
  description = "Subnets privadas para o subnet group"
  type        = list(string)
}

variable "allowed_security_group_ids" {
  description = "Security Groups liberados na porta 6379 (ex.: o SG do cluster EKS)"
  type        = list(string)
  default     = []
}

variable "node_type" {
  description = "Tipo do nó. O padrão é Graviton (cache.t4g.*), mais barato que x86."
  type        = string
  default     = "cache.t4g.micro"
}

variable "engine_version" {
  description = "Versão do Redis"
  type        = string
  default     = "7.1"
}

variable "num_cache_clusters" {
  description = "Nós no replication group (1 = só o primário; 2+ habilita failover)"
  type        = number
  default     = 1
}

variable "transit_encryption_enabled" {
  description = "TLS em trânsito (a REDIS_URL passa a usar rediss://)"
  type        = bool
  default     = false
}

variable "snapshot_retention_limit" {
  description = "Dias de snapshot automático (0 desliga)"
  type        = number
  default     = 0
}

variable "tags" {
  description = "Tags aplicadas a todos os recursos"
  type        = map(string)
  default     = {}
}

variable "iam_auth_enabled" {
  description = "Login por IAM no lugar de senha: cria o usuário IAM e o grupo de usuários e liga o TLS em trânsito. Ligar isso em um grupo existente SUBSTITUI o grupo de replicação (o endpoint muda)"
  type        = bool
  default     = false
}

variable "iam_user_name" {
  description = "Nome do usuário IAM do Redis (user_id e user_name iguais)"
  type        = string
  default     = "evaluation"
}

variable "iam_user_access_string" {
  description = "Permissões do usuário no Redis (ACL)"
  type        = string
  default     = "on ~* +@all -@dangerous"
}
