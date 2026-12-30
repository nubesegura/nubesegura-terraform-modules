# nubesegura-terraform-modules

Biblioteca pública de bloques genéricos de Terraform para AWS y Google Cloud, compartida por los
proyectos de nubesegura. Un bloque es una pieza de nube con sus recursos estrechamente acoplados,
valores seguros por defecto y sin lógica de aplicación.

Versión en inglés (la de referencia): [README.md](../README.md).

## Bloques

### AWS

| Bloque | Qué crea |
|---|---|
| [acm-certificate](../blocks/aws/acm-certificate/) | Certificado público para uno o varios nombres de host, validado por DNS; no crea registros DNS |
| [alb](../blocks/aws/alb/) | Balanceador de aplicación con HTTPS, validación de token opcional por regla, logs de acceso y web ACL |
| [appsync-events](../blocks/aws/appsync-events/) | API de eventos de AppSync con espacios de canales, solo Cognito e IAM, logs cifrados |
| [appsync-graphql](../blocks/aws/appsync-graphql/) | API GraphQL de AppSync con Cognito, fuentes de datos, resolvers y logs cifrados |
| [cloudfront-distribution](../blocks/aws/cloudfront-distribution/) | Distribución con control de acceso al origen para S3 y URL de funciones, y cabeceras de seguridad |
| [cloudwatch-alarm](../blocks/aws/cloudwatch-alarm/) | Conjunto de alarmas de CloudWatch sobre métricas simples o expresiones de métricas que avisan a temas SNS |
| [cognito-user-pool](../blocks/aws/cognito-user-pool/) | Grupo de usuarios creados solo por un administrador y clientes públicos sin secreto |
| [dynamodb-table](../blocks/aws/dynamodb-table/) | Tabla bajo demanda cifrada con clave de ordenación, stream y expiración opcionales, y alarmas de limitación (activas por defecto) |
| [ec2-autoscaling](../blocks/aws/ec2-autoscaling/) | Plantilla de lanzamiento y grupo de Auto Scaling con hooks de ciclo de vida y escalado por objetivo; por sí solo no reemplaza ningún servidor |
| [ecr-repository](../blocks/aws/ecr-repository/) | Repositorio privado con etiquetas inmutables, escaneo al subir, cifrado con KMS y expiración de imágenes |
| [ecs-cluster](../blocks/aws/ecs-cluster/) | Clúster de ECS con Container Insights |
| [ecs-service](../blocks/aws/ecs-service/) | Servicio de Fargate en subredes privadas, con reversión de despliegues fallidos |
| [ecs-task](../blocks/aws/ecs-task/) | Definición de tarea de Fargate con un contenedor, sus roles y su grupo de logs |
| [eks-cluster](../blocks/aws/eks-cluster/) | Clúster de EKS privado con secretos y logs del plano de control cifrados, autenticación por API y protección contra borrado |
| [eks-node-group](../blocks/aws/eks-node-group/) | Grupo de nodos administrado de EKS con metadatos endurecidos, discos cifrados y etiquetas propagadas |
| [eks-pod-identity](../blocks/aws/eks-pod-identity/) | Rol de IAM de una cuenta de servicio de Kubernetes, con su política en línea y su asociación de EKS Pod Identity |
| [elasticache-redis](../blocks/aws/elasticache-redis/) | Grupo de replicación de Redis sin modo clúster, cifrado en tránsito y en reposo |
| [event-bus](../blocks/aws/event-bus/) | Bus de eventos propio, publicación solo desde la cuenta, archivo |
| [eventbridge-rule](../blocks/aws/eventbridge-rule/) | Regla con un destino, reintentos y cola de mensajes fallidos |
| [kms-key](../blocks/aws/kms-key/) | Llave administrada por el cliente con rotación, alias y sentencias de política adicionales o de reemplazo opcionales |
| [lambda-function](../blocks/aws/lambda-function/) | Función de Python con su rol, logs, alias, alarmas y disparador opcional de cola o stream |
| [lambda-layer](../blocks/aws/lambda-layer/) | Versión de capa a partir de un objeto de S3 |
| [nat-scheduler](../blocks/aws/nat-scheduler/) | Horarios, rol y permisos para encender y apagar un NAT gateway |
| [rds-postgres](../blocks/aws/rds-postgres/) | Instancia PostgreSQL privada y cifrada, TLS obligatorio, contraseña maestra administrada por RDS |
| [rest-api](../blocks/aws/rest-api/) | API REST regional con autorizador de Cognito y dominio propio |
| [s3-bucket](../blocks/aws/s3-bucket/) | Bucket privado con versiones, cifrado con KMS y política solo TLS |
| [secretsmanager-secret](../blocks/aws/secretsmanager-secret/) | Secreto cifrado con política solo TLS, primer valor de solo escritura y rotación opcionales |
| [security-group](../blocks/aws/security-group/) | Grupo de seguridad con un recurso por cada regla de entrada y de salida |
| [sns-topic](../blocks/aws/sns-topic/) | Tema con política solo TLS, cifrado con llave del cliente salvo que se renuncie a ella |
| [sqs-queue](../blocks/aws/sqs-queue/) | Cola cifrada con política solo TLS y redirección opcional |
| [vpc](../blocks/aws/vpc/) | VPC con dos subredes públicas y dos privadas, internet gateway, tablas de rutas y endpoint de S3 |
| [websocket-api](../blocks/aws/websocket-api/) | API WebSocket con autorizador Lambda, despliegues explícitos, límites, logs cifrados y dominio opcional |

### Google Cloud

| Bloque | Qué crea |
|---|---|
| [alert-policies](../blocks/gcp/alert-policies/) | Políticas de alerta sobre métricas, PromQL o entradas de log que avisan a tus canales |
| [kms-keyring](../blocks/gcp/kms-keyring/) | Llavero con llaves que rotan y no se pueden destruir, y quién puede usar cada una |
| [secret](../blocks/gcp/secret/) | Secreto en una región, vacío o con un valor de solo escritura, y sus lectores |
| [storage-bucket](../blocks/gcp/storage-bucket/) | Bucket privado y versionado con borrado recuperable, llave propia opcional y permisos por prefijo |
| [workload-service-account](../blocks/gcp/workload-service-account/) | Cuenta de servicio sin llaves y quién puede actuar como ella |

Cada bloque tiene su propio README (en inglés) con un ejemplo y sus entradas y salidas, y una configuración ejecutable
en `examples/basic/`. Las versiones son etiquetas `vX.Y.Z`, registradas en [CHANGELOG.md](../CHANGELOG.md).

## Modelo de tres capas

| Capa | Dónde vive | Contenido |
|---|---|---|
| Bloques | este repositorio, `blocks/aws/<nombre>/` y `blocks/gcp/<nombre>/` | Bloques genéricos de Terraform, versionados por etiqueta |
| Componentes | cada repositorio de aplicación | Composiciones de bloques para una aplicación |
| Unidades de Terragrunt | cada repositorio de aplicación | Ambientes, regiones, estado y valores de cuenta |

Este repositorio no contiene ambientes, estado, valores de cuenta ni unidades de Terragrunt. La
[plantilla de Terragrunt](../templates/terragrunt/) es un punto de partida que los repositorios de aplicación copian;
nada la lee en tiempo de ejecución.

## Uso de un bloque

Fija el bloque por etiqueta, nunca por rama. `<cloud>` es `aws` o `gcp`:

```hcl
module "example" {
  source = "git::https://github.com/nubesegura/nubesegura-terraform-modules.git//blocks/<cloud>/<name>?ref=vX.Y.Z"
}
```

Una sola versión cubre todo el repositorio. Cada línea del changelog nombra el bloque afectado, para que puedas omitir
los cambios de bloques que no usas. Los cambios incompatibles se marcan con **BREAKING** y el paso de migración.
Hasta la v0.12.0 los bloques de AWS estaban en `blocks/<nombre>`.

Los bloques construyen los nombres de los recursos con las partes que les pasas (`context`, `region_code`, `env_type`,
descriptor opcional) y toman las etiquetas obligatorias del `default_tags` de tu proveedor (`default_labels` en Google Cloud).

## Versiones soportadas

| Herramienta | Versión |
|---|---|
| Terraform | `~> 1.16` (la CI usa 1.16.2) |
| Proveedor `hashicorp/aws` | `>= 6.37.0, < 7.0.0` |
| Proveedor `hashicorp/google` (solo `blocks/gcp/`) | `>= 8.0.0, < 9.0.0` |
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
