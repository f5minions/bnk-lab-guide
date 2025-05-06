# Use Case 2: Prepare Kubernetes for Titan - Interactive Lab

## Introduction

In this lab we will complete steps required to get the Kubernetes configuration ready to support Titan. These steps include:

* multus - update the memory
* reconfigure kubernetes on the DPU
* join dpu to cluster

## Working on the Host node

```bash
cd install
vi multus-daemonset-thick.yaml
kubectl delete -f multus-daemonset-thick.yaml
kubectl create -f multus-daemonset-thick.yaml
```

Review RDMA values, they will be missing

```bash
sudo mst status -v
sudo mst start
sudo mst status -v
sudo modprobe mst_pci
sudo mst status -v
```

Now we want to create a virtual function on the host that will be used as the default interface for ingress traffic later in the labs.

```bash
ip addr show enp181s0f0np0
ip addr show enp181s0f1np1
```

Now create a virtual function related to enp181s0f0np1

```bash
sudo cat /sys/class/infiniband/mlx5_3/device/sriov_numvfs
echo '1' | sudo tee -a /sys/class/infiniband/mlx5_3/device/sriov_numvfs
```

we can see the function

```bash
ip addr show | grep v0:
```

now we want to assign an IP which will be used later by the ingress as the dfgw.

>**Note**: If this address is not utilized all traffic will egress the tmm using eth0 and not the ....

```bash
sudo ip addr add 192.168.20.52/24 dev enp181s0f1v0
sudo ifconfig enp181s0f1v0 up
ip addr show enp181s0f1v0
```

## Moving to the DPU node

Typically, DPU interface 0 and 1 are defined at mlx5_0 and mlx5_1 respectively.We can also check the values of the SF files on the DPU to determine which interface each references. The path shown below should indicate the PCI address for mlx5_0 and mlx5_1 as 0000:03:00.0 and 0000:03:00.1 respectively.

```bash
ls  /sys/bus/auxiliary/devices | grep mlx5_core.sf..
ls -la /sys/bus/auxiliary/devices/mlx5_core.sf.2
ls -la /sys/bus/auxiliary/devices/mlx5_core.sf.3
```

Private [MAC](https://en.wikipedia.org/wiki/MAC_address) address range options.  Actually, you don't have to start with 0 as shown but I do based on habit.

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

Now we can assign a private MAC addresses to our soon to be created new scalable functions. We will add a MAC address to the second interface of our **DPU node** which will become the **internal** interface on our **DPU node** that communicates with the POD on the **Host node**.

```bash
sudo /sbin/mlnx-sf --action create --device 0000:03:00.1 --sfnum 1 --hwaddr 0E:F5:F5:00:00:01
```

Now to create the second interface using mlx5_3, this will be for DPU interface 1.  If we wanted to create a second SF for DPU interface 0 we would keep the device id of 03:00.0 and increment the sfnum.

```bash
sudo /sbin/mlnx-sf --action create --device 0000:03:00.0 --sfnum 1 --hwaddr 0E:F5:F5:00:01:01
```

![create devices](../images/dpu-create-devices-with-mac.png)

Now find the interface that has been assigned your MAC address.  In my case it was **enp3s0f0s1** and **enp3s0f1s2**. We will assign IP addresses to these soon.

```bash
ifconfig | grep f5:f5 -B1
```

![find mac address](../images/sf-interfaces-via-mac.png)

We can also find the new Scalable Functions (SF) links under /sys/bus/auxiliary/devices.

>**Note**: I am using xargs -I to create the variable SF and then using that in the simple ls command to show the values.

```bash
ls  /sys/bus/auxiliary/devices/ | grep mlx5_core.sf..
ls  /sys/bus/auxiliary/devices/ | grep mlx5_core.sf.. | xargs -I SF ls -la /sys/bus/auxiliary/devices/SF
```

Now we can assign and IP address to this device.  Find the interface by locating your MAC address.

```bash
ip a s | grep f5:f5:00:00:01 -B1
sudo ip address add 192.168.10.50/24 dev enp3s0f0s1
ip address show enp3s0f0s1
```

Now we do it again for the next interface.

```bash
ip a s | grep f5:f5:00:01:01 -B1
sudo ip address add 192.168.20.50/24 dev enp3s0f1s1
ip address show enp3s0f1s1
```

Here is an example of what you should be seeing now.

![DPU SF interface f0s1](../images/dpu-sf-representor-interface.png)

## Setting up ovs internal and external bridges on the DPU node

>**Note**: We will use interface **0** for **external** and interface **1** for **internal** traffic.

There are some default bridges created that we can review now but we will also remove.

```bash
sudo ovs-vsctl show
```

![default ovs bridge](../images/dpu-default-ovs-bridge.png)

Now we are going to remove the default bridges before creating our own.

```bash
sudo ovs-vsctl del-br ovsbr1
sudo ovs-vsctl del-br ovsbr2
sudo ovs-vsctl show
```

Then we will create our internal and external bridges.

>**Note**: remember this is done on the DPU, if you start doing it on the host just delete the bridges you created.

```bash
sudo ovs-vsctl add-br sf_external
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

```bash
sudo ovs-vsctl add-port sf_internal p1
sudo ovs-vsctl add-port sf_internal en3f1pf1sf1
sudo ovs-vsctl add-port sf_internal pf1vf0
```

Now we can review the updates.

```bash
sudo ovs-vsctl show
```

This is what is should look like when done.

![custom ovs bridge](../images/dpu-custom-ovs-bridge.png)





## Review Multus installation

Multus allows us to have more than one network interface assigned to a POD.  Multus wants to find a default network plugin (CNI) installed which in our case is Calico. It is necessary, but complicates our environment. Many troubles are resolved by removing and reinstalling Multus. Check on whether the Multus daemonset is running:

```bash
kubectl get daemonsets.apps -n kube-system | grep multus
```

The expected output looks like this:

![Multus status](images/multus-is-running.png)

## sriov plugin - review the configmap for the Bluefield (DPU) interfaces

A Scalable Function (SF) is not available to the k8s cluster by default. So we need the SRIOV
Plugin DaemonSet to enable these so they are available to use by k8s.

```bash
kubectl get configmap -n kube-system
```

The expected output looks like this:
<!-- Does it look like this at this stage? -->
![Configmap](images/configmap.png)

## SRVIOV

Now check the SRIOV

```bash
kubectl -n kube-system get ds/kube-sriov-device-plugin
```

The expected output looks like this:

![SR-IOV Device](images/kube-sriov-device-output.png)




## Copy the Scalable Functions binary to the DPU

## Install the API Gateway

## Join the DPU to the kubernetes cluster

When we pushed the image to the DPU, it included a kubernetes installation. We will remove it and start fresh.

### Remove kubernetes stuff from the DPU
<!-- not doing this - done for user - explain what was done -->

<!--
### Install kubernetes stuff on the DPU

Now review the persistent configuration for the scalable function on the Host node that will be used by the Kubernetes cluster to route traffic from the DPU node to the Host node. First check the current config:

```bash
ip address show enp181s0f1v0
```

Now check the netplan file.

```bash
cat /etc/netplan/30-vf-config.yaml
```

If all the addresses are as expected, continue.

## Prep DPU for Kubernetes

Now we are going to prep the DPU for our Kubernetes install.  We can start with creating the configuration file for overlay, bridge netfilter and vfio_pic module support.

The overlay module allows Kubernetes to manage and interact with the container images. Containers typically include multiple directories mounted on top of each other and the overlay module supports kubernetes presenting this in a single view.

The bridge netfilter enables iptables functionality on the network bridges as packets are forwarded through.

Virtual Function I/O (VFIO) allows virtual machines direct access to a PCI hardware resource which drastically improves the performance.  This is one of the ways we are able to leverage the high network throughput provided by the BlueField interfaces.
<!--
```bash
cat << EOF | sudo tee /etc/modules-load.d/custom.conf
overlay
br_netfilter
vfio_pci
EOF
```

Setup ip forwarding and bridge support at the system level.

```bash
cat << EOF | sudo tee /etc/sysctl.d/kubernetes.conf
net.bridge.bridge-nf-call-ip6tables = 1
net.bridge.bridge-nf-call-iptables = 1
net.ipv4.ip_forward = 1
EOF
```
-->
Next we want to check huge pages on the DPU.  We do this in the grub config. We can check the status of hughpages now via /proc/meminfo and we check again after the reboot.

```bash
grep -i hugepages /proc/meminfo
```

<!-- do we want to talk about nohugepages on host? -->
<!--
```bash
sudo cp /etc/default/grub grub.orig
sudo sed -i 's/DEFAULT=""/DEFAULT="default_hugepagesz=2MB hugepagesz=2M hugepages=12544"/' /etc/default/grub
```

```bash
sudo update-grub
```

```bash
cat /etc/default/grub
```

```bash
sudo reboot
```

The DPU card will probably take about a minute to reboot. If you are concerned you could use **minicom** to attach to the console and monitor the boot process.

<details><summary> Installing minicom and using it to attach to the DPU console</summary>
If you do not have **minicom** installed, run this command on the host: `sudo apt install minicom`.

Once it is installed, run this command to attach to the DPU console.
```bash
sudo minicom -D /dev/rshim0/console
```

When done type exit to leave the session and this will take you back to the minicom terminal.  To close the terminal enter `CTRL- a z x`, This is control-a then z, then x and confirm you want to exit. </details>

Once the DPU is back online check the status on hugepages support.

```bash
grep -i hugepages /proc/meminfo
```

The expected output looks like this:

![hugepages via /proc/meminfo](images/hugepages.png) -->

<!-- Header for weird interface DPU stuff -->

Now we can find the representor for the Virtual Function we just created on the Host node.  The representor on the DPU node will be called a Virtual Function(vf) also but it will be associated to a Physical Function (pf).  So, now we want to find a interface that ends in vf[0-9] which in our case should be something that ends in vf0 as we only created one Virtual Function on the Host node.

```bash
ifconfig | grep vf.:
```

The expected output looks like this:

![pf1vfo](images/pf1vf0.png)

So, you should have found **pf1vfo** pf1 (physical function1) vf0 (virtual function 0).

Run mst on the DPU to find the PCI, RDMA and NET details for your DPU interfaces.

```bash
sudo mst status -v
```

Typically, DPU interface 0 and 1 are defined at mlx5_0 and mlx5_1 respectively.

![DPU interface details](images/dpu-interface-details.png)

We can also check the values of the SF files on the DPU to determine which interface each references. The path shown below should indicate the PCI address for **mlx5_0** and **mlx5_1** as **0000:03:00.0** and **0000:03:00.1** respectively.

```bash
ls  /sys/bus/auxiliary/devices | grep mlx5_core.sf..
```

```bash
ls -la /sys/bus/auxiliary/devices/mlx5_core.sf.2
```

```bash
ls -la /sys/bus/auxiliary/devices/mlx5_core.sf.3
```

![DPU SF details](images/dpu-sf-file-details.png)

Private [MAC address range options](https://en.wikipedia.org/wiki/MAC_address).  Actually, you don't have to start with 0 as shown but I do based on habit.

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

Now we can assign a private MAC addresses to our newly defined scalable functions. We will add a MAC address to the second interface of our **DPU node** which will become the **internal** interface on our **DPU node** that communicates with the POD on the **Host node**.

```bash
sudo /sbin/mlnx-sf --action create --device 0000:03:00.1 --sfnum 1 --hwaddr 0E:F5:F5:00:00:01
```

Now to create the second interface using mlx5_3, this will be for DPU interface 1.  If we wanted to create a second SF for DPU interface 0 we would keep the device id of 03:00.0 and increment the sfnum.

```bash
sudo /sbin/mlnx-sf --action create --device 0000:03:00.0 --sfnum 1 --hwaddr 0E:F5:F5:00:01:01
```

The expected output looks like this:

![create devices](images/dpu-create-devices-with-mac.png)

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

Now we can assign and IP address to this device.  Find the interface by locating your MAC address.

```bash
ip a s | grep f5:f5:00:00:01 -B1
```

```bash
sudo ip address add 192.168.10.50/24 dev enp3s0f0s1
```

```bash
ip address show enp3s0f0s1
```

Now we do it again for the next interface.

```bash
ip a s | grep f5:f5:00:01:01 -B1
```

```bash
sudo ip address add 192.168.20.50/24 dev enp3s0f1s1
```

```bash
ip address show enp3s0f1s1
```

Here is an example of what you should be seeing now.

![DPU SF interface f0s1](images/dpu-sf-representor-interface.png)

<!--
## Setting up Kubernetes on the DPU

Now we need to setup containerd on the DPU. First we can create a folder to store our configuration files.

```bash
mkdir ~/k8s-setup
cd ~/k8s-setup
```

Now we can install runc

```bash
curl  -LO https://github.com/opencontainers/runc/releases/download/v1.2.1/runc.arm64
```

```bash
sudo install -m 755 runc.arm64 /usr/local/sbin/runc
```

Next install containerd

```bash
mkdir ~/k8s-setup
cd ~/k8s-setup
```

```bash
curl -LO https://github.com/containerd/containerd/releases/download/v1.7.23/containerd-1.7.23-linux-arm64.tar.gz
```

```bash
sudo tar Czxvf /usr/local/ containerd-1.7.23-linux-arm64.tar.gz
```

```bash
/usr/local/bin/ctr oci spec > cri-base.json
```

```bash
sudo cp cri-base.json /etc/containerd/cri-base.json
```

Next we can create the updated containerd config file.

```bash
cat << EOF | sudo tee /etc/containerd/config.toml
version = 2
root = "/var/lib/containerd"
state = "/run/containerd"
oom_score = 0
[grpc]
  max_recv_message_size = 16777216
  max_send_message_size = 16777216
[debug]
  address = ""
  level = "info"
  format = ""
  uid = 0
  gid = 0
[plugins]
  [plugins."io.containerd.grpc.v1.cri"]
    sandbox_image = "registry.k8s.io/pause:3.9"
    max_container_log_line_size = 16384
    enable_unprivileged_ports = false
    enable_unprivileged_icmp = false
    enable_selinux = false
    disable_apparmor = false
    tolerate_missing_hugetlb_controller = true
    disable_hugetlb_controller = true
    image_pull_progress_timeout = "5m"
    [plugins."io.containerd.grpc.v1.cri".containerd]
      default_runtime_name = "runc"
      snapshotter = "overlayfs"
      discard_unpacked_layers = true
      [plugins."io.containerd.grpc.v1.cri".containerd.runtimes]
        [plugins."io.containerd.grpc.v1.cri".containerd.runtimes.runc]
          runtime_type = "io.containerd.runc.v2"
          runtime_engine = ""
          runtime_root = ""
          base_runtime_spec = "/etc/containerd/cri-base.json"
          [plugins."io.containerd.grpc.v1.cri".containerd.runtimes.runc.options]
            systemdCgroup = true
            binaryName = "/usr/local/sbin/runc"
EOF
```

Now we can get the new service and restart containerd.

```bash
curl -L -O https://raw.githubusercontent.com/containerd/containerd/main/containerd.service
```

```bash
sudo cp containerd.service /etc/systemd/system/
```

```bash
sudo systemctl daemon-reload
```

```bash
sudo systemctl enable --now containerd
```

```bash
systemctl status containerd
```

The expected output for this series of commands looks like this:

![DPU containerd](images/dpu-containerd.png)

Now we can get the public key for the kubernetes repo.

```bash
sudo mkdir -p /etc/apt/keyrings
```

```bash
curl -fsSL https://pkgs.k8s.io/core:/stable:/v1.29/deb/Release.key | sudo gpg --dearmor -o /etc/apt/keyrings/kubernetes-apt-keyring.gpg
```

```bash
echo 'deb [signed-by=/etc/apt/keyrings/kubernetes-apt-keyring.gpg] https://pkgs.k8s.io/core:/stable:/v1.29/deb/ /' | sudo tee /etc/apt/sources.list.d/kubernetes.list
```

Now we can remove the old kubernetes packages and then install the new version.

>**Note**: If you want to remove the hold on a package run `sudo apt-mark unhold <package name>`.

```bash
export KVER=1.29.0-1.1
```

```bash
sudo apt update
```

```bash
sudo apt install -y kubelet=${KVER} kubeadm=${KVER} kubectl=${KVER}
```

```bash
sudo apt-mark hold kubelet kubeadm kubectl
```

```bash
sudo systemctl enable --now kubelet
```

```bash
sudo systemctl daemon-reload
```

```bash
sudo systemctl enable --now containerd
```

The expected output for that series of commands looks like this:

![kubernetes](images/DPU-k8s-install.png)

### Joining the DPU to the kubernetes cluster

Now we want to join our DPU node to the Host node kubernetes cluster.  To complete this we need the join command string with the cluster token values.  This was provided in the output when the initial kubernetes installation was completed.  However, if you don't have that string available we can generate a new on the host node using.

>**Note**: Run this command on the **Host node** to generate the join token and command.

```bash
kubeadm token create --print-join-command
```

Here is sample output. Your token and discovery token certificate hash will be different, of course.

![kube print join command](images/kube-print-join-cmd.png)

Copy and paste the entire output line **on the DPU node** command line and run the join command.

![kube join cluster](images/kube-join.png)

As the output suggested, run the following command to check node status:

```bash
kubectl get nodes -a
```

We expect to see two ready nodes, as shown below:

![kube nodes](images/kube-nodes.png)

At this point you have added the dpu node to your cluster, congratulations!

Now return to the Host as this is where we have **kubectl** configured and check to make sure all your PODs are running and healthy.  Check for any issues in the events.

>**Note**: **$sbt** is a variable added to .bashrc as part of the host OS configuration for the user. $sbt expands to "--sort-by=time"

```bash
ssh titanX.npi.f5net.com
kubectl get pods -A
kubectl get pods -A -owide | grep -v Running
kubectl get events $sbt
```
-->

( Next: [Use Case 3 Demo](../../use-case3/demo/README.md))
( Previous: [Use Case Demo](../demo/README.md))

___
End of Section
___
