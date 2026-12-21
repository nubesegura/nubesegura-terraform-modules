# Naming segment shared by every environment, read by root.hcl and by the _envcommon files that need it.
# Names follow <acronym>-<region>-<context>[-<descriptor>]-<env-type>.
locals {
  # `context` is the same in every environment, so it lives here and not in env.hcl.
  context = "<context>"
}
