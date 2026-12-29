# nubesegura-terraform-modules

Biblioteca pública de bloques genéricos de Terraform para AWS, compartida por los proyectos de nubesegura. Un bloque
es una pieza de AWS con sus recursos estrechamente acoplados, valores seguros por defecto y sin lógica de aplicación.

Versión en inglés (la de referencia): [README.md](../README.md).

## Bloques

| Bloque | Qué crea |
|---|---|
| [acm-certificate](../blocks/acm-certificate/) | Certificado público para uno o varios nombres de host, validado por DNS; no crea registros DNS |
| [alb](../blocks/alb/) | Balanceador de aplicación con HTTPS, validación de token opcional por regla, logs de acceso y web ACL |
| [appsync-events](../blocks/appsync-events/) | API de eventos de AppSync con espacios de canales, solo Cognito e IAM, logs cifrados |
| [appsync-graphql](../blocks/appsync-graphql/) | API GraphQL de AppSync con Cognito, fuentes de datos, resolvers y logs cifrados |
| [cloudfront-distribution](../blocks/cloudfront-distribution/) | Distribución con control de acceso al origen para S3 y URL de funciones, y cabeceras de seguridad |
| [cloudwatch-alarm](../blocks/cloudwatch-alarm/) | Conjunto de alarmas de CloudWatch sobre métricas simples o expresiones de métricas que avisan a temas SNS |
| [cognito-user-pool](../blocks/cognito-user-pool/) | Grupo de usuarios creados solo por un administrador y clientes públicos sin secreto |
| [dynamodb-table](../blocks/dynamodb-table/) | Tabla bajo demanda cifrada con clave de ordenación, stream y expiración opcionales, y alarmas de limitación (activas por defecto) |
| [ec2-autoscaling](../blocks/ec2-autoscaling/) | Plantilla de lanzamiento y grupo de Auto Scaling con hooks de ciclo de vida y escalado por objetivo; por sí solo no reemplaza ningún servidor |
| [ecr-repository](../blocks/ecr-repository/) | Repositorio privado con etiquetas inmutables, escaneo al subir, cifrado con KMS y expiración de imágenes |
| [ecs-cluster](../blocks/ecs-cluster/) | Clúster de ECS con Container Insights |
| [ecs-service](../blocks/ecs-service/) | Servicio de Fargate en subredes privadas, con reversión de despliegues fallidos |
| [ecs-task](../blocks/ecs-task/) | Definición de tarea de Fargate con un contenedor, sus roles y su grupo de logs |
| [eks-pod-identity](../blocks/eks-pod-identity/) | Rol de IAM de una cuenta de servicio de Kubernetes, con su política en línea y su asociación de EKS Pod Identity |
| [elasticache-redis](../blocks/elasticache-redis/) | Grupo de replicación de Redis sin modo clúster, cifrado en tránsito y en reposo |
| [event-bus](../blocks/event-bus/) | Bus de eventos propio, publicación solo desde la cuenta, archivo |
| [eventbridge-rule](../blocks/eventbridge-rule/) | Regla con un destino, reintentos y cola de mensajes fallidos |
| [kms-key](../blocks/kms-key/) | Llave administrada por el cliente con rotación, alias y sentencias de política adicionales o de reemplazo opcionales |
| [lambda-function](../blocks/lambda-function/) | Función de Python con su rol, logs, alias, alarmas y disparador opcional de cola o stream |
| [lambda-layer](../blocks/lambda-layer/) | Versión de capa a partir de un objeto de S3 |
| [nat-scheduler](../blocks/nat-scheduler/) | Horarios, rol y permisos para encender y apagar un NAT gateway |
| [rds-postgres](../blocks/rds-postgres/) | Instancia PostgreSQL privada y cifrada, TLS obligatorio, contraseña maestra administrada por RDS |
| [rest-api](../blocks/rest-api/) | API REST regional con autorizador de Cognito y dominio propio |
| [s3-bucket](../blocks/s3-bucket/) | Bucket privado con versiones, cifrado con KMS y política solo TLS |
| [secretsmanager-secret](../blocks/secretsmanager-secret/) | Secreto cifrado con política solo TLS, primer valor de solo escritura y rotación opcionales |
| [security-group](../blocks/security-group/) | Grupo de seguridad con un recurso por cada regla de entrada y de salida |
| [sns-topic](../blocks/sns-topic/) | Tema con política solo TLS, cifrado con llave del cliente salvo que se renuncie a ella |
| [sqs-queue](../blocks/sqs-queue/) | Cola cifrada con política solo TLS y redirección opcional |
| [vpc](../blocks/vpc/) | VPC con dos subredes públicas y dos privadas, internet gateway, tablas de rutas y endpoint de S3 |
| [websocket-api](../blocks/websocket-api/) | API WebSocket con autorizador Lambda, despliegues explícitos, límites, logs cifrados y dominio opcional |

Cada bloque tiene su propio README (en inglés) con un ejemplo y sus entradas y salidas, y una configuración ejecutable
en `examples/basic/`. Las versiones son etiquetas `vX.Y.Z`, registradas en [CHANGELOG.md](../CHANGELOG.md).

## Modelo de tres capas

| Capa | Dónde vive | Contenido |
|---|---|---|
| Bloques | este repositorio, `blocks/<nombre>/` | Bloques genéricos de Terraform, versionados por etiqueta |
| Componentes | cada repositorio de aplicación | Composiciones de bloques para una aplicación |
| Unidades de Terragrunt | cada repositorio de aplicación | Ambientes, regiones, estado y valores de cuenta |

Este repositorio no contiene ambientes, estado, valores de cuenta ni unidades de Terragrunt. La
[plantilla de Terragrunt](../templates/terragrunt/) es un punto de partida que los repositorios de aplicación copian;
nada la lee en tiempo de ejecución.

## Uso de un bloque

Fija el bloque por etiqueta, nunca por rama:

```hcl
module "example" {
  source = "git::https://github.com/nubesegura/nubesegura-terraform-modules.git//blocks/<name>?ref=vX.Y.Z"
}
```

Una sola versión cubre todo el repositorio. Cada línea del changelog nombra el bloque afectado, para que puedas omitir
los cambios de bloques que no usas. Los cambios incompatibles se marcan con **BREAKING** y el paso de migración.

Los bloques construyen los nombres de los recursos con las partes que les pasas (`context`, `region_code`, `env_type`,
descriptor opcional) y toman las etiquetas obligatorias del `default_tags` de tu proveedor.

## Versiones soportadas

| Herramienta | Versión |
|---|---|
| Terraform | `~> 1.16` (la CI usa 1.16.2) |
| Proveedor `hashicorp/aws` | `>= 6.37.0, < 7.0.0` |
| Terragrunt (solo la plantilla) | 1.1.5 |

## Contribuir

Las reglas de versiones, los pasos de publicación y el contrato de bloques están en
[CONTRIBUTING.md](../CONTRIBUTING.md) (en inglés). Corre las mismas verificaciones que la CI antes de hacer push:

```bash
bash scripts/ci_local.sh          # todos los jobs
bash scripts/ci_local.sh <job>    # fmt, validate, tflint, test, docs, actionlint, secrets
```

## Licencia

Apache License 2.0. Ver [LICENSE](../LICENSE).
