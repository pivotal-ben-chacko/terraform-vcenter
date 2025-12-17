variable "vsphere_user" {}
variable "vsphere_password" {}
variable "vsphere_server" {}
variable "datacenter" { default = "Datacenter1" }
variable "datastore" { default = "Datastore1" }
variable "resource_pool" { default = "Cluster1/Resources" }
variable "network" { default = "VM Network" }
variable "template" { default = "ubuntu-24-04-template" }
variable "vm_name" { default = "ubuntu-terraform-vm" }

