# ─── Azure ────────────────────────────────────────────────────────────────────

variable "location" {
  description = "Azure region where all resources are deployed"
  type        = string
  default     = "UK South"
}

variable "resource_group_name" {
  description = "Name of the Azure Resource Group (logical container — delete this = delete everything)"
  type        = string
  default     = "avira-rg"
}

variable "vm_size" {
  description = "Azure VM SKU. Standard_B2s = 2 vCPU / 4 GB RAM (minimum for k3s + 3 pods)"
  type        = string
  default     = "Standard_B2s"
}

variable "admin_username" {
  description = "Linux user created on the VM. Used in SSH command."
  type        = string
  default     = "aviraadmin"
}

variable "ssh_public_key" {
  description = "Content of your SSH public key. On Cloud Shell: cat ~/.ssh/avira_key.pub"
  type        = string
}

# ─── GitLab ───────────────────────────────────────────────────────────────────

variable "gitlab_namespace" {
  description = "GitLab namespace (username or group) owning the k8s repository"
  type        = string
  default     = "sabinhashmi"
}

variable "gitlab_username" {
  description = "GitLab username — used for Container Registry authentication"
  type        = string
}

variable "gitlab_token" {
  description = "GitLab Personal Access Token. Required scopes: read_registry + read_repository"
  type        = string
  sensitive   = true
}

# ─── Supabase ─────────────────────────────────────────────────────────────────

variable "supabase_url" {
  description = "Supabase project URL (e.g. https://xxxxxxxxxxxx.supabase.co)"
  type        = string
  sensitive   = true
}

variable "supabase_service_role_key" {
  description = "Supabase service role key — bypasses RLS. Payment server only. Never use in Flutter apps."
  type        = string
  sensitive   = true
}

# ─── TrustAp ──────────────────────────────────────────────────────────────────

variable "trustap_api_key" {
  description = "TrustAp API key for escrow transactions"
  type        = string
  sensitive   = true
}

variable "trustap_webhook_secret" {
  description = "TrustAp webhook Basic-Auth secret. Leave empty in development (ENV=development skips verification)."
  type        = string
  default     = ""
  sensitive   = true
}
