# nubesegura-terraform-modules

Biblioteca pública de bloques genéricos de Terraform para AWS, compartida por los proyectos de nubesegura. Un bloque
es una pieza de AWS con sus recursos estrechamente acoplados, valores seguros por defecto y sin lógica de aplicación.

Versión en inglés (la de referencia): [README.md](../README.md).

## Estado

Todavía no hay bloques publicados ni etiquetas de versión. Por ahora el repositorio contiene las reglas, la plantilla
de Terragrunt y las verificaciones que todo bloque debe pasar. Las versiones se registran en
[CHANGELOG.md](../CHANGELOG.md).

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
