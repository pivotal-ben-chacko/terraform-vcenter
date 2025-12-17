# Terraform vSphere Ubuntu VM Deployment

This Terraform configuration deploys Ubuntu virtual machines to a VMware vSphere environment.

## Prerequisites

- Terraform installed (any recent version)
- Access to a vCenter server
- An existing Ubuntu template in vSphere (default: `ubuntu-24-04-template`)
- Network connectivity to vCenter

## Creating an Ubuntu Template (If You Don't Have One)

If you don't have an existing Ubuntu template, follow these steps to create one manually in vSphere:

### Step 1: Download Ubuntu Server ISO
1. Download Ubuntu Server 24.04 LTS from: https://ubuntu.com/download/server
2. Choose the standard server install ISO

### Step 2: Upload ISO to vSphere Datastore
1. Log into vCenter web interface
2. Navigate to **Storage** → Select your datastore
3. Click the **Files** tab
4. Create a folder called `ISO` (optional, for organization)
5. Click **Upload Files** and select the Ubuntu ISO
6. Wait for upload to complete

### Step 3: Create a New VM in vSphere
1. Right-click your datacenter or cluster → **New Virtual Machine**
2. Select **Create a new virtual machine**
3. Configure the VM settings:
   - **Name**: `ubuntu-24-04-template`
   - **Compatibility**: ESXi 7.0 or later
   - **Guest OS Family**: Linux
   - **Guest OS Version**: Ubuntu Linux (64-bit)
   - **Storage**: Select your datastore
   - **Customize Hardware**:
     - **CPU**: 2 vCPUs
     - **Memory**: 4096 MB (4 GB)
     - **New Hard Disk**: 40 GB, Thin Provision
     - **New SCSI Controller**: Change to **VMware Paravirtual** (important for performance)
     - **New Network**: Select your VM network, Adapter Type: VMXNET3
     - **New CD/DVD Drive**: Datastore ISO File → Browse to your Ubuntu ISO
     - Check **Connect At Power On** for the CD/DVD drive
4. Click **Finish** to create the VM

### Step 4: Install Ubuntu
1. Power on the VM
2. Open the VM console (Launch Web Console)
3. Follow Ubuntu installation prompts:
   - Select language and keyboard layout
   - Choose network configuration (DHCP is fine)
   - Leave proxy blank (unless needed)
   - Use default mirror for Ubuntu archive
   - Storage: Use entire disk (default)
   - Create a temporary user account (username: `ubuntu` or similar)
   - **Important**: Check the box for **Install OpenSSH server**
   - Skip additional snaps/packages
4. Let installation complete (takes 5-10 minutes)
5. Reboot when prompted
6. Remove the ISO: VM Settings → CD/DVD → Uncheck Connected

### Step 5: Install VMware Tools and Cloud-Init
Log into the VM via console or SSH and run:

```bash
sudo apt update
sudo apt install -y open-vm-tools cloud-init perl
```

Verify VMware Tools is running:
```bash
sudo systemctl status open-vm-tools
```

### Step 6: Prepare VM for Template Conversion
Clean up the VM so it's ready to be cloned:

```bash
# Clean package cache
sudo apt clean
sudo apt autoremove -y

# Clear machine ID (regenerated on clone)
sudo truncate -s 0 /etc/machine-id
sudo rm /var/lib/dbus/machine-id
sudo ln -s /etc/machine-id /var/lib/dbus/machine-id

# Clean cloud-init
sudo cloud-init clean --logs --seed

# Clear bash history
cat /dev/null > ~/.bash_history && history -c

# Clear logs
sudo find /var/log -type f -exec truncate -s 0 {} \;

# Clear SSH host keys (regenerated on first boot of clones)
sudo rm -f /etc/ssh/ssh_host_*

# Shutdown the VM
sudo shutdown -h now
```

### Step 7: Convert VM to Template
1. In vCenter, ensure the VM is powered off
2. Right-click the VM → **Template** → **Convert to Template**
3. Confirm the conversion
4. The VM will now appear in your templates inventory

### Step 8: Verify Template Name Matches Terraform
Ensure your template name matches the value in `variables.tf`:
```hcl
variable "template" { default = "ubuntu-24-04-template" }
```

Your template is now ready for Terraform to use!

## Quick Start

1. **Initialize Terraform:**
   ```bash
   terraform init
   ```

2. **Review the plan:**
   ```bash
   terraform plan
   ```

3. **Deploy the VM:**
   ```bash
   terraform apply
   ```

4. **Get the VM's IP address:**
   The IP will be displayed in the output after successful deployment.

## Configuration Files

### providers.tf
Configures the vSphere provider connection:
- Provider version constraint (`~> 2.0`)
- vCenter authentication (pulled from variables)
- SSL certificate handling (`allow_unverified_ssl = true` for self-signed certs)

### variables.tf
Defines all configurable variables with defaults:
- **vsphere_user, vsphere_password, vsphere_server**: vCenter credentials
- **datacenter**: vSphere datacenter name (default: `Datacenter1`)
- **datastore**: Storage location (default: `Datastore1`)
- **resource_pool**: Compute resource pool (default: `Cluster1/Resources`)
- **network**: VM network name (default: `VM Network`)
- **template**: Source template name (default: `ubuntu-24-04-template`)
- **vm_name**: Name for the new VM (default: `ubuntu-terraform-vm`)

### terraform.tfvars
Contains actual values for variables, including sensitive credentials.

**Security Note:** This file contains plaintext passwords and should NOT be committed to version control. Consider using:
- Environment variables: `export TF_VAR_vsphere_password="..."`
- Encrypted secrets management (Vault, AWS Secrets Manager, etc.)
- Terraform Cloud/Enterprise workspace variables

### main.tf
The main configuration containing:
- **Data sources**: Look up existing vSphere objects (datacenter, datastore, network, template)
- **VM resource**: Defines the virtual machine configuration
- **Output**: Displays the VM's IP address after deployment

## Understanding Key VM Parameters

### guest_id
Identifies the guest operating system to vSphere. This tells VMware what OS will run in the VM, which affects:
- Virtual hardware recommendations and defaults
- VMware Tools compatibility and features
- Device driver selection
- OS-specific performance optimizations

Common values for Ubuntu: `ubuntu64Guest`, `other5xLinux64Guest`

In this configuration, it's inherited from the template to ensure compatibility.

### scsi_type
Specifies the SCSI controller type for virtual disks:
- **pvscsi**: VMware Paravirtual SCSI - Best performance for modern Linux/Windows
- **lsilogic**: LSI Logic Parallel - Broad compatibility, older standard
- **lsilogic-sas**: LSI Logic SAS - Newer than parallel, good compatibility
- **buslogic**: BusLogic - Legacy, rarely used

For Ubuntu VMs, `pvscsi` is recommended for optimal disk I/O performance. The configuration inherits this from the template.

### num_cpus and memory
- **num_cpus**: Number of virtual CPU cores (default: 2)
- **memory**: RAM in MB (default: 4096 = 4GB)

Adjust these based on your workload requirements.

### disk
The disk configuration is cloned from the template:
- **size**: Inherited from template (can be increased, not decreased)
- **thin_provisioned**: Whether to use thin provisioning (saves storage space)

### Network Configuration
The VM is configured for DHCP by default:
```hcl
network_interface {
  ipv4_address = ""  # Empty = DHCP
  ipv4_netmask = 24
}
```

For static IP, modify to:
```hcl
network_interface {
  ipv4_address = "192.168.1.100"
  ipv4_netmask = 24
}

ipv4_gateway = "192.168.1.1"
dns_server_list = ["8.8.8.8", "8.8.4.4"]
```

## Customization Examples

### Change VM Resources
Edit `main.tf`:
```hcl
resource "vsphere_virtual_machine" "vm" {
  num_cpus = 4      # 4 vCPUs
  memory   = 8192   # 8GB RAM
  ...
}
```

### Deploy Multiple VMs
Use `count` or `for_each` in the resource block, or create separate resource blocks with different names.

### Increase Disk Size
```hcl
disk {
  label            = "disk0"
  size             = 100  # 100GB instead of template default
  thin_provisioned = true
}
```

### Change Hostname and Domain
```hcl
linux_options {
  host_name = "myserver"
  domain    = "example.com"
}
```

## Common Commands

**Validate configuration:**
```bash
terraform validate
```

**Format code:**
```bash
terraform fmt
```

**View current state:**
```bash
terraform state list
terraform state show vsphere_virtual_machine.vm
```

**Destroy the VM:**
```bash
terraform destroy
```

**Refresh state to match reality:**
```bash
terraform refresh
```

## Troubleshooting

### "Template not found"
Ensure the template name in `variables.tf` matches exactly what's in vCenter (case-sensitive).

### "Resource pool not found"
The resource pool path must be exact. For a standalone host, use just the host name. For clusters, use `ClusterName/Resources` or the full path to a specific pool.

### "Network not found"
Verify the network name matches exactly in vCenter. Distributed port groups have different names than standard port groups.

### Clone customization fails
- Ensure VMware Tools is installed in the template
- Verify the template is marked as a template in vCenter
- Check that the template is powered off

### SSL certificate errors
If you need to verify SSL certificates, change in `providers.tf`:
```hcl
allow_unverified_ssl = false
```

## Next Steps

After successful deployment:
1. SSH into the VM using the IP from the output
2. Configure the VM as needed
3. Consider adding provisioners for automated configuration
4. Set up additional VMs by modifying the configuration
5. Implement proper secrets management for credentials
