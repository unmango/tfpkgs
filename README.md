# tfpkgs

[![CI](https://github.com/unmango/tfpkgs/actions/workflows/ci.yml/badge.svg)](https://github.com/unmango/tfpkgs/actions/workflows/ci.yml)
[![Cachix](https://img.shields.io/badge/cachix-unstoppablemango-blue.svg)](https://unstoppablemango.cachix.org)
[![License](https://img.shields.io/github/license/unmango/tfpkgs)](LICENSE)
[![Built with Nix](https://img.shields.io/badge/Built_With-Nix-5277C3.svg?logo=nixos&logoColor=white)](https://builtwithnix.org)
[![Last commit](https://img.shields.io/github/last-commit/unmango/tfpkgs)](https://github.com/unmango/tfpkgs/commits/main)
[![OpenTofu](https://img.shields.io/badge/OpenTofu-FFDA18?logo=opentofu&logoColor=black)](https://opentofu.org)
[![Hercules CI](https://hercules-ci.com/api/v1/site/github/account/unmango/project/tfpkgs/badge)](https://hercules-ci.com/github/unmango/tfpkgs)

Nix packages for the Terraform and OpenTofu ecosystem.

## Usage

```nix
{
  inputs.tfpkgs.url = "github:unmango/tfpkgs";

  # As an overlay, providing pkgs.tfpkgs
  nixpkgs.overlays = [ inputs.tfpkgs.overlays.default ];
}
```

The overlay composes [gomod2nix](https://github.com/nix-community/gomod2nix)'s overlay, so it also adds `pkgs.buildGoApplication` and `pkgs.gomod2nix`.

Providers install into the layout `terraform.withPlugins` and `opentofu.withPlugins` expect, so they can be used anywhere a nixpkgs provider can:

```nix
pkgs.opentofu.withPlugins (_: [ pkgs.tfpkgs.terraform-provider-sops ])
```

## Packages

Providers:

| Attribute | Upstream |
| --- | --- |
| `terraform-provider-bitbucket` | [DrFaust92/terraform-provider-bitbucket](https://github.com/DrFaust92/terraform-provider-bitbucket) |
| `terraform-provider-forgejo` | [svalabs/terraform-provider-forgejo](https://github.com/svalabs/terraform-provider-forgejo) |
| `terraform-provider-git` | [UnstoppableMango/terraform-provider-git](https://github.com/UnstoppableMango/terraform-provider-git) |
| `terraform-provider-gitea` | [go-gitea/terraform-provider-gitea](https://github.com/go-gitea/terraform-provider-gitea) |
| `terraform-provider-github` | [integrations/terraform-provider-github](https://github.com/integrations/terraform-provider-github) |
| `terraform-provider-gitlab` | [gitlab-org/terraform-provider-gitlab](https://gitlab.com/gitlab-org/terraform-provider-gitlab) |
| `terraform-provider-netgear` | [unmango/terraform-provider-netgear](https://github.com/unmango/terraform-provider-netgear) |
| `terraform-provider-pfsense` | [UnstoppableMango/terraform-provider-pfsense](https://github.com/UnstoppableMango/terraform-provider-pfsense) |
| `terraform-provider-pfsense-marshallford` | [marshallford/terraform-provider-pfsense](https://github.com/marshallford/terraform-provider-pfsense) |
| `terraform-provider-sops` | [carlpett/terraform-provider-sops](https://github.com/carlpett/terraform-provider-sops) |

Code generation tools from the [Terraform plugin codegen](https://developer.hashicorp.com/terraform/plugin/code-generation) toolchain:

| Attribute | Binary | Upstream |
| --- | --- | --- |
| `terraform-plugin-codegen-framework` | `tfplugingen-framework` | [hashicorp/terraform-plugin-codegen-framework](https://github.com/hashicorp/terraform-plugin-codegen-framework) |
| `terraform-plugin-codegen-openapi` | `tfplugingen-openapi` | [hashicorp/terraform-plugin-codegen-openapi](https://github.com/hashicorp/terraform-plugin-codegen-openapi) |

Backends:

| Attribute | Binary | Upstream |
| --- | --- | --- |
| `terraform-backend-git` | `terraform-backend-git` | [plumber-cd/terraform-backend-git](https://github.com/plumber-cd/terraform-backend-git) |

`terraform` is a shim exposing `opentofu` under the `terraform` name.

## Storing state in Git

`wrapTerraformBackendGit` wraps a terraform or opentofu CLI so every command runs under [terraform-backend-git](https://github.com/plumber-cd/terraform-backend-git)'s wrapper mode:

```nix
pkgs.tfpkgs.wrapTerraformBackendGit {
  terraform = pkgs.opentofu.withPlugins (p: [ p.hashicorp_null ]);
  repository = "git@github.com:me/state.git";
  ref = "main";
  state = "prod/terraform.tfstate";
}
```

The result provides a binary with the same name as the wrapped one (`tofu` or `terraform`).
`repository`, `ref`, `state`, `amend`, and `address` are optional.
Unset ones fall back to `TF_BACKEND_GIT_*` environment variables or a `terraform-backend-git.hcl` file.
`extraBackendArgs` and `extraGitArgs` pass further flags before and after the `git` subcommand.

The backend writes `git_http_backend.auto.tf` to the working directory, so run the wrapper from the configuration directory rather than using `-chdir`.

## Versioning

Releases are cut by [release-please](https://github.com/googleapis/release-please) from Conventional Commit messages.
The repository version carries little meaning: each package tracks its own upstream version, and a release only marks that packages were added, updated, or fixed.
A minor bump does not imply compatibility for any package, and a patch bump can still move a provider across a major upstream version.
Pin a tag or a commit in `flake.lock` for reproducibility, and read the package versions to learn what changed.

## Adding a provider

Create `pkgs/terraform-provider-<name>/package.nix`, in a directory named for the attribute you want:

```nix
{ buildTerraformProvider }:

buildTerraformProvider {
  namespace = "hashicorp";
  name = "null";
  version = "3.2.4";
  hash = "";
  modules = ./gomod2nix.toml;
  license = "MPL-2.0";
}
```

Start with an empty `hash` and a `gomod2nix.toml` containing only `schema = 3`, then:

```sh
nix build .#terraform-provider-null          # fill in the hash Nix reports
make gomod2nix PKG=terraform-provider-null   # pin the Go dependencies
```

Dependencies are pinned per module in `gomod2nix.toml` instead of a single `vendorHash`.
Everything under [pkgs/](pkgs/) is picked up automatically and exposed as a package, an entry in `checks`, and an attribute of the overlay.

`owner`, `repo`, and `rev` are derived from `namespace`, `name`, and `version`.
Override them when upstream does not follow the `<namespace>/terraform-provider-<name>` and `v<version>` convention.

## Updating

```sh
make update           # flake inputs
make update-package PKG=terraform-provider-null
```

`update-package` bumps the version and source hash with `nix-update`, then regenerates `gomod2nix.toml` for the new source.
