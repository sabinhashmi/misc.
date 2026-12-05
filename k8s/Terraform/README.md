# Avira — Azure Infrastructure (Terraform)

Provisions a single Azure VM running k3s (lightweight Kubernetes) with all
three Avira services deployed automatically on first boot. One command goes
from nothing to a live environment.

---

## Architecture

```
Azure Region: UK South
└── Resource Group: avira-rg  ← logical container; delete this = delete everything
    │
    ├── Virtual Network (VNet): 10.0.0.0/16
    │   └── Subnet: avira-subnet (10.0.1.0/24)
    │       └── NSG (firewall): ports 22, 80, 443, 6443 open
    │
    ├── Static Public IP: avira-pip
    │   └── Known BEFORE VM is created → injected into k8s ingress at apply time
    │
    ├── Network Interface (NIC): avira-nic
    │   ├── Private IP: auto-assigned from 10.0.1.0/24
    │   └── Public IP: avira-pip (attached)
    │
    └── Virtual Machine: avira-vm (Ubuntu 22.04 LTS, Standard_B2s)
        └── cloud-init runs on first boot:
            ├── Installs k3s
            ├── Clones this repo from GitLab
            ├── Patches AVIRA_VM_IP placeholder → real IP in manifests
            ├── Creates Kubernetes secrets (GitLab registry, app secrets)
            └── Applies k8s-manifests/ → 3 pods running
                ├── pilot     → http://pilot.YOUR_IP.nip.io
                ├── supplier  → http://supplier.YOUR_IP.nip.io
                └── fastapi   → http://api.YOUR_IP.nip.io
```

### What is nip.io?

`pilot.1.2.3.4.nip.io` automatically resolves to `1.2.3.4` via DNS — no domain
registration needed. Perfect for development. The ingress routes by hostname, so
each subdomain goes to the correct Kubernetes service.

---

## File Structure

```
Terraform/
├── providers.tf              ← Azure provider plugin declaration
├── variables.tf              ← Input variable definitions (types, descriptions, defaults)
├── main.tf                   ← Network resources: VNet, Subnet, NSG, Public IP, NIC
├── vm.tf                     ← VM resource + cloud-init template rendering
├── outputs.tf                ← Values printed after apply (IPs, URLs, SSH commands)
├── terraform.tfvars.example  ← Template to copy → terraform.tfvars (safe to commit)
├── terraform.tfvars          ← YOUR secrets and values (git-ignored, never commit)
├── .gitignore                ← Ignores state files, tfvars, .terraform/, .pem files
├── templates/
│   └── cloud-init.yaml       ← VM startup script template (${placeholders} filled by Terraform)
└── README.md                 ← This file
```

### Why separate files?

Terraform reads ALL `.tf` files in a directory — splitting is convention, not
requirement. The convention groups by concern:
- `providers.tf` — what cloud we're talking to
- `variables.tf` — what can be configured from outside
- `main.tf` — the network (infrastructure foundation)
- `vm.tf` — the compute (depends on network)
- `outputs.tf` — what to tell the user after apply

---

## Prerequisites

| Tool | Where to get it |
|------|----------------|
| Terraform ≥ 1.3 | Pre-installed in **Azure Cloud Shell** — recommended |
| Azure CLI (`az`) | Pre-installed in Azure Cloud Shell |
| Azure account | Your existing student account |
| GitLab Personal Access Token | GitLab → Settings → Access Tokens (scopes: `read_registry` + `read_repository`) |
| Supabase service role key | Supabase Dashboard → Project Settings → API |

**Recommended: use Azure Cloud Shell** (`>_` button in portal.azure.com).
No installs, auto-authenticated, persistent storage.

---

## First-Time Setup

### Step 1 — Generate SSH key (Cloud Shell, one time only)

```bash
ssh-keygen -t rsa -b 4096 -f ~/.ssh/avira_key
cat ~/.ssh/avira_key.pub   # copy this output for terraform.tfvars
```

### Step 2 — Clone repo and configure variables

```bash
git clone https://gitlab.com/sabinhashmi/k8s.git
cd k8s/Terraform

cp terraform.tfvars.example terraform.tfvars
nano terraform.tfvars   # fill in all values
```

### Step 3 — Initialise Terraform

Downloads the `azurerm` provider plugin. Run once per machine/Cloud Shell session.

```bash
terraform init
```

Expected output:
```
Terraform has been successfully initialized!
```

### Step 4 — Preview changes (dry run)

Shows exactly what will be created. No changes made.

```bash
terraform plan
```

Look for: `Plan: 7 to add, 0 to change, 0 to destroy.`

### Step 5 — Apply

Creates all resources. Azure takes ~2 minutes for the VM. cloud-init runs
for another ~3-5 minutes installing k3s and deploying pods.

```bash
terraform apply
```

Type `yes` when prompted. After it completes, Terraform prints:

```
Outputs:

vm_public_ip     = "20.77.xxx.xxx"
ssh_command      = "ssh aviraadmin@20.77.xxx.xxx"
pilot_url        = "http://pilot.20.77.xxx.xxx.nip.io"
supplier_url     = "http://supplier.20.77.xxx.xxx.nip.io"
api_url          = "http://api.20.77.xxx.xxx.nip.io"
watch_setup_log  = "ssh aviraadmin@20.77.xxx.xxx 'sudo tail -f /var/log/avira-setup.log'"
check_pods       = "ssh aviraadmin@20.77.xxx.xxx 'sudo k3s kubectl get pods'"
```

### Step 6 — Watch setup progress

The VM is still running cloud-init. Stream its log:

```bash
ssh -i ~/.ssh/avira_key aviraadmin@YOUR_IP 'sudo tail -f /var/log/avira-setup.log'
```

Setup is complete when you see `Setup complete!` in the log.

### Step 7 — Verify pods are running

```bash
ssh -i ~/.ssh/avira_key aviraadmin@YOUR_IP 'sudo k3s kubectl get pods'
```

Expected:
```
NAME                        READY   STATUS    RESTARTS
fastapi-xxxx-xxxx           1/1     Running   0
pilot-xxxx-xxxx             1/1     Running   0
supplier-xxxx-xxxx          1/1     Running   0
```

Open `http://pilot.YOUR_IP.nip.io` in a browser.

---

## Variables Reference

| Variable | Default | Description |
|----------|---------|-------------|
| `location` | `UK South` | Azure region |
| `resource_group_name` | `avira-rg` | Resource group name |
| `vm_size` | `Standard_B2s` | VM SKU (2 vCPU / 4 GB RAM) |
| `admin_username` | `aviraadmin` | Linux user on the VM |
| `ssh_public_key` | — | Content of `~/.ssh/avira_key.pub` |
| `gitlab_namespace` | `sabinhashmi` | GitLab namespace |
| `gitlab_username` | — | GitLab username |
| `gitlab_token` | — | GitLab PAT (`read_registry` + `read_repository`) |
| `supabase_url` | — | `https://xxxx.supabase.co` |
| `supabase_service_role_key` | — | Service role key (server-side only) |
| `trustap_api_key` | — | TrustAp API key |
| `trustap_webhook_secret` | `""` | Leave empty in development |

---

## How the IP Injection Works

The k8s ingress manifest (`k8s-manifests/ingress.yaml`) uses `AVIRA_VM_IP` as a
placeholder hostname. Here is what happens at `terraform apply`:

```
1. azurerm_public_ip.main is created first (Static allocation)
   → Azure assigns an IP immediately: e.g. 20.77.123.45

2. templatefile("templates/cloud-init.yaml", { vm_public_ip = "20.77.123.45", ... })
   → Terraform fills in all ${variable} placeholders in the template
   → The setup script now contains the real IP hardcoded inside it

3. azurerm_linux_virtual_machine.main is created with custom_data = base64(rendered_script)

4. VM boots → cloud-init runs the setup script
   → sed replaces AVIRA_VM_IP with 20.77.123.45 in the manifests
   → kubectl apply creates the ingress with correct hostnames
```

This is why `allocation_method = "Static"` in `main.tf` is not optional — with
Dynamic, the IP only exists after the VM starts, too late for Terraform to inject it.

---

## Day 2: Updating the App

After deploying a new Docker image to GitLab Registry:

```bash
# SSH into the VM
ssh -i ~/.ssh/avira_key aviraadmin@YOUR_IP

# Pull latest image and restart pod
sudo k3s kubectl rollout restart deployment/fastapi
sudo k3s kubectl rollout restart deployment/pilot
sudo k3s kubectl rollout restart deployment/supplier

# Watch rollout
sudo k3s kubectl rollout status deployment/fastapi
```

---

## Rebuilding from Scratch

If you want a fresh VM (e.g. after testing):

```bash
# In the Terraform directory:
terraform destroy   # deletes EVERYTHING in the resource group
terraform apply     # creates it all again fresh
```

The new VM gets a new public IP. All URLs and nip.io hostnames update automatically.

---

## Troubleshooting

### Pods stuck in `ImagePullBackOff`

GitLab registry authentication failed.

```bash
sudo k3s kubectl describe pod <pod-name>
```

Check the `gitlab-auth` secret was created:
```bash
sudo k3s kubectl get secret gitlab-auth
```

If missing: verify `gitlab_token` in `terraform.tfvars` has `read_registry` scope.
Re-run: `terraform destroy && terraform apply`

### `ErrImagePull` with correct credentials

Image tag might not exist. Check:
```bash
sudo k3s kubectl describe pod <pod-name> | grep image
```

Verify the image exists at `registry.gitlab.com/sabinhashmi/k8s/`.

### FastAPI pod in `CrashLoopBackOff`

Secrets missing or wrong. Check logs:
```bash
sudo k3s kubectl logs deployment/fastapi
```

Verify the `avira-secrets` secret:
```bash
sudo k3s kubectl get secret avira-secrets -o yaml
```

Values are base64-encoded in the output. Decode with: `echo "VALUE" | base64 -d`

### cloud-init never finished

```bash
sudo cat /var/log/cloud-init-output.log   # cloud-init system log
sudo cat /var/log/avira-setup.log         # our setup script log
```

### App returns 404 on nip.io URL

Traefik may still be starting. Wait 60s then retry. Check ingress:
```bash
sudo k3s kubectl get ingress
sudo k3s kubectl describe ingress avira-ingress
```

---

## Security Notes

- `terraform.tfvars` contains secrets — it is git-ignored. Never commit it.
- `terraform.tfstate` contains resource IDs — it is git-ignored. For team use,
  store state in Azure Blob Storage (Terraform remote backend).
- The GitLab token is embedded in the VM's cloud-init user-data. This is
  acceptable for development. For production, use Azure Key Vault + managed identity.
- SSH is open to all IPs (`*`). For production, restrict `source_address_prefix`
  in the NSG `allow-ssh` rule to your specific IP.
