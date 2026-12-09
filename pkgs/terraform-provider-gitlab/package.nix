{
  buildTerraformProvider,
  fetchFromGitLab,
  go_1_27,
}:

buildTerraformProvider {
  namespace = "gitlabhq";
  name = "gitlab";
  version = "19.6.0";
  hash = "sha256-0eaZOeu/+b1OIVeRR0iG8oDYUxRTjGKv2faEgpoBHUQ=";
  modules = ./gomod2nix.toml;
  license = "MPL-2.0";

  # The GitHub repository under the registry namespace holds only docs.
  owner = "gitlab-org";
  fetcher = fetchFromGitLab;

  go = go_1_27;

  meta.description = "Terraform provider for GitLab";
}
