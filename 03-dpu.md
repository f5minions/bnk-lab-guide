# 3. Configure DPU Networking
[Home page](00-overview.md)
<details>
<summary>Table of Contents</summary>
1. Introduction<br>  
2. Kubernetes configuration<br>
3. DPU configuration<br>
4. BNK deployment<br>
5. L4 Ingress<br>
6. HTTP Ingress<br>
7. Egress<br>
8. BGP Routing<br>
9. Analytics<br>
10. Troubleshooting
</details>

## DPU Deployment
In production deployments, the BNK dataplane (TMM pods) run on ARM cores on the Nvidia Bluefield-3 DPU cards. Each DPU card is configured as an separate Kubernetes Node and attached to the cluster. The DPU interfaces to the CPUs within the server over the PCIe bus

In this lab, we will simulate the DPU cards by deploying additional Ubuntu instances. A GRE tunnel is configured to represent the PCIe bus.

Run the following Bash script configures the required networking from the Jumphost. 
```bash
bash ~/my-bnk/create-internal-links.sh
``` 

### Create network-attachments

#### Add networkAttachmentDefinitions
In Kubernetes, NetworkAttachmentDefinition is a Custom Resource Definition (CRD) that is used primarily in the Multus CNI (Container Network Interface) plugin framework to define and manage additional network configurations for pods. It allows containers to have multiple network interfaces, beyond the default network interface provided by Kubernetes.

In this lab, we will attach interfaces named `outside` and `inside`.

### **ACTION:**  Instantiate the network-attachments
In our definition file, we define an `outside` and `inside` interface.

Use the file network-attachments.yaml
```bash
kubectl create -f network-attachments.yaml
```

<details markdown=1>
<summary>Expand: network-attachments.yaml file contents</summary>

Here is the configuration for `outside` and `inside`:

```yaml
apiVersion: k8s.cni.cncf.io/v1
kind: NetworkAttachmentDefinition
metadata:
  name: outside
  namespace: default
spec:
  config: |
    {
      "cniVersion": "0.3.1",
      "type": "macvlan",
      "master": "ens6",
      "mode": "bridge",
      "ipam": {},
      "logLevel": "debug",
      "logFile": "/var/log/net-attach-oustside.log"
    }
---
apiVersion: k8s.cni.cncf.io/v1
kind: NetworkAttachmentDefinition
metadata:
  name: inside
  namespace: default
spec:
  config: |
    {
      "cniVersion": "0.3.1",
      "type": "macvlan",
      "master": "ens7",
      "mode": "bridge",
      "ipam": {},
      "logLevel": "debug",
      "logFile": "/var/log/net-attach-internal.log"
    }
```

</details>

<details markdown=1>
<summary>Expand: Details about the `spec` section of the NetworkAttachmentDefinition YAML</summary>

##### Spec

The `spec` field contains the network configuration in JSON format.

| **Field**              | **Details**                                                                                     |
|------------------------|-----------------------------------------------------------------------------------------------------|
| `apiVersion`          | Specifies the API version for the definition. In this case, it is `k8s.cni.cncf.io/v1`.             |
| `kind`                | Defines the type of resource. Here, it is `NetworkAttachmentDefinition`.                             |
| `metadata.name`       | The name of the network attachment definition. Here, it is `external`.                               |
| `metadata.namespace`  | The namespace where the resource is deployed. This is set to `default`.                              |
| `spec.config`         | The network configuration specified in JSON format.                                                 |
| **`config` Object**   | **Description of Configuration Fields:**                                                            |
| `cniVersion`          | Specifies the container network interface (CNI) plugin version being used (`0.3.1`).                 |
| `type`                | Specifies the CNI plugin type. Here, it is `macvlan`, which allows creating virtual interfaces.       |
| `master`              | Defines the underlying network interface to used as the master. Here, it is `ens6`.                  |
| `mode`                | Specifies how the macvlan interfaces operate. It is set to `bridge`.                                 |
| `ipam`                | An empty object for IP address management (IPAM), meaning no IPAM configuration is specified.        |
| `logLevel`            | Specifies the logging level for the plugin. It is set to `debug`.                                    |
| `logFile`             | Indicates the location of the log file for the plugin. It is `/var/log/net-attach-external.log`.     |

---

#### What Does This Configuration Achieve?

1. **Type of Network**: Creates an additional networks for pods using the `macvlan` plugin on the `ens6` and `ens7` host NIC in bridge mode.
2. **Traffic Isolation**: Allows pods to communicate with each other over a virtual layer-2 bridge while sharing the physical NIC (`ens6` or `ens7`).
3. **No IPAM Config**: Since the `ipam` field is empty, the pods connected to this network will not automatically receive an IP address. Manual IP assignment or an external DHCP service will be required.
4. **Logging**: Debug logs will be written to `/var/log/net-attach-outside.log` or `/var/log/net-attach-inside.log`, providing detailed insights into the network setup process.

*End NetworkAttachmentDefinition YAML details section*


</details>

### Create vlans
*The F5SPKVLAN Custom Resource (CR) configures the Traffic Management Microkernel (TMM) network interface for direct connections to the phycical interfaces. In addtion it handles the settings: VLAN tags, Self IP addresses, Maximum Transmission Size (MTU), bonding, and packet hashing algorithms. This overview discusses the F5SPKVLAN CR. For the full list of CRs, refer to the [BIG-IP Next for Kubernetes CRs](https://clouddocs.f5.com/bigip-next-for-kubernetes/2.0.0-GA/bnk-configure-network.html).*

```yaml
apiVersion: "k8s.f5net.com/v1"
kind: F5SPKVlan
metadata:
  name: internal-vlan
  namespace: default
spec:
  name: internal-val
  interfaces:
    - "1.2"
  tag: 0
  selfip_v4s:
    - 10.1.10.201
      10.1.10.202
      10.1.10.203
  prefixlen_v4: 24
  selfip_v6s:
    - 2001::10:1:20:201
      2001::10:1:20:202
      2001::10:1:20:203
  prefixlen_v6: 112
  auto_lasthop: "AUTO_LASTHOP_ENABLED"
```



The F5SPKVLAN Custom Resource (CR) configures the Traffic Management Microkernel (TMM) network interface settings: VLAN tags, Self IP addresses, Maximum Transmission Size (MTU), bonding, and packet hashing algorithms.

Here’s a breakdown of each section of the YAML:

---

| **Field**         | **Details**                                                                                                                                                                                                                                                           |
|--------------------|------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|
| **`apiVersion`**   | Specifies the API group and version for the custom resource.<br> Indicates that the resource is managed by the F5SPK system and conforms to version `v1` of `k8s.f5net.com`.                                                                                           |
| **`kind`**         | Specifies the type of resource being defined.<br> In this case, it is `F5SPKVlan`, representing a VLAN configuration for an F5 BIG-IP system.                                                                                                                          |
| **`metadata`**     | Contains metadata about the resource:<br>   - **name**: The name assigned to the VLAN resource (`external`).<br>   - **namespace**: The Kubernetes namespace where the resource resides (`default`).                                                                     |
| **`spec`**         | Specifies the desired state and settings for the VLAN, including:                                                                                                                                                                                                    |
| **`name`**         | Specifies the name of the VLAN (`external`).                                                                                                                                                                                                                         |
| **`interfaces`**   | A list of physical or logical interfaces.<br> Specifies `1.2`, the interface on the `tmm` pod.                                                                                                                                                                       |
| **`tag`**          | A `tag` value of `0`, which typically means the traffic is untagged.                                                                                                                                                                                                 |
| **`selfip_v4s`**   | A list of IPv4 self IP addresses assigned to the VLAN.<br> Example: `10.1.20.201`.                                                                                                                                                                                   |
| **`prefixlen_v4`** | The subnet prefix length for the IPv4 self IP.<br> Example: `24` (equivalent to a subnet mask of `255.255.255.0`).                                                                                                                                                    |
| **`selfip_v6s`**   | A list of IPv6 self IP addresses assigned to the VLAN.<br> Example: `2001::10:1:20:201`.                                                                                                                                                                             |
| **`prefixlen_v6`** | The subnet prefix length for the IPv6 self IP.<br> Example: `112`.                                                                                                                                                                                                    |
| **`auto_lasthop`** | Controls the Auto Last Hop feature of the BIG-IP system.<br> Set to `AUTO_LASTHOP_ENABLED`, ensuring the system automatically tracks the last hop (return traffic path).                                                                                               |

---

### Purpose of the **SPKVLAN** YAML
This YAML file in this example is configuring a VLAN named `internal`, associating it with interface `1.2`, and configuring both IPv4 and IPv6 self-IP addresses with their respective subnet prefixes. The `tag: 0` configuration allows traffic to remain untagged. BNK acts as a load balancer in a Kubernetes environment and requires proper VLAN and networking configuration to route traffic correctly.


#### **ACTION:** Instantiate SPKVLAN
Create the vlan using the `internal-vlan.yaml` file:
Note: Ths will fail if the **f5-tmm** pod is not ready. Try again after **f5-tmm** is fully **Ready**
<details markdown=1>
<summary>Expand: example error when f5-tmm pod not ready</summary>

```bash
ubuntu@jumphost:~$ kubectl create -f internal-vlan.yaml

Error from server (InternalError): error when creating "internal-vlan.yaml": Internal error occurred: failed calling webhook "f5validate.f5net.com": failed to call webhook: Post "https://f5-validation-svc.default.svc:3340/f5-validator?timeout=10s": dial tcp 10.233.52.31:3340: connect: connection refused
Error from server (InternalError): error when creating "internal-vlan.yaml": Internal error occurred: failed calling webhook "f5validate.f5net.com": failed to call webhook: Post "https://f5-validation-svc.default.svc:3340/f5-validator?timeout=10s": dial tcp 10.233.52.31:3340: connect: connection refused
```
</details>


```bash
kubectl create -f internal-vlan.yaml
kubectl create -f red-vlan.yaml
```

### At this point you should see the "internal-vlan" and "red-vlan" interface on the tmm pod

You should see two additional interfaces associated to the IPs configured.

| IP           | interface name |
| ----------   | -------------- |
| 10.2.201.201 | external       |
| 10.1.20.201  | internal       |

<details markdown=1>
<summary>Expand: f5-tmm container network config <b>before</b> vlans installed</summary>

```bash
ubuntu@jumphost:/$ kubectl exec daemonsets/f5-tmm -c debug -- ip -br a
lo               UNKNOWN        127.0.0.1/8 ::1/128
xeth0@if16       UP
net1@if3         UP
net2@if4         UP
tmm              UP             169.254.0.253/24 fc00:f5::1/64 fe80::201:23ff:fe45:6700/64 fe80::298:76ff:fe54:3210/64
eth0             UNKNOWN        10.233.92.169/32 fe80::8c89:38ff:fe4b:fa8e/64 fe80::5855:92ff:fec5:c689/64
```
</details>


<details markdown=1>
<summary>Expand: f5-tmm container network config <b>after</b> vlans installed</summary>

```bash
ubuntu@jumphost:$ kubectl exec daemonsets/f5-tmm -c debug -- ip -br a
lo               UNKNOWN        127.0.0.1/8 ::1/128
xeth0@if16       UP
net1@if3         UP
net2@if4         UP
tmm              UP             169.254.0.253/24 fc00:f5::1/64 fe80::201:23ff:fe45:6700/64 fe80::298:76ff:fe54:3210/64
eth0             UNKNOWN        10.233.92.169/32 fe80::8c89:38ff:fe4b:fa8e/64 fe80::5855:92ff:fec5:c689/64
red-vlan         UNKNOWN        10.2.201.201/24 2001::10:1:10:201/112 fe80::d7:c1ff:fef9:6fa5/64 fe80::d8da:d5ff:fe61:e7b1/64
internal-vlan    UNKNOWN        10.1.20.201/24 2001::10:1:20:201/112 fe80::c87f:feff:feb2:6658/64 fe80::d826:c6ff:fe6c:50f3/64
```
</details>

<details markdown=1>
<summary>Expand: Important: Did you Annotate the  worker nodes with the IPs of internal facing interfaces?</summary>
**No action needed for this lab. This is already taken care of in the UDF lab**

Annotate Internal-facing interfaces
You must add an annotation to the Host node to establish static routes that direct traffic to the TMM pod on the DPU. The IP’s CIDR range must match the internal network’s CIDR range.

Here is what we did for the UDF. We only are IPv4:
```
kubectl annotate node node2 k8s.ovn.org/node-primary-ifaddr='{"ipv4":"10.1.20.13/24"}
kubectl annotate node node3 k8s.ovn.org/node-primary-ifaddr='{"ipv4":"10.1.20.14/24"}
```
See: [Annotate Internal-facing interfaces](https://clouddocs.f5.com/bigip-next-for-kubernetes/2.0.0-GA/bnk-configure-network.html#:~:text=the%20network%20successfully%3A-,Annotate%20Internal%2Dfacing%20interfaces,-%C2%B6)

</details>


&nbsp;
&nbsp;


### Create namespace "red" to be used by the application
On Jumphost:

```bash
kubectl create ns red
```


### 3.4 Deploy BNK

### **ACTION:** Instantiate the BNKGatewayClass CRD
This YAML describes a Custom Resource (CR) for a Kubernetes cluster with the `BNKGatewayClass`
resource type. The resource is defined within the Kubernetes ecosystem under the `k8s.f5.com`
API group and is used by FLO to deploy BNK.  

<details markdown=1>
<summary>Expand: Before deploying BNK, you should see the following in the `default` and `f5-utils` namespaces.</summary>

```bash
ubuntu@jumphost:~/my-bnk$ kubectl get pods
NAME                                         READY   STATUS     RESTARTS        AGE
f5-ipam-operator-78d9c9d664-zsmgg            1/1     Running    1 (3h48m ago)   8h
flo-f5-lifecycle-operator-5db565fc76-pnwsr   2/2     Running    0               8h

ubuntu@jumphost:~/my-bnk$ kubectl -n f5-utils get pods
No resources found in f5-utils namespace.
```

</details>

#
#### Navigation
Next: 4. [BNK deployment](04-bnk.md)  
Lab Guide [Table of Contents](00-overview.md)