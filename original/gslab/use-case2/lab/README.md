# Use Case 2: Prepare Kubernetes for Titan - Interactive Lab

## Introduction

In this lab we will complete steps required to get the Kubernetes configuration ready to support Titan. These steps include:

* DPU login
* multus - update the memory
* Scalable Functions
* create the bridge
* join dpu to cluster

Throughout the labs, we will be building towards this diagram. There are many moving part in this
picture and the area we will focus in on this page is getting the base networking fully configured
before we proceed with the BNK installation.

Some areas we will be working on include:

1. Virtual Functions
1. Scalable Functions
1. Open vSwitch (OVS)

![Network Components Diagram](./../../images/components.png)

## DPU login

As you saw in the first lab, you can login to the DPU directly as we have configured the Out of Band network interface (**oob_net0**) for you.  

If you ever set this up from scratch, the NVIDIA default username and password are both **ubuntu**. It will require you to change the password the first time you login. As you observed, we have changed the password for you.

The DPU username is **ubuntu** and the password is **4uADCmstr**.

<!-- this was confusing 
![DPU first login](images/dpu-first-login.png)

Now logout from the DPU node. -->

## Host login

Login to the **host**.  

Remember we can connect to the DPU from the Host because of the **rshim** service and the **tmfifo_net0** interface we setup in lab 1. We can check that interface after logging in now.

From the **Host** node:

```bash
ip a s tmfifo_net0
```

<details><summary>Click here for instructions to set up ssh key authentication from host -> DPU</summary>
If you hate passwords, you can setup SSH keys on the host for use with the DPU node from the Host node. To do this now run the following commands on the Host node. We are creating an [RSA key pair](https://www.ssl.com/article/comparing-ecdsa-vs-rsa-a-simple-guide/) but you could create an ECDSA key pair which has some benefits.  

```bash
ssh-keygen -t rsa -N '' -f ~/.ssh/id_rsa
```

Now copy the new public key to the DPU node.

```bash
ssh-copy-id ubuntu@192.168.100.2
```

Finally login to the DPU node from the Host node using your new SSH key pair.

```bash
ssh ubuntu@192.168.100.2
```

</details>

## Console Connection with minicom

Minicom is a serial console utility, useful when you can't reach the DPU any other way. We don't expect you to need it, but it's good to know about it if/when you do.

<details><summary> Click here to see instructions for connecting to the DPU via serial console. It is not needed for this lab, but is good to know about.</summary>

It is also possible to Sign in to the DPU node using a console connection if you have **minicom** installed.  Start a new SSH session on your Host node and run the following commands if you want to try out a console session to the DPU node.

```bash
sudo apt install minicom -y
sudo minicom -D /dev/rshim0/console
```

When done type **exit** to leave the session. This will take you back to the minicom terminal.  To close the terminal enter `CTRL- a z x`, This is control-a then z, then x and confirm you want to exit.</details>

## Configure Out of Band Network on DPU

The **Out of Band network** connection **oob_net0** for our DPU card has been configured for you. That is how you were able to connect from your desktop.

In a "from scratch" deployment, you would connect via the **tmfifo_net0** interface and configure **oob_net0** yourself.

<details><summary>Click for details on configuring the DPU - Please come back to this once you finish the lab.</summary>

### These steps are for reference only

We are going to backup the original configuration file and replace it with one that configures both the **oob_net0** and **tmfifo_net0** interfaces.  Be sure to change the IP address details to match your Titan host assignment, Typically the Host has an IP Address ending in an even number and the DPU has one ending in an odd number like:  10.154.34.32 and 10.154.34.33.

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

Now apply the new settings

```bash
sudo netplan apply
```

Now check your **oob_net0** interface.

```bash
ip address show oob_net0
```

## Change DPU Hostname

Next we change the DPU hostname to help us remember where we are logged in.  The names **titan1** through **titan6** and **titan1-dpu**through **titan6-dpu** are prepopulated in the **npi.f5net.com** domain.  If you want to use another name for your DPU node add that value to **/etc/hosts** to avoid issues with sudo trying to resolve the DPU node hostname.

>**Note**: Change titanX to match your environment number 1-6.

```bash
sudo hostnamectl set-hostname titanX-dpu.npi.f5net.com
bash
```

You can update the DPU just like you would any other compute node in your kubernetes cluster.  It is just another compute node but in this case with ubuntu installed.

</details>

## Review DPU environment

Now we can review some of the installed services on the **DPU**.

> From the **DPU**:

```bash
kubeadm version
kubelet --version
systemctl status containerd
```

These components are from the non-default installation of kubernetes elements. NVIDIA pushes a different version when you image the DPU. We have removed the default components and installed these for you.

Once done looking around, logout.

## Review Multus installation

>Login to the **host**.  

Multus allows us to have more than one network interface assigned to a POD.  Multus wants to find a default network plugin (CNI) installed which in our case is Calico.

Multus is necessary, but complicates our environment. Many troubles are resolved by removing and reinstalling Multus. Check on whether the Multus daemonset is running:

```bash
kubectl get daemonsets.apps -n kube-system | grep multus
```

The expected output looks like this:

![Multus status](images/multus-is-running-justone.png)

Multus is a daemonset, so only one instance is assigned per node. We have one node in the cluster at this point. When we join the dpu node to the cluster, we'll have two and if you repeat this command at that point, you'll see output like this:

![Multus status](images/multus-is-running.png)

Now we are going to increase the default memory allocation from 150Mi to 200Mi as without this update Multus often runs out of memory and network services start to fail. (the default is a paltry 50Mi but we increased to 150Mi to get you this far)

```bash
sudo sed -i.orig 's/150Mi/200Mi/' ~/install/multus-daemonset-thick.yaml
```

Now we can recreate the multus daemon set.

```bash
sudo kubectl delete -f ~/install/multus-daemonset-thick.yaml
sudo kubectl create -f ~/install/multus-daemonset-thick.yaml
```

We will wait for all the pods to become ready.

```bash
kubectl wait --for=condition=Ready pods --all --all-namespaces --timeout=300s
```

The expected output looks like this:

![kubectl returns from wait](images/kubectl-wait-output.png)

If/when the command prompt returns (before 300 seconds elapse), you are ready to move to the next step.

## sriov plugin - review the configmap for the Bluefield (DPU) interfaces

A Scalable Function (SF) is not available to the k8s cluster by default. So we need the SRIOV
Plugin DaemonSet to enable them for k8s. The `sriovdp-config` configmap where you define the SF
interfaces for for k8s to use. It was already pre-populated here for this session.

```bash
kubectl get configmap -n kube-system
```

The expected output looks like this:

![Configmap](images/configmap.png)

Now we can review the deployed SRIOV config map directly.

```bash
kubectl get configmap -n kube-system sriovdp-config -o yaml
```

Here is the config map we deployed, the previous output is the resulting kubernetes object based on this manifest file.

```bash
apiVersion: v1
kind: ConfigMap
metadata:
  name: sriovdp-config
  namespace: kube-system
data:
  config.json: |
    {
        "resourceList": [
            {
                 "resourceName": "bf3_p0_sf",
                  "resourcePrefix": "nvidia.com",
                  "deviceType": "auxNetDevice",
                  "selectors": [{
                      "vendors": ["15b3"],
                      "devices": ["a2dc"],
                      "pciAddresses": ["0000:03:00.0"],
                      "pfNames": ["p0#1"],
                      "auxTypes": ["sf"]
                  }]
              },
              {
                 "resourceName": "bf3_p1_sf",
                  "resourcePrefix": "nvidia.com",
                  "deviceType": "auxNetDevice",
                  "selectors": [{
                      "vendors": ["15b3"],
                      "devices": ["a2dc"],
                      "pciAddresses": ["0000:03:00.1"],
                      "pfNames": ["p1#1"],
                      "auxTypes": ["sf"]
                  }]
              }
        ]
    }
```

## SR-IOV and Networking with virtual and scalable functions

Now check the SRIOV plugin:

```bash
kubectl -n kube-system get ds/kube-sriov-device-plugin
```

The expected output looks like this:

![SR-IOV Device](images/kube-sriov-device-output.png)

You can discover the NVIDIA cards on the host and their interface details using the **mst** utility.  

```bash
sudo mst status -v
```

Here we can see that **mlx5_2** is associated to interface **enp181** **f0** and **mlx5_3** is associated to interface **enp181** **f1**.

You may notice that the MST PCI module is not loaded, you may have to start the MST service. Here is what you may see at this stage.
![mst down](images/mst-down.png)

It is likely that the you will see the module and configuration module are both not loaded.  Once starting mst the configuration module will load but not the base MST PCI module.  Running modprobe will load the configuration but may still not enable the RDMA interface for the ports.  So you may have to reboot the host.  Monitor the host from the iDrac card to be sure it does not hang on reboot.

From the **host node**, run the following commands.

```bash
sudo mst status -v
sudo mst start
sudo mst status -v
sudo modprobe mst_pci
sudo mst status -v
```

Now reboot the host

```bash
sudo reboot
```

>**Note**: If you notice that your BlueField cards do not have RDMA values you will need to reboot for the system to detect the cards and the installed DOCA software.

After issuing the reboot command, be sure to check the iDrac UI console to confirm it has restarted.

In a web browser, connect to <https://10.154.251.1XX> where XX is the last two digits of the IP address belonging to your server.

> Example: titan1 lives on a server whose iDRAC interface is at <https://10.154.251.127>.

The credentials are gslab/abc123!@

![iDRAC login](../../use-case1/lab/images/titan-step1-idrac-login-screenshot-corrected-pwd.png)

From the UI click the console window in the lower left corner.

If the system has gotten stuck in "Power Off" mode, use the **Power Off System** option to shut the host down and then start it back up again. Ideally, this reboot will take less than 5 minutes. While watching the reboot process from console, disregard error messages referring to link enp55s0f0np0 being down. If you can get a login prompt, even one interrupted every second, just disconnect the viewer and ssh back to the host.

Once the reboot is complete login to the host again.

> Login to the **Host** node.

Now we can continue and review the tmfifo_net0 interface again. It may be missing.

```shell
ip a s tmfifo_net0
```

If the **rshim service** is not running the rshim interface **tmfifo_net0** will disappear. Make sure the rshim service is configured to auto start at reboot. We can do that now using systemctl. Here we set the service to auto start and start the service.

```bash
sudo systemctl enable rshim --now
```

The **tmfifo_net0** interface is now back. We didn't configure the IP to persist so run the
following command to assign the IP address back to this interface. Then confirm it is present.

```shell
sudo ip address add 192.168.100.1/30 dev tmfifo_net0
ip address show tmfifo_net0
```

Now let's get back to the RDMA values. Run this command:

```bash
sudo mst status -v
```

The expected output looks like this:

![NVIDIA cards seen from host](images/nvidia-cards-on-host.png)

We expect to see that the two BlueField cards have RDMA values.

Assuming we have RDMA values for the BlueField cards we can now check the status of the associated network interfaces too. You should be able to see these referenced in the mst status output.

```bash
ip addr show enp181s0f0np0
ip addr show enp181s0f1np1
```

![dpu interfaces on host](images/dpu-interfaces-on-host.png)

If the interfaces are not up, run this command:

```bash
sudo ip l set up enp181s0f0np0

sudo ip l set up enp181s0f1np1
```

Repeat the ip addr show command:

```bash
ip addr show enp181s0f0np0
ip addr show enp181s0f1np1
```

Here we can set the number of interfaces we want but in this lab we only need one scalable function.  We are going to add this to **mlx5_3** which should associate this scalable function with interface 1 on the dpu. **mlx5_2** is associated to interface 0 on the dpu. In general in this lab we are using interface 0 for external use cases and 1 for internal user cases.

Here we can see the links to all the directories configured for the existing interfaces.

```bash
ls -la /sys/class/infiniband/
```

Now we can add one **Virtual Function** to an external interface (which will be **mlx5_3**) on the
dpu by changing a 0 value to a 1 in `/sys/class/infiniband/mlx5_3/device/sriov_numvfs`. If we wanted a second **virtual function added, we'd change the value to 2.

```bash
sudo cat /sys/class/infiniband/mlx5_3/device/sriov_numvfs
echo '1' | sudo tee -a /sys/class/infiniband/mlx5_3/device/sriov_numvfs
```

now confirm the update to the srivo_numvfs file.

```bash
sudo cat /sys/class/infiniband/mlx5_3/device/sriov_numvfs
```

Now we will look at the new Virtual Function (VF) created based on the second DPU interface. You should also see the standard Host interfaces that corresponds to the DPU interfaces which probably is something like **enp181s0f0np0** and **enp181s0f1np1** in addition to the newly created a Virtual Function (VF) for the DPU Interface 1. We do not need to focus much on the two standard interfaces but just be aware that is why you will see them listed on the Host. When we created the new VF, it will also create a VF representor on the DPU.  The reason for having the VF representor and the VF is so traffic from our internal TMM pod network on the DPU can communicate with the Host network where we have deployed to the Host node. We do not need to create a VF that corresponds to the external interface of TMM because this interface does not need to be connected to the Host. We are first checking for the virtual function using `v0:` or `v.:`.
Next we look for all the interfaces on enp181s0, both physical and virtual.

You can see the newly create VF on the **titanX** host by running the following. In the case here,
it is **enp181s0f1v0**.

```bash
ip addr show | grep v0:
```

Example using ip and ifconfig

![interface](./images/virtual-function-interface-host.png)

You can run the below command to view both the physical and virtual interfaces.

```bash
ifconfig -a | grep enp181s0
```

![dpu virtual interfaces on the host](images/dpu-virtual-interfaces-on-host.png)

Now we will assign an IP address to the VF interface **enp181s0f1v0** on the host node then bring
it up. We will use this interface later as the default gateway for our Host node that will be used by TMM to route ingress traffic.

```bash
sudo ip addr add 192.168.20.52/24 dev enp181s0f1v0
sudo ifconfig enp181s0f1v0 up
ip addr show enp181s0f1v0
```

To make this configuration persist across reboots, run this command:

```bash
cat << EOF | sudo tee /etc/netplan/30-vf-config.yaml
network:
  version: 2
  ethernets:
    enp181s0f1np1:
      dhcp4: no
      virtual-function-count: 1
    enp181s0f1v0:
      link: enp181s0f1np1
      dhcp4: no
      addresses:
        - 192.168.20.52/24
EOF
sudo chmod 600 /etc/netplan/30-vf-config.yaml
```

A netplan config file should have restricted permissions, so issue the following command:

```bash
sudo chmod 600 /etc/netplan/30-vf-config.yaml
```

Then run the following command to apply the config:

```bash
sudo netplan apply
```

The work completed on the **Host** has now resulted in the creation of a representor being created
on the **DPU**. If we had created multiple Virtual Functions we would see an equal number of
representors on the DPU.

You can verify the creation of the representor on the DPU with the following command:

```bash
ssh ubuntu@192.168.100.2 ifconfig | grep vf.:
```

Example output below.

```bash
npi@titan6:~$ ssh ubuntu@192.168.100.2 ifconfig | grep vf.:
ubuntu@192.168.100.2's password:
pf1vf0: flags=4163<UP,BROADCAST,RUNNING,MULTICAST>  mtu 1500
```

## Scalable and Virtual Function NVIDIA documentation

Scalable Functions(SF) are found on the DPU.  SF are light weight Virtual Functions. The DPU automatically creates an SF for each physical function at boot.

Virtual Functions are found on the host. Virtual functions are additional PCI devices on the host exposed by the core network devices allowing direct network traffic with the DPU via the PCIe bus. VFs allow sharing of the physical devices across multiple application/VMs.

[Virtual Function(VF)](https://docs.nvidia.com/doca/sdk/doca+virtual+functions+user+guide/index.html)
[Scalable Function(SF)](https://docs.nvidia.com/doca/sdk/bluefield+scalable+function+user+guide/index.html)

Now we can find the representor for the Virtual Function we just created on the Host node.  The representor on the DPU node will be called a Virtual Function (vf) also but it will be associated to a Physical Function (pf).  So, now we want to find a interface that ends in vf[0-9] which in our case should be something that ends in vf0 as we only created one Virtual Function on the Host node.

### DPU Configuration

> Login to the **DPU** node.

Execute the following command **on the DPU**:

```bash
ifconfig | grep vf.:
```

> Note: This may look familiar from when we ran the command from the host on the DPU.

The expected output looks like this:

![pf1vfo](images/pf1vf0.png)

So, you should have found **pf1vfo** pf1 (physical function1) vf0 (virtual function 0).

Run mst on the DPU to find the PCI, RDMA and NET details for your DPU interfaces.

```bash
sudo mst status -v
```

Typically, DPU interface 0 and 1 are defined at mlx5_0 and mlx5_1 respectively.

![DPU interface details](images/dpu-interface-details.png)

We can also check the values of the Scalable Function (SF) files on the DPU to determine which interface each references. The path shown below should indicate the PCI address for **mlx5_0** and **mlx5_1** as **0000:03:00.0** and **0000:03:00.1** respectively.

```bash
ls  /sys/bus/auxiliary/devices | grep mlx5_core.sf..
```

```bash
ls -la /sys/bus/auxiliary/devices/mlx5_core.sf.2
```

```bash
ls -la /sys/bus/auxiliary/devices/mlx5_core.sf.3
```

![DPU Scalable Function details](images/dpu-sf-file-details.png)

## Assigning MAC addresses to the Scalable Functions

We are going to assign our newly created Scalable Functions Private [MAC address range options](https://en.wikipedia.org/wiki/MAC_address). You don't have to start with 0 as shown but I do based on habit.

```bash
02-xx-xx-xx-xx-xx
06-xx-xx-xx-xx-xx
0A-xx-xx-xx-xx-xx
0E-xx-xx-xx-xx-xx
```

Valid MAC values are 0-9, a-f and A-F in 6 sets of 2 characters.  Possible valid private mac address examples:

```bash
0E:F5:F5:00:00:01
0E:F5:F5:00:00:02
```

Before creating SFs, you can run the following so you can see a list of interfaces.

```bash
ip -br a s
```

Now we can create new Scalable Functions (SF) and assign private MAC addresses to them: one for the
internal and one for the external network of f5-tmm. The SF corresponding to the second interface
of our **DPU node** becomes the **internal** interface on our **DPU node** that communicates with
the backend POD on the **Host node**.

```bash
sudo /sbin/mlnx-sf --action create --device 0000:03:00.0 --sfnum 1 --hwaddr 0E:F5:F5:00:00:01
```

You can list your interfaces and will notice **two** SFs: one is the Physical Representor,
*enp3s0f0s1*, and the other is the SF Representor,en3f0pf0sf1.

```bash
ip -br a s
```

Now to create the second interface using **mlx5_3**, this will be for DPU interface 1. If we wanted to
create a second SF for DPU interface 0 we would keep the device id of 03:00.0 and increment the `sfnum`.

```bash
sudo /sbin/mlnx-sf --action create --device 0000:03:00.1 --sfnum 1 --hwaddr 0E:F5:F5:00:01:01
```

Like the first command, you will see two new interfaces.

```bash
ip -br a
```

Now find the interface that has been assigned your MAC address.  In my case it was **enp3s0f0s1** and **enp3s0f1s2**. We will assign IP addresses to these soon.

```bash
ifconfig | grep f5:f5 -B1
```

![find mac address](images/sf-interfaces-via-mac.png)

We can also find the new Scalable Functions (SF) links under /sys/bus/auxiliary/devices.

>**Note**: I am using xargs -I to create the variable SF and then using that in the simple ls command to show the values.

```bash
ls  /sys/bus/auxiliary/devices/ | grep mlx5_core.sf..
```

```bash
ls  /sys/bus/auxiliary/devices/ | grep mlx5_core.sf.. | xargs -I SF ls -la /sys/bus/auxiliary/devices/SF
```

The expected output looks like this:

![mlx5_core.sf](images/mlx5_core.sf.png)

There are now 4 scalable functions.

Now we can assign IP addresss to the phsyical representors.  Find the interface by locating your MAC address.

```bash
ip a s | grep f5:f5:00:00:01 -B1
```

The expected output looks like this:

![First SF interface identified by private MAC](images/find-sf-interface-by-mac.png)

> You must select the appropriate interface as shown by the above command. The interface names vary.

```bash
sudo ip address add 192.168.10.50/24 dev <interface name>
```

> Example: sudo ip address add 192.168.10.50/24 dev enp3s0f0s1

```bash
ip address show <interface>
```

Check your address assignment:

> example: ip address show enp3s0f0s1

Now we do it again for the next interface.

```bash
ip a s | grep f5:f5:00:01:01 -B1
```

```bash
sudo ip address add 192.168.20.50/24 dev <interface>
```

```bash
ip address show <interface>
```

Here is an example of what you should be seeing now.

![DPU SF interface f0s1](images/dpu-sf-representor-interface.png)

## Setting up the DPU bridges

>**Note**: We will use interface **0** for **external** and interface **1** for **internal** traffic.

There are some default bridges created that we can review now but we will also remove.

```bash
sudo ovs-vsctl show
```

![default ovs bridge](images/dpu-bridges-to-remove.png)

Now we are going to remove the default bridges before creating our own.

```bash
sudo ovs-vsctl del-br ovsbr1
sudo ovs-vsctl del-br ovsbr2
sudo ovs-vsctl show
```

Then we will create our internal and external bridges.

![Network diagram](images/bnk_lab_diagram.png)

>**Note**: Remember this is done on the DPU, if you start doing it on the host just delete the bridges you created.

```bash
sudo ovs-vsctl add-br sf_external
```

```bash
sudo ovs-vsctl add-br sf_internal
```

Add the physical interface p0 to the external bridge

```bash
sudo ovs-vsctl add-port sf_external p0
```

Next we can add our Scalable Function (SF) the same bridge. Remember we gave this a mac and an IP address.

>**Question**: Are we adding interface 0 or 1 on the DPU here, how can you confirm this? hint, mst status and the mlx5_core.sf.3 file.

```bash
ifconfig | grep en3f0pf0sf1 -A2
sudo ovs-vsctl add-port sf_external en3f0pf0sf1
```

Finally we will add the host physical function to the external bridge **pf0hpf**.

```bash
sudo ovs-vsctl add-port sf_external pf0hpf
```

Next we want to setup the internal side of the bridge. We want to add the physical interface p1, SF1 (en3f1pf1sf1) and the physical function1 virtual function0 (pf1vf0).

<!--add blurbs to identify/describe which interfaces are being added to bridge -->
```bash
sudo ovs-vsctl add-port sf_internal p1
```

```bash
sudo ovs-vsctl add-port sf_internal en3f1pf1sf1
```

```bash
sudo ovs-vsctl add-port sf_internal pf1vf0
```

Now we can review the updates.

```bash
sudo ovs-vsctl show
```

This is what is should look like when done.

![custom ovs bridge](images/dpu-custom-ovs-bridge.png)

## Join the DPU to the kubernetes cluster

When we pushed the image to the DPU, it included a kubernetes installation. We removed it and reinstalled with the components we want.

Now we want to join our DPU node to the Host node kubernetes cluster.  To complete this we need the join command string with the cluster token values.  This was provided in the output when the initial kubernetes installation was completed.  However, if you don't have that string available we can generate a new on the host node using.

>**Note**: Run this command on the **Host node** to generate the join token and command.

```bash
kubeadm token create --print-join-command
```

Here is sample output. Your token and discovery token certificate hash will be different, of course.

![kube print join command](images/kube-print-join-cmd.png)

>**Note**: Run this command on the **DPU node**.

Copy and paste the entire output line **on the DPU node** command line and run the join command. Be sure to prepend the join command with **sudo**.

![kube join cluster](images/kube-join.png)

As the output suggested, run the following command onthe **Host** to check node status:

```bash
kubectl get nodes -A
```

It may take a minute, but we expect to see two ready nodes, as shown below:

![kube nodes](images/kube-nodes.png)

At this point you have added the dpu node to your cluster, congratulations!

Now return to the Host as this is where we have **kubectl** configured and check to make sure all your PODs are running and healthy.  Check for any issues in the events.

> Note: **$sbt** is a variable added to .bashrc as part of the host OS configuration for the user. $sbt expands to "--sort-by=time"

```bash
ssh titanX.npi.f5net.com
kubectl get pods -A
kubectl get pods -A -owide | grep -v Running
kubectl get events $sbt
```

( Next: [Use Case 3 lab](../../use-case3/lab/README.md))  
( Previous: [Use Case 1 lab](../../use-case1/lab/README.md))  

___
End of Section
___
