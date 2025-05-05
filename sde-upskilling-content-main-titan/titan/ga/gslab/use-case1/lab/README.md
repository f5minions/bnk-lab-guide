# Use Case 1: Prerequisites - Interactive lab

Throughout this document, we refer to the host and DPU node.  We are working in a two node Kubernetes cluster, the host is the Kubernetes controller and also the worker node.  The DPU is a dedicated worker node intended only for **TMM**.

The standard username is **npi** and the standard password is **4uADCmstr**.  More details on server names and account details can be found further down in this guide.

## Review of installation steps already taken

There is too much to cover in this series of upskilling labs to do everything from scratch. Accordingly, we've provided lab hosts with all of (most of?) the uninteresting steps already done.

The steps performed include:

* Linux host installation (Ubuntu 22.04)
* DPU image pushed/OS installation (Ubuntu 22.04)
* Kubernetes installed and configured
* Various utilities
  * helm
  * net-tools
* Management interfaces configured

This first lab verifies that you can get to the Linux host, the DPU, and a client. Then it reviews some of those configuration steps that have already been performed on the host and DPU. Finally, it takes you through configuring the more interesting steps that are prerequisites to a Titan installation.

Those steps include:

* managing the **rshim** service
* creating and configuring the primary interface for host <-> DPU communication

## Background Information

>**Note**: This guide assumes you are connected to the F5 network either onsite or via the VPN.

In this document we will refer to **Host node** when we are talking about the chassis based system.  The host in this case is a [Dell PowerEdge R760](https://www.dell.com/en-us/shop/ipovw/poweredge-r760). We will refer to the **DPU node** when we are talking about the DPU based server installed on the **Host node**.

These servers have a number of network cards installed including the NVIDIA DPU card, they include:

* [Mellanox ConnectX-6 DX Dual Port](https://www.dell.com/en-us/shop/nvidia-connectx-6-dx-100gigabit-ethernet-card/apd/ab079026/wifi-and-networking)
* [BlueField-3 dual port](https://www.nvidia.com/en-us/networking/products/data-processing-unit/)
* [NVIDIA ConnectX-6](https://www.nvidia.com/en-in/networking/ethernet/connectx-6-lx/)
* [Open Compute Project (OCP) NIC 3.0](https://www.nvidia.com/en-in/networking/ethernet/connectx-6-lx/))

We use port one on the **OCP** NIC for the server management connection.  We will also configure the **DPU** management interface on the BlueField-3 on the same management network. You will also use the **[iDRAC](https://www.dell.com/en-us/lp/dt/open-manage-idrac)** connection for Administration of the entire server, think BIOS updates and mounting OS images.  Here is a picture of the back of the server for reference.

![NVIDIA cards](images/titan-server-network-connections.png)

If you are looking for a more detailed walk through for the install see [Installing an OS using the iDrac](../titan-on-dell/idrac-os-install.md)

## Lab Environment verification

Verify you can get to the following lab elements. Replace the 'X' with your group number in the break out sessions which should range from 1 to 6.  So belows replace X in the name with 1-6 as appropriate for the device your group has been assigned.

>**Note**: The iDRAC IP address are listed just below this table and break with the 1-6 numbering scheme.

| device | fqdn | protocol | username | password|
| -------| ---- | -------- | -------- | --------|
| host   | titanX.npi.f5net.com | ssh | npi | 4uADCmstr|
| DPU | titanX-dpu.npi.f5net.com | ssh | ubuntu | 4uADCmstr|
| client | titanX-client.npi.f5net.com | ssh | npi | 4uADCmstr|
| iDRAC | https://10.154.251.XXX | HTTPS | gslab | abc123!@ |

Examples:

Host: titan1.npi.f5net.com

DPU: titan1-dpu.npi.f5net.com

Client: titan1-client.npi.f5net.com

We also want to be able to review the iDRAC remote management utility for the servers.

| iDRAC Server HTTPS URL | Server Name|
|----|----|
| <https://10.154.251.127/> |  titan1  |
| <https://10.154.251.128/>  | titan2 |
| <https://10.154.251.129/>  | titan3 |
| <https://10.154.251.130/>  | titan4 |
| <https://10.154.251.131/>  | titan5 |
| <https://10.154.251.132/>  | titan6 |

The credentials are gslab/abc123!@

Here's a screenshot of the iDRAC login page:

![iDrac Login](images/titan-step1-idrac-login-screenshot-corrected-pwd.png)

### Verify access

* Connect to your assigned **host** via ssh. The credentials are npi/4uADCmstr

* Connect to your assigned **DPU** via ssh. The credentials are ubuntu/4uADCmstr

* Connect to your assigned **client** via ssh. The credentials are npi/4uADCmstr

* Connect to the **iDRAC** server management app for your server in a browser tab. The credentials are gslab/abc123!@

Let the lab monitors know if you have any issues with any of these.

## User environment on the Ubuntu host

Your **.bashrc** file has been modified with some helpful additions. A .vimrc file has been created to provide some handy features in vim.

Expand the menu below if you want to see the changes.

<details><summary> Click to see the changes to the user environment.</summary>

```text
# enable kubectl completion
source <(kubectl completion bash)

# k8s related variables
sbt='--sort-by=.metadata.creationTimestamp'
sbn='--sort-by=.metadata.name'
do="--dry-run=client -o yaml"
now="--force --grace-period 0"

# Add context aware search to the up and down arrow keys, enter
# kubectl [up arrow] to see all commands that start with kubectl from your history
bind '"\e[A":history-search-backward'
bind '"\e[B":history-search-forward'
```

Here are the updates Vim configuration file .vimrc.  Primarily they help with default spacing and align with common YAML standards.

```bash
set shiftwidth=2
set expandtab
set tabstop=2
set cursorline
set cursorcolumn
```

>**Note**: Remove cursorline and column if the highlighted line bothers you when Vim starts.

</details>

## Prerequisites

## Review SR-IOV functionality on the hardware

We use Single Root I/O Virtualization(SR-IOV) to expose the physical network interfaces to Titan as virtual interfaces. This makes things...fast.

This is very similar to the work we have done in the past with SPK and the **Mellanox** cards.  In this case we will be using the BlueField cards. The SR-IOV functionality has been enabled. On a new server, SR-IOV may be disabled by default.

Here's where/how to enable SR-IOV; However, we expect it has been done for you.

![SR-IOV Enabled](images/idrac-sriov.png)

<details><summary>Click to view the steps to verify that SR-IOV is enabled using the iDrac card. Please finish the lab first and come back to this.</summary>Sign in to <https://10.154.251.1XX> where **XX** is replaced by the octet in your GS lab server iDrac IP address. Login as shown:

![iDRAC login](images/titan-step1-idrac-login-screenshot-corrected-pwd.png)

Now locate the **Configuration** tab. Next search for **BIOS Settings**, then **Integrated Devices** and finally locate the **SR-IOV** option.

![Enable SR-IOV](images/idrac-sriov.png)

If it is NOT set to Enabled, toggle it to enabled, then scroll to the bottom and click 'Apply and Reboot.'

</details>

## Kubernetes configuration

Kubernetes has been installed on the host and DPU. This was a pretty standard Kubernetes install with Containerd, runc, and Calico as the Container Network Interface (CNI).

<details><summary>Click here to review the steps taken to install Kubernetes. Please come back to this once you finish the lab.</summary>

We use **runc** as a low-level container runtime.  Runc provides basic functionality for managing containers such as managing the namespaces (PID, Mount, User, IPC, etc) and launching containers.

```bash
runc -v
```

Next we want to verify our high-level container runtime which in this case is **containerd**. The high level container runtime is responsible for tasks like downloading, storing and running images.

```bash
sudo systemctl status containerd
```

The expected output is similar to:

![systemctl status for containerd](images/systemctl-status-containerd-output-1.png)

Now we check the repository details

```bash
cat /etc/apt/sources.list.d/kubernetes.list
```

The expected output looks like this:

![K8s repository](images/check-k8s-repo-details-output.png)

Review the kubernetes config file.

```bash
cat /etc/sysctl.d/kubernetes.conf
```

The expected output looks like this:

![kubernetes.conf](images/cat-kubernetes.conf-output.png)

If you want to review the install values including the POD CIDR value used check the manifest file under /etc/kubernetes/manifests. The following command will show you the POD CIDR used.

```bash
sudo grep cluster-cidr /etc/kubernetes/manifests/kube-controller-manager.yaml
```

Check your kubectl settings.

```bash
cat $HOME/.kube/config
```

The expected output looks like this:

![kubectl settings](images/cat-kube-config-output.png)

Check and see if you have the first node in your cluster.  We will add the DPU later.

```bash
sudo kubectl get nodes
```

The expected output looks like this:

![Get nodes](images/kubectl-get-nodes-output.png)

## Review Calico installation

We are using Calico as our default CNI (Container Network Interface) because it supports VXLan which we will see when working with Egress. Calico also supports kubernetes network policies which not all network plugins do. Check that the Calico pods are running.

```bash
sudo kubectl get pods -A | grep calico
```

The expected output looks like this:

![Calico pods](images/kubectl-get-pods-grep-calico-before-dpu.png)

</details>

## Check for installed hardware

Now we can check the installed hardware.  In particular we want to see installed PCI cards that have **Mellanox** labels.  We expect to find a BlueField card and another Melanox card.  We are seeing indications of four ports total between the two devices.

```bash
lspci | grep Mel
```

![Titan server network connections](images/nvidia-cards.png)

The Titan work will focus on the BlueField card but in the future we can use these same servers to lab out SPK environments which use the **Mellanox** cards.  Interesting bit of trivia, [NVIDIA bought **Mellanox**](https://nvidianews.nvidia.com/news/nvidia-to-acquire-mellanox-for-6-9-billion) and now we have the NVIDIA BlueField cards which are really just next generation **Mellanox** cards.

## NVIDIA Data Center Infrastructure-on-a-Chip Architecture (DOCA) software

A word about the DOCA software installed on the host: the DOCA utility provides the ability to work with the DPU from the host. With the DOCA software installed we can manage the DPU and monitor its operational state.

DOCA provides the MLX utility.

The installation has been done for you because while the *use* of the utility is interesting for the purposes of the lab, the *installation* the utility is just another package install, and a time-consuming one.

> The Management interface for the DPU is often referred to as the **RShim** but this name is being deprecated in favor of the [System on a Chip(**SoC**) Management interface](https://docs.nvidia.com/networking/display/bluefielddpubspv422/soc+management+interface#). You may find Nvidia and F5 documentation that refers to either Rshim or SoC but they relate to the same thing.

The **SoC** management interface (formerly known as **RShim**) allows provisioning of the DPU, resetting ARM cores, and obtaining logs.

That said, we will be using the **rshim** service by name at various points in the lab.

You can find the Nvidia’s DOCA software documentation here: [https://docs.nvidia.com/doca/sdk/nvidia+doca+installation+guide+for+linux/index.html](https://docs.nvidia.com/doca/sdk/nvidia+doca+installation+guide+for+linux/index.html). Review this page first to understand the install steps.

<details><summary> For information on installing DOCA click here. Feel free to skip. Please come back to this once you finish the lab.</summary>

### DO NOT INSTALL DOCA - THESE STEPS ARE FOR REFERENCE

We can locate and download the DOCA software that will include the **rshim** utility and other tools.
You can find the Nvidia’s DOCA software documentation here: [https://docs.nvidia.com/doca/sdk/nvidia+doca+installation+guide+for+linux/index.html](https://docs.nvidia.com/doca/sdk/nvidia+doca+installation+guide+for+linux/index.html). Review this page first to understand the install steps.

Assuming you skimmed the install guide from NVIDIA we can carry on.  Now go to the [DOCA downloads](https://developer.nvidia.com/doca-downloads) page and find the install package required.
Here is what I selected. You could just get the **doca-networking** package but I suggest you get all the options this first time.

![download page](images/doca-host-download.png).

This is a copy of the commands to install the full DOCA package for version 2.9.1 that you should see on that same page.

```bash
wget https://www.mellanox.com/downloads/DOCA/DOCA_v2.9.1/host/doca-host_2.9.1-018000-24.10-ubuntu2204_amd64.deb
sudo dpkg -i doca-host_2.9.1-018000-24.10-ubuntu2204_amd64.deb
sudo apt-get update
sudo apt-get -y install doca-all
```

The DOCA install takes a few minutes.

</details>

## Enable rshim

We need to start the **rshim** service that was provided as part of the DOCA install. We should also check and see if **rshim** has detected your card or cards.  If you have more than one BlueField card installed you should find multiple objects under **/dev** with numbering starting at 0 and working up. The rshim service also controls the **tmfifo_net0** interface. This is the interface we can use to communicate with the DPU directly from the Host node.  If the rshim service is stopped this service will disappear.

```bash
ip a s tmfifo_net0
```

Now if we stop the service...

```bash
sudo systemctl stop rshim
ip a s tmfifo_net0
```

Finally start it back up.

```bash
systemctl start rshim
```

The expected output looks like this:

![RSHIM running](images/rshim-started.png)

If you do not see rshim is **active (running)** and **rshim0** is attached, wait 5-10 seconds and check again.

## Configuring the host fifo_net0 interface

You can can configure the IP address for **tmfifo_net0** now using the IP command, then create a network configuration file to make it persist after reboots.

```bash
sudo ip address add 192.168.100.1/30 dev tmfifo_net0
ip address show tmfifo_net0
```

You can review the interface settings now also.

```bash
ip address show tmfifo_net0
```

## Configuring the DPU node from the Host node

Typically, we would image, configure, and manage the **DPU node** from the **Host node** via DOCA and the **rshim** service.

The DPU card was imaged for you and its **tmfifo_net0** interface was automatically configure with IP address **192.168.100.2/30** as part of that process. Other configuration steps such as changing the hostname were also done.

You can find the official NVIDIA install notes for this process [HERE](https://docs.nvidia.com/doca/sdk/nvidia+doca+installation+guide+for+linux/index.html#src-3416367849_id-.NVIDIADOCAInstallationGuideforLinuxv2.9.1-InstallingFullDOCAImageonDPUviaHost).  However, this guide will also walk you through the basic setup now too.

<details><summary>DPU image installation process here FOR REFERENCE ONLY. Please come back to this once you finish the lab.</summary>

### Do not do this step as part of the lab - for REFERENCE ONLY

We will start pushing our image to the DPU card using the **rshim** service and later we will configure **tmfifo_net0** with an IP address on the same subnet.

The BlueField image is over 1Gb in size. You can download it from [HERE](https://developer.nvidia.com/doca-downloads?deployment_platform=BlueField&deployment_package=BF-Bundle&Distribution=Ubuntu&version=22.04&installer_type=BFB).

>**Note**: I have used version **bf-bundle-2.9.1-40** while working through this document.

However, you can also get a copy of the same image file from the GSlab software share [HERE](http://software.sea.gs.lab/SyncedSoftware/NVIDIA/BlueField3/).  Take the latest version unless you want to try out an older version on purpose.

>**Note**: Release notes for DOCA 2.9.1 can be found [HERE](https://docs.nvidia.com/doca/sdk/nvidia+doca+release+notes/index.html).

Once you have the BlueField image file downloaded to your Host node you can install the image and accept the default settings.  This means for example that the default user is **ubuntu** and the password is **ubuntu**.  So, once the install is complete you can login from the Host node using `ssh ubuntu@192.168.100.1` with the password **ubuntu**.  You will be forced to change the password on first login to something else that is at least 12 characters long and meets some basic complexity rules.  The install can take a few minutes and once complete you will need to wait another minute or more as the card reboots before you can sign in. You will know the DPU node is ready when you see the output **INFO[MISC]: DPU is ready** from running `sudo cat /dev/rshim0/misc`.

The basic install can be completed using the following command.

>**Note**: If you want some install feedback be sure you have **pv** installed first `sudo apt install pv`.

```bash
sudo apt install pv -y
mkdir ~/bnk-install
cd ~/bnk-install
wget http://software.sea.gs.lab/SyncedSoftware/NVIDIA/BlueField3/bf-bundle-2.9.1-40_24.11_ubuntu-22.04_prod.bfb
```

```bash
sudo bfb-install --rshim rshim0 --bfb bf-bundle-2.9.1-40_24.11_ubuntu-22.04_prod.bfb
```

This takes about 10 minutes.

Once the install completes, wait another 90 seconds and check to confirm the DPU node is online and ready.  We expect to see **INFO[MISC]: DPU is ready** when we run:

```bash
sudo cat /dev/rshim0/misc
```

>Note:

![dpu image install](images/dpu-image-install-complete.png)
</details>

### Verify that the tmfifo_net0 interface can reach its counterpart on the DPU

Ping the DPU node from the Host node. Then try to ssh to the DPU.

```bash
ping -c 3 192.168.100.2
```

Connect to the DPU via ssh.

```bash
ssh ubuntu@192.168.100.2
```

> credential reminder: we are connecting to the DPU with username "ubuntu" and password "4uADCmstr"

## Conclusion

We reviewed some of the host setup including host and user config, interfaces, and the doca-all package which provides the **rshim** service.  We are now ready to continue to the DPU and configure it.

>**Note**: Release notes for DOCA 2.9.1 can be found [HERE](https://docs.nvidia.com/doca/sdk/nvidia+doca+release+notes/index.html).

( Next: [Use case 2 lab](../../use-case2/lab/README.md))  
( Previous: [BNK v2.0 Upskilling Introduction](../../README.md))  

___
End of Lab
___
