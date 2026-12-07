# Ceylon Estates infrastructure preparation

This directory prepares the selected single-VM deployment using the existing ACR and user-assigned `AcrPull` identity. Terraform is configured to create VM networking and VM resources in East Asia while looking up the existing resource group, ACR, and identity. It does not create a registry or a role assignment. No Azure plan or apply has been run as part of this local preparation.

The repository's base `compose.yaml` remains the local/CI configuration and includes service health checks. It uses unauthenticated MongoDB for local development only. Ansible writes a production Compose file to `/opt/ceylon-estates/compose.yaml`, serves HTTP on port 80, keeps authenticated MongoDB on the internal Compose network, and uses the `bootstrap` image tags by default. Set `CEYLON_IMAGE_TAG` to the matching commit tag to select another immutable image version. The Jenkins pipeline builds and tags images locally by commit; it does not push them or deploy because no registry-push or SSH deployment credential is configured in the repository.

## Inputs kept outside Git

- Azure subscription ID, passed to Terraform at plan/apply time.
- SSH public key, passed as a Terraform input. Keep its private key under the user's SSH directory, never in this repository.
- SSH source CIDR, restricted to the operator's public address (prefer `/32`).
- Ansible connection values: `CEYLON_VM_PUBLIC_IP`, `CEYLON_SSH_PRIVATE_KEY`; optionally `CEYLON_IMAGE_TAG`.
- Ansible creates a random MongoDB root password once on the VM and stores it in `/opt/ceylon-estates/.env` with mode `0600`. The authenticated database URI stays inside the Compose network; MongoDB has no published host port.

Terraform state and variable files are ignored by the repository. Do not put service-principal credentials or Azure access tokens in Terraform variables, Ansible vars, or Git.

## Cost and access notes

The default design uses a continuously running `Standard_B2s` VM, a 64 GB Standard SSD OS disk, and a static public IP. These are billable Azure resources if provisioned. Existing Container Apps and Log Analytics resources may also incur charges. Review current Azure pricing and subscription terms before any future deployment.

The NSG allows public HTTP and restricts SSH to the required `ssh_source_cidr`; supply the operator's public IPv4 address with `/32`. MongoDB is authenticated and not published. No TLS/domain configuration, automated image push/deploy, or MongoDB backup is included yet.

## Validation and next deployment step

For local checks, run `terraform fmt -check` and `terraform validate` from `infrastructure/terraform` (provider plugins must already be initialized); these do not create Azure resources. Run `ansible-playbook --syntax-check infrastructure/ansible/playbook.yml` and `docker compose config` from the repository root. Ansible cannot test SSH connectivity until a VM exists and its public IP is assigned. `terraform plan` reads Azure state and requires credentials; no plan or apply was run here. Applying the plan would create billable resources and is outside this setup.
