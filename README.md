# terraform-eks-redis

Módulo Terraform que cria o **Amazon ElastiCache for Redis** do ToggleMaster: o
cache do `evaluation-service` (o *hot path* que decide `true`/`false`). Fica em
subnets privadas, com a porta 6379 liberada só para os Security Groups
informados (o do cluster EKS).

Consumido pelo [`terraform-eks-infra`](https://github.com/tech-challenge-devops/terraform-eks-infra-public).

## Uso

```hcl
module "redis" {
  source = "git::https://github.com/tech-challenge-devops/terraform-eks-redis-public.git?ref=v1.0.0"

  name_prefix                = "togglemaster-dev"
  vpc_id                     = module.vpc.vpc_id
  private_subnet_ids         = module.vpc.private_subnet_ids
  allowed_security_group_ids = [module.eks.cluster_security_group_id]

  tags = local.common_tags
}
```

O output `redis_url` é o valor de `REDIS_URL` no Secret do evaluation-service.

## Variáveis

| Nome | Padrão | Descrição |
| --- | --- | --- |
| `name_prefix` | — | Prefixo dos recursos |
| `vpc_id` | — | VPC do cluster |
| `private_subnet_ids` | — | Subnets privadas |
| `allowed_security_group_ids` | `[]` | SGs liberados na porta 6379 |
| `node_type` | `cache.t4g.micro` (Graviton) | Tipo do nó |
| `engine_version` | `7.1` | Versão do Redis |
| `num_cache_clusters` | `1` | 2 ou mais habilitam réplica e failover Multi-AZ |
| `transit_encryption_enabled` | `false` | TLS (`rediss://`) |
| `iam_auth_enabled` | `false` | Login por IAM: cria usuário + grupo de usuários e liga o TLS. **Substitui** o grupo de replicação existente (o endpoint muda) |
| `iam_user_name` | `evaluation` | Usuário IAM do Redis |
| `iam_user_access_string` | `on ~* +@all -@dangerous` | ACL do usuário |
| `snapshot_retention_limit` | `0` | Dias de snapshot |
| `tags` | `{}` | Tags |

## Login por IAM

Com `iam_auth_enabled = true` o pod não usa senha: gera um token (URL `GET http://<replication_group_id>/?Action=connect&User=<usuário>`
assinada com SigV4, serviço `elasticache`, válida por 15 minutos para abrir a conexão) e o envia como senha do usuário.
A role do pod precisa de `elasticache:Connect` no grupo de replicação e no usuário (outputs `replication_group_arn` e
`iam_user_arn`; o módulo terraform-eks-iam aceita isso em `elasticache_connect_arns`). Conexões longas devem ser recicladas
antes de 12 horas. Ainda não testado contra um ElastiCache real.

## Outputs

`primary_endpoint`, `port`, `redis_url` e `security_group_id`.

## Por que Redis aqui

O evaluation-service responde a cada avaliação de flag. Consultar o
flag-service e o targeting-service a cada requisição seria lento; o Redis guarda
a flag e a regra por alguns segundos, em memória, e a resposta sai sem ir ao
PostgreSQL.

## Custo e desligamento

Um nó `cache.t4g.micro` custa na ordem de US$ 12 por mês. **O ElastiCache não pode ser parado** (só apagado),
então ele não entra na agenda de liga/desliga do `terraform-eks-scheduler`. Para um ambiente que fica
semanas sem uso, desligue o módulo (`enable_redis = false` no infra) e ele é recriado, vazio, quando voltar:
é só cache, nada se perde.

## Tags

Todos os recursos recebem `var.tags` + `Module=terraform-eks-redis`, `Component=redis` e `Name`.
