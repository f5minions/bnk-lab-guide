# Configure Hardware to support Titan.

This document attempts to walk a user through the install of Titan with the desire to explain the steps, hardware and environment along the way.  If you want a faster install process consider following the [F5 Titan BIG-IP Next for Kubernetes Install Instructions on Nvidia BlueField-3 document](https://docs-70d623.pages.gitswarm.f5net.com/)


## Initial Titan server setup step 1

>**Note**: This guide assumes you are connected to the F5 network either onsite or via the VPN.

In this document we will refer to **Host node** when we are talking about the chassis based system.  The host in this case is a [Dell PowerEdge R760](https://www.dell.com/en-us/shop/ipovw/poweredge-r760). We will refer to the **DPU node** when we are talking about the DPU based server installed on the **Host node**.

These servers have a number of network cards installed including the NVIDIA DPU card, the include:

- [Mellanox ConnectX-6 DX Dual Port](https://www.dell.com/en-us/shop/nvidia-connectx-6-dx-100gigabit-ethernet-card/apd/ab079026/wifi-and-networking)
- [BlueField-3 dual port](https://www.nvidia.com/en-us/networking/products/data-processing-unit/)
- [NVIDIA ConnectX-6](https://www.nvidia.com/en-in/networking/ethernet/connectx-6-lx/)
- [Open Compute Project (OCP) NIC 3.0](https://www.nvidia.com/en-in/networking/ethernet/connectx-6-lx/))

We are going to use port one on the **OCP** NIC for the server management connection.  We will also configure the **DPU** management interface on the BlueField-3 on the same management network. You will also use the **[iDRAC](https://www.dell.com/en-us/lp/dt/open-manage-idrac)** connection for Administration of the entire server, think BIOS updates and mounting OS images.  Here is a picture of the back of the server for reference.

![NVIDIA cards](../images/titan-server-network-connections.png)

## Install an OS on the Host node

You may need to install an operating system on the host node if this has not already been done for you.  The GSLab servers were purchased without any OS installed.  There appears to be the most common knowledge around the install based on Ubuntu 22.04 but you can try 24.04 or 20.04.  This guide was written using 22.04, the DPU node OS will also be 22.04 another reason you may want to use 22.04 on the Host node also.

To install the OS use the **iDRAC** web login which is probably something like [https://10.154.251.1XX] Where the last octet runs from 27 to 32.  This should have been provided to you when you checked out the server.  The default username and password is: **gslab/123abc!@**.

If you are working remotely and want to mount the ISO I recommend using one of the [GSLab RDP servers](https://docs.f5net.com/display/GSLAB).  The seattle RDP servers are 10.154.1.101-103. They are much closer to the hardware so the ISO mount read time should be much better than you will experience over the VPN using a local copy.  In addition be sure to check the GS lab software share for your desired ISO as it is probably already available there. Here is the url to the share [http://software.sea.gs.lab/SyncedSoftware/](http://software.sea.gs.lab/SyncedSoftware/).  Of course, you must either be on the site or connected to the F5 network via the VPN to access this share.

This YouTube video on the process is pretty good: [https://www.youtube.com/watch?v=fz0fYQFXa5o](https://www.youtube.com/watch?v=fz0fYQFXa5o) You will find that you need to mount the ISO image using a slightly different menu than the one shown in the video.

If you are looking for a more detailed walk through for the install see [Installing an OS using the iDrac](../titan-on-dell/idrac-os-install.md)

## Prerequisites

This are some packages suggested for install prior to the setup.  They are not always required but can be helpful.

```bash
sudo apt install make pv jq net-tools bash-completion vim -y
```

Install helm.

```bash
cd 
wget https://get.helm.sh/helm-v3.17.0-linux-amd64.tar.gz
tar -xzvf helm-v3.17.0-linux-amd64.tar.gz
sudo mv linux-amd64/helm /usr/local/bin/
helm version
```

Append any or all of the following lines to your .bashrc file. These are suggestions and not required.

```text
# enable kubectl completion
source <(kubectl completion bash)

# k8s variables
sbt='--sort-by=.metadata.creationTimestamp'
sbn='--sort-by=.metadata.name'
do="--dry-run=client -o yaml"
now="--force --grace-period 0"

# add search to up and down arrow keys
bind '"\e[A":history-search-backward'
bind '"\e[B":history-search-forward' 
```

Now source in the bashrc file again or sign out and back in to enable the changes to your bash shell.

>**Note**: Ignore the kubectl not found message we will install that later.

```bash
source ~/.bashrc
```

Updates for Vim for working with YAML and highlight the current location in the file.

>**Note**: Remove cursorline and column if the highlighted line bothers you when Vim starts.

```text
echo "set shiftwidth=2
set expandtab
set tabstop=2
set cursorline
set cursorcolumn" > ~/.vimrc
```

Add a namespace switching tool, context too which might be helpful later.

```bash
sudo git clone https://github.com/ahmetb/kubectx /opt/kubectx
sudo ln -s /opt/kubectx/kubens /usr/local/bin/kubens
kubens
```

## Create your own user or secondary account

These notes assume you installed Ubuntu 22.04.  If this is the case you should have created your own account during the installation process. If now you want to create another account for any reason here are some notes. I recommend having an account on the host that uses your standard F5 olympus username as it should make authentication a little simpler in general.

```bash
sudo adduser <USERID>
```

Next update the groups for this user, this mirrors the default user account group membership.

```bash
sudo usermod -aG $(echo "adm sudo dip plugdev lxd" | tr ' ' ',') <USERID>
```

Now logout and back in using your own username.

>**Note**: Change the default editor to vim `sudo update-alternatives --config editor`.

If you want to skip the password requirement for sudo run the following sed command.

```bash
sudo sed -i 's/%sudo        ALL=(ALL:ALL) ALL/%sudo ALL=(ALL:ALL) NOPASSWD:ALL/' /etc/sudoers
sudo -l
```

## Enable SR-IOV functionality

We are going to use Single Root I/O Virtualization(SR-IOV) to expose the physical network interfaces to Titan as virtual interfaces. This is very similar to the work we have done in the past with SPK and the Mellanox cards.  In this case we will be using the BlueField cards. The SR-IOV functionality may be disabled by default.  

You can check this using the iDrac card. Sign in to https://10.154.251.1XX where **XX** is replaced by the octet in your GS lab server iDrac IP address. Now locate the **Configuration** tab. Next search for **BIOS Settings**, then **Integrated Devices** and finally locate the **SR-IOV** option.  

![Enable SR-IOV](../images/idrac-sriov.png)

If it is NOT set to Enable you will likely have to make this change in the **BIOS** directly. I think you should be able to make that change here and reboot but in my testing this did not work and I was forced to reboot the server, interrupt the boot up process, launch the Lifecycle Controller **(F10)** option and make the changes there. The menu looks just like the one you see when using the iDrac Bios menu.

![Enter the BIOS](../images/bios-idrac-update.png)

## Check for existing hardware

Now we can check the installed hardware.  In particular we want to see installed PCI cards that have Mellanox labels.  We expect to find a BlueField card and another Melanox card.  We are seeing indications of four ports total between the two devices.

```bash
lspci | grep Mel
```

![Titan server network connections](../images/nvidia-cards.png)

The Titan work will focus on the BlueField card but in the future we can use these same servers to lab out SPK environments which use the Mellanox cards.  Interesting bit of trivia, [NVIDIA bought Mellanox](https://nvidianews.nvidia.com/news/nvidia-to-acquire-mellanox-for-6-9-billion) and now we have the NVIDIA BlueField cards which are really just next generation Mellanox cards.

## Installing NVIDIA Data Center Infrastructure-on-a-Chip Architecture (DOCA) software

Now we need to install the DOCA software on the host.  This will enable our ability to work with the DPU from the host.  Once we have the DOCA software installed we will be able to manage the DPU and monitor the operational state of the DPU.  The Management interface for the DPU is often referred to as the **RShim** but this name is being deprecated in favor of the [System on a Chip(**SoC**) Management interface](https://docs.nvidia.com/networking/display/bluefielddpubspv422/soc+management+interface#).  So this means you may find Nvidia and F5 documentation that refers to either Rshim or SoC but relate to the same thing.

The **SoC** management interface, formerly known as **RShim**, allows an external agent such as the host CPU or BMC to operate the DPU and monitor its operational state. This interface allows provisioning of the DPU, resetting Arm cores, and obtaining logs.

Now we can locate and download the DOCA software that will include the **rshim** utility and other tools.
You can find the Nvidia’s DOCA software documentation here: [https://docs.nvidia.com/doca/sdk/nvidia+doca+installation+guide+for+linux/index.html](https://docs.nvidia.com/doca/sdk/nvidia+doca+installation+guide+for+linux/index.html). Review this page first to understand the install steps.

Assuming you skimmed the install guide from NVIDIA we can carry on.  Now go to the [DOCA downloads](https://developer.nvidia.com/doca-downloads) page and find the install package required. 
Here is what I selected. You could just get the **doca-networking** package but I suggest you get all the options this first time.

![download page](../images/doca-host-download.png). 

This is a copy of the commands to install the full DOCA package for version 2.9.1 that you should see on that same page.

```bash
wget https://www.mellanox.com/downloads/DOCA/DOCA_v2.9.1/host/doca-host_2.9.1-018000-24.10-ubuntu2204_amd64.deb
sudo dpkg -i doca-host_2.9.1-018000-24.10-ubuntu2204_amd64.deb
sudo apt-get update
sudo apt-get -y install doca-all
```

Next we need to enable and start the **rshim** service as this is used to manage and flash the BlueField platform.  We should also check and see if **rshim** has detected your card or cards.  If you have more than one BlueField card installed you should find multiple objects under **/dev** with numbering starting at 0 and working up.

```bash
sudo systemctl enable rshim --now
systemctl status rshim
ls -al /dev/ | grep rshim
```

![RSHIM running](../images/rshim-started.png)

## Configuring the DPU node from the Host node

Now we are going to image and manage the **DPU node** from the **Host node**.  The **rshim0** interface is listed as **tmfifo_net0**.  We want to configure this interface on the **192.168.100.0/30** network.  The image file we are going to push to the DPU card will configure that card as **192.168.100.2/30** and we will configure the local **tmfifo_net0** interface with **192.168.100.1/30**.  You can find the official NVIDIA install notes for this process [HERE](https://docs.nvidia.com/doca/sdk/nvidia+doca+installation+guide+for+linux/index.html#src-3416367849_id-.NVIDIADOCAInstallationGuideforLinuxv2.9.1-InstallingFullDOCAImageonDPUviaHost).  However, this guide will also walk you through the basic setup now too.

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
sudo bfb-install --rshim rshim0 --bfb bf-bundle-2.9.1-40_24.11_ubuntu-22.04_prod.bfb
```

If you are interested here are some notes on an image process that went poorly for me, it was not [bussin](https://www.urbandictionary.com/define.php?term=bussin) as the kids say. [Failed DPU image notes](failed-dpu-image.md)

Once the install completes, wait another 90 seconds and check to confirm the DPU node is online and ready.  We expect to see **INFO[MISC]: DPU is ready** when we run:

```bash
sudo cat /dev/rshim0/misc
```

![dpu image install](../images/dpu-image-install-complete.png)

You can can configure the IP address for **tmfifo_net0** now using the IP command but you may want to create a network configuration file to make it persist reboots. We will do that later.

>**Note**: Change **add** to **del** if you want to remove the ip address assignment

```bash
sudo ip address add 192.168.100.1/24 dev tmfifo_net0
ip address show tmfifo_net0
```

![interfaces on Titan](../images/host-interfaces.png)

Now try to ping the DPU node from the Host node, and then try to ssh to the host with the username and password or **ubuntu**.  On first login you will be asked to change the password, it must be 12 characters long at least and complex.  Here is a password suggestion: **U2canAdminHere!**

```bash
ping -c 3 192.168.100.2
ssh ubuntu@192.168.100.2
```

![DPU first login](../images/dpu-first-login.png)

If you hate passwords, you can of course now setup SSH keys on the host for use with the DPU node from the Host node. To do this now run the following commands on the Host node. We are creating an [RSA key pair](https://www.ssl.com/article/comparing-ecdsa-vs-rsa-a-simple-guide/) but you could create an ECDSA key pair which has some benefits.  You should be logged in when this next set of commands complete, notice that your host name changed to **localhost**.

```bash
ssh-keygen -t rsa -N '' -f ~/.ssh/id_rsa
ssh-copy-id ubuntu@192.168.100.2
ssh ubuntu@192.168.100.2
```

It is also possible to Sign in to the DPU node using a console connection if you have **minicom** installed.  Start a new SSH session on your Host node and run the following commands if you want to try out a console session to the DPU node.

```bash
sudo apt install minicom -y
sudo minicom -D /dev/rshim0/console
```

When done type **exit** to leave the session. This will take you back to the minicom terminal.  To close the terminal enter `CTRL- a z x`, This is control-a then z, then x and confirm you want to exit.

Next we can configure the **Out of Band network** connection **oob_net0** for our DPU card.  We are going to backup the original configuration file and replace it with one that configures both the **oob_net0** and **tmfifo_net0** interfaces.  Be sure to change the IP address details to match your Titan host assignment, Typically the Host has an IP Address ending in an even number and the DPU has one ending in an odd number like:  10.154.34.32 and 10.154.34.33.

Copy and paste this command into your terminal to complete the backup and replacement of the network configuration file. You will have to change **10.154.34.XX/24** to match your environment.

```bash
sudo cp /etc/netplan/50-cloud-init.yaml $HOME/50-cloud-init.yaml.orig
cat << EOF | sudo tee /etc/netplan/50-cloud-init.yaml
network:
  version: 2
  renderer: NetworkManager
  ethernets:
    oob_net0:
      addresses:
      - "10.154.34.XX/24"
      nameservers:
        addresses:
        - 10.154.1.225
      dhcp4: false
      routes:
      - metric: 100
        to: "0.0.0.0/0"
        via: "10.154.34.254"
    tmfifo_net0:
      addresses:
      - "192.168.100.2/30"
      nameservers:
        addresses:
        - 192.168.100.1
      dhcp4: false
      routes:
      - metric: 1025
        to: "192.168.100.0/24"
        via: "192.168.100.1"
EOF
sudo chmod 600 /etc/netplan/50-cloud-init.yaml
sudo chmod 600 /etc/netplan/60-mlnx.yaml
sudo vi /etc/netplan/50-cloud-init.yaml
```

Now apply your new configuration and test logging in directly to the DPU card from your desktop. The first netplan command example below will test your configuration.  If you press enter before the timeout it means you are ok with the configuration and it will be applied.  At this point the second netplan command is not necessary.

```bash
sudo netplan try --config-file /etc/netplan/50-cloud-init.yaml --timeout 6
sudo netplan apply
```

Now check your oob_net0 interface.

```bash
ip address show oob_net0
```

Next we can change the DPU hostname to help us remember where we are logged in.  The names **titan1** through **titan6** and **titan1-dpu**through **titan6-dpu** are prepopulated in the **npi.f5net.com** domain.  If you want to use another name for your DPU node add that value to **/etc/hosts** to avoid issues with sudo trying to resolve the DPU node hostname.

>**Note**: Change titanX to match your environment number 1-6. 

```bash
sudo hostnamectl set-hostname titanX-dpu.npi.f5net.com
bash
```

Now you can get some local BlueField install details and check some of the other services installed by default.

We can discover the BlueField installed packages and options using bf-info

```bash
sudo bf-info
```

We can check on the docker version installed, it is not running but can be started.

```bash
docker version
```

We can also check on the containerd and kubelet versions and status.

```bash
systemctl status containerd
kubelet --version
systemctl status kubelet
```

Next we can check on the kubeadm version installed by default too.

```bash
kubeadm version
``` 

We can also look for any PODs that are running.

```bash
sudo crictl pods
```

Here we can find a listener and check to see what process owns that listener, kubernetes admins will likely recognize this port.

```bash
ss -tan | grep 10250
sudo lsof -i tcp:10250
```

You might wonder at this point how or why we have a **kubelet** service running, **containerd** running, and **docker** installed.  This is part of the NVIDIA ecosystem that leverages the DPU cards and GPU cards to create AI and ML environments.  You can review the deployment guide for this [HERE](https://docs.nvidia.com/doca/sdk/nvidia+bluefield+container+deployment+guide/index.html) and you can review the NVIDIA GPU Cloud(NGC) catalog [HERE](https://ngc.nvidia.com/catalog). These are not required for our purpose but may be used by NVIDIA customers.

( Next: [Step 2 ](titan-on-hardware-step2.md))  
( Return: [Repo Landing Page](../README.md))  

___
End of Section 
___
