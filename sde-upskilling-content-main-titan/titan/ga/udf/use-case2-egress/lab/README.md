# Egress Interactive Lab (UDF) Big-IP Next for Kubernetes 2.0 

#### Start the UDF
[SDE Titan lab-base](../../README.md#start-the-udf)  

## Table of Contents  

1. [Introduction](#1-introduction)
    - [What We will do](#what-we-will-do)
        
2. [Base BNK Steps](#2-base-bnk-steps)
    - [Add Network-AttachmentDefinitions](#21-add-network-attachmentdefinition)
    - [Create Namespace](#23-create-a-namespace-named-pink)
    - [Deploy BNK by creating BNKGatewayClass](#24-deploy-bnk-by-creating-bnkgatewayclass)
    - [Load SPKVlan Definitions](#25-load-the-spkvlan-definition)

3. [Egress Lab Steps](#3-egress-lab-steps)
    - [Bug workaround: Use a modified csrc pod](#31-create-the-workaround-modified-f5-spk-csrc-daemonset)
    - [Create SNAT Pool](#32-create-snatpool)
    - [Deploy Egress Configuration](#33-deploy-egress)
    - [Deploy Application](#34-deploy-application-to-pink-namespace)
    - [Test Egress from Application Pod](#35-test-egress-from-the-pink-application-container)
    - [Flow of an Egress Packet](#flow-of-an-egress-packet-through-tmm)
    - [Tcpdumps and stuff on TMM](#352-tcpdumps-and-stuff-on-tmm)
    - [Scale Application and Observe Route Changes](#353-scale-the-application-and-view-changes-to-the-ip-route-rules-on-the-application-node)
    - [(Optional)Troubleshooting with Netshoot Container](#optional-netshoot-container-in-application-deployment)

4. [Appendix](#appenix)
    - [Reference Files](#file-reference)
    - [BNK Documentation on CloudDocs](#bnk-on-nvidia-bluefield-3-dpu-documentation)
    - [Site Navigation](#site-navigation)


## 1. Introduction
In this interactive lab, you will configure an F5SPKVxlan configuration, allowing a host inside the Kubernetes cluster to initiate connections to hosts outside the cluster.

![Titan Egress High-Level](../../images/uc2/egress-pink-lab-high-level.png)


### What We will do:  
We need to create some base BNK objects before creating the egress configuration.  

#### Base objects
1. [**NetworkAttachmentDefinition:**](https://clouddocs.f5.com/bigip-next-for-kubernetes/2.0.0-GA/sriov-plugin.html?highlight=multus#multus-network-attachment-definition): Attach external and internal networks to pods.  
2. [**BNKGatewayClass:**](https://clouddocs.f5.com/bigip-next-for-kubernetes/2.0.0-GA/bnk-gatewayclass-parameters.html) Deploys BNK.  
4. [**SPKVlan:**](https://clouddocs.f5.com/bigip-next-for-kubernetes/2.0.0-GA/spk-vlan-crd.html) Configures the Traffic Management Microkernel (TMM) network interface settings: VLAN tags, Self IP, MTU, bonding, and packet hashing algorithms.


#### Egress-related objects

1. [**Application**](../../uc-files/uc2-egress/lab/pink-app.yaml): Nginx pod in the pink namespace acts as a client to test outbound connectivity from within the cluster.
1. [**F5SPKSnatpool**](https://clouddocs.f5.com/bigip-next-for-kubernetes/2.0.0-GA/spk-snatpool-crd.html): Pool of SNAT IPs for translating source IPs of outgoing traffic.
1. [**F5SPKEgress**](https://clouddocs.f5.com/bigip-next-for-kubernetes/2.0.0-GA/spk-egress-crd.html?highlight=f5spkegress#vxlan-with-f5spkegress-cr): Configuration for VXLAN and enabling outbound traffic routing through the VXLAN tunnel and f5-tmm pod.
5. **UDF host Client1**: This host also runs an NGINX web service on port 80
6. **Test**: Use `curl` from the NGINX pod to verify traffic flow through the VXLAN tunnel and SNAT to host `192.168.10.8:80` outside the cluster.




## 2. Base BNK steps
Note: Run kubectl commands from the Super Jumphost in UDF. 

#### Location of the lab YAML Files:
The YAML files for the interactive lab are located on Super Jumphost in the path below:  

```bash
cd /home/ubuntu/udf/uc-files/uc2-egress/lab
```

If you would like to quickly do the steps in the Base BNK setup section, you can run the
`pre-setup.sh` script and then skip straight to the [Egress lab steps](#3-egress-lab-steps). Otherwise, you
can skip the script and manually run the provided commands.

<details markdown=1>
<summary>Perform the pre-setup with a script</summary>

Note: To prepare for this lab, run this script on Super Jumphost to set up the egress configuration:

```bash
bash /home/ubuntu/udf/uc-files/uc2-egress/lab/prep/pre-setup.sh
```
</details>


### 2.1 Add [Network-AttachmentDefinition](https://clouddocs.f5.com/bigip-next-for-kubernetes/2.0.0-LA/network-attachment-definitions.html) 

In this lab, we will attach two interfaces, ens6, and ens7, naming them `external` and `internal`.
Use the existing `network-attachments.yaml` file to create the network attachments.

```bash
kubectl create -f ~/udf/uc-files/uc2-egress/lab/prep/network-attachments.yaml
```

<details markdown=1>
<summary>network-attachments.yaml file contents</summary>

```yaml
---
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
      "logFile": "/var/log/net-attach-external.log"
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
<summary>Details about the `spec` section of the NetworkAttachmentDefinition YAML</summary>  

##### Spec
The `spec` field contains the network configuration in JSON format.

| **Field**              | **Details**                                                                                         |
|------------------------|-----------------------------------------------------------------------------------------------------|
| `apiVersion`          | Specifies the API version for the definition. In this case, it is `k8s.cni.cncf.io/v1`.             |
| `kind`                | Defines the type of resource. Here, it is `NetworkAttachmentDefinition`.                             |
| `metadata.name`       | The name of the network attachment definition. Here, it is `external`.                               |
| `metadata.namespace`  | The namespace where the resource is deployed. This is set to `default`.                              |
| `spec.config`         | The network configuration specified in JSON format.                                                 |
| **`config` Object**   | **Description of Configuration Fields:**                                                            |
| `cniVersion`          | Specifies the container network interface (CNI) plugin version used (`0.3.1`).                 |
| `type`                | Specifies the CNI plugin type. Here, it is `macvlan`, which allows the creation of virtual interfaces.       |
| `master`              | Defines the underlying network interface to be used as the master. Here, it is `ens6`.                  |
| `mode`                | Specifies how the macvlan interfaces operate. It is set to `bridge`.                                 |
| `ipam`                | An empty object for IP address management (IPAM), meaning no IPAM configuration is specified.        |
| `logLevel`            | Specifies the logging level for the plugin. It is set to `debug`.                                    |
| `logFile`             | Indicates the location of the log file for the plugin. It is `/var/log/net-attach-external.log`.     |

#### What Does This Configuration Achieve?

1. **Type of Network**: Creates additional pod networks using the `macvlan` plugin on the `ens6` and `ens7` host NIC in bridge mode.
2. **Traffic Isolation**: Allows pods to communicate with each other over a virtual layer-2 bridge while sharing the physical NIC (`ens6` or `ens7`).
3. **No IPAM Config**: Since the `ipam` field is empty, the pods connected to this network will not automatically receive an IP address. Manual IP assignment or an external DHCP service will be required.
4. **Logging**: Debug logs will be written to `/var/log/net-attach-outside.log` or `/var/log/net-attach-inside.log`, providing detailed insights into the network setup process.

*End NetworkAttachmentDefinition YAML details section*  
</details>

&nbsp;
&nbsp;


### 2.3 Create a [namespace](https://kubernetes.io/docs/concepts/overview/working-with-objects/namespaces/) named `pink`
On Super Jumphost:
```
kubectl create ns pink
```

### 2.4 Deploy BNK by creating [BNKGatewayClass](https://clouddocs.f5.com/bigip-next-for-kubernetes/2.0.0-GA/bnk-gatewayclass-parameters.html)

Before we instantiate the **BNKGatewayClass** have a look at what pods are running in the `default` and `f5-utils` namespaces.  

On **Super Jumphost**:  
```  
kubectl pod && kubectl -n f5-utils get pod
```  

#### 2.4.1 Create **BNKGatewayClass** using `bnk-gatewayclass.yaml`:  

```bash
kubectl create -f ~/udf/uc-files/uc2-egress/lab/prep/bnk-gatewayclass.yaml 
```


<details markdown=1>
<summary>Contents of the bnk-gatewayclass.yaml file:</summary>

```yaml
apiVersion: k8s.f5.com/v1
kind: BNKGatewayClass
metadata:
  labels:
    app.kubernetes.io/name: f5-lifecycle-operator
  name: bnkgatewayclass-sample
spec:
  manifestVersion: "2.0.0-1.7.8-0.3.37"
  containerPlatform: Generic
  # Disable telemetry
  telemetry:
    loggingSubsystem:
      enabled: false
    metricSubsystem:
      enabled: false
  certificate:
    clusterIssuer: bnk-ca-cluster-issuer
  deploymentSize: "Small"
  image:
    repository: "repo.f5.com/images"
    imagePullSecrets:
    - name: far-secret
    imagePullPolicy: Always
  networkAttachments:
  - outside
  - inside

  # Features
  # CSRC Egress
  pseudoCNI:
    enabled: true
  # BGP: Disable
  dynamicRouting:
    enabled: false
  # Core dump files
  coreCollection:
    enabled: false
  # AFM: Disable
  firewallACL:
    enabled: false

  advanced:
    demoMode:
      enabled: true
    maintenanceMode:
      enabled: false
    pseudoCNI:
      env:
      - name: "EXCLUDE_CIDR"
        value: "10.233.64.0/18,10.233.0.0/18"
    tmm:
      env:
      - name: "TMM_CALICO_ROUTER"
        value: "default"
      # Below is specific to VM environments only, like the one here in UDF.
      - name: "TMM_MAPRES_ADDL_VETHS_ON_DP"
        value: "true"
```

</details>

<details markdown=1>
<summary>Details of bnk-gatewayclass.yaml</summary>
This is a custom Kubernetes resource definition (CR) for `SPKInstance`.


#### BNKGatewayClass YAML Explanation

##### **What Does This YAML Configuration Achieve?**


| **Field**                                | **Details**                                                                                                    |
|------------------------------------------|----------------------------------------------------------------------------------------------------------------|
| **`manifestVersion`**                    | Specifies the BNK Version to use, also known as the manifest version. It has versions all containers when BNK is deployed. |
| **`containerPlatform`**                  | Specifies the platform where BNK is deployed; in this case, it is a generic k8s cluster.                                 |
| **`telemetry.loggingSubsystem.enabled`** | Enable/Disable the FluentBit Sidecar         |
| **`telemetry.metricSubsystem.enabled`**  | Enable/Disable Toda Stats in the f5-tmm pod         |
| **`certificate`**                        | Specifies the name of your ClusterIssuer from Cert Manager     |
| **`deploymentSize`**                     | Specifies the size of f5-tmm.<br>- Small uses 2 threads<br> - Medium uses 4 threads<br> - Large uses 8 threads<br> - Max uses 16 thread<br> * 1 thread requires about 1.5 GB Hugepages |
| **`image`**                              | Specifies the container image repository to use when deploying BNK |
| **`pseudoCNI.enabled`**                  | Enable/Disable the the CSRC DaemonSet   |
| **`dynamicRouting.enabled`**             | Enable/Disable BGP  |
| **`coreCollection.enabled`**             | Enable/Disable collecting Core dumps from f5-tmm  |
| **`firewallACL.enabled`**                | Enable/Disable ACL firewall features  |
| **`advanced.DemoMode.enabled`**          | If enabled, f5-tmm will use minimal resources, which is single thread without HugePages and SR-IOV resources  |
| **`advanced.MaintenanceMode.enabled`**   | If disabled, allows modifying BNK resources such as Deployments, DaemonSet, Pods, etc. Otherwise you will not be able to change them.  |
| **`advanced.pseudoCNI.env`**             | You can add additional environment variables to CSRC. Setting `EXCLUDE_CIDR` with your k8s cluster's Pod and Service CIDR is recommended if you are using generic k8s<br> If you do not know your cluster CIDR, try finding it from `kubectl get cm kubeadm-config -n kube-system -o yaml`  |
| **`advanced.tmm.env`**                   | You can add additional environment variables to f5-tmm.  |

**NOTE:** We are adding the `TMM_MAPRES_ADDL_VETHS_ON_DP` variable to **f5-tmm** because this is a
VM-specific environment.

*End of BNKGatewayClass details*

</details>


#### 2.4.2 Now, a look at what pods are running in the `default` and `f5-utils` namespaces.  

```  
kubectl get pod && kubectl -n f5-utils get pod
```  


<details markdown=1>
<summary>Example: Before BNK pods in the `default` and `f5-utils` namespaces </summary>

```bash
ubuntu@superjump:~/udf/uc-files/udf-titan$ kubectl get pods
NAME                                         READY   STATUS     RESTARTS        AGE
f5-ipam-operator-78d9c9d664-zsmgg            1/1     Running    1 (3h48m ago)   8h
flo-f5-lifecycle-operator-5db565fc76-pnwsr   2/2     Running    0               8h

ubuntu@superjump:~/udf/uc-files/udf-titan$ kubectl -n f5-utils get pods
No resources found in f5-utils namespace.
```
</details>  


<details markdown=1>
<summary>Example: After BNK pods in the `default` and `f5-utils` namespaces </summary>

After waiting a few minutes, you should see BNK is now installed.

```bash
ubuntu@superjump:~$ kubectl get pods
NAME                                         READY   STATUS     RESTARTS       AGE
f5-cne-controller-7d896cff88-cwmlz           3/3     Running    0              74m
f5-ipam-operator-78d9c9d664-zs6nj            1/1     Running    5 (4h6m ago)   31h
f5-node-labeler-4gjb9                        0/1     Init:0/1   0              74m
f5-tmm-7vhqn                                 2/2     Running    0              73m
flo-f5-lifecycle-operator-5db565fc76-2rkpt   2/2     Running    6 (4h6m ago)   31h
ubuntu@superjump:~$ kubectl -n f5-utils get pods
NAME                                READY   STATUS    RESTARTS   AGE
f5-coremond-mgczl                   1/1     Running   0          74m
f5-coremond-wpn4n                   1/1     Running   0          74m
f5-coremond-xqnwh                   1/1     Running   0          74m
f5-crdconversion-7d6b7f5f64-pczgp   1/1     Running   0          74m
f5-dssm-db-0                        2/2     Running   0          74m
f5-dssm-db-1                        2/2     Running   0          72m
f5-dssm-db-2                        2/2     Running   0          71m
f5-dssm-sentinel-0                  2/2     Running   0          74m
f5-dssm-sentinel-1                  2/2     Running   0          72m
f5-dssm-sentinel-2                  2/2     Running   0          71m
f5-ipam-ctlr-6df47f8c4d-kfzcz       1/1     Running   0          73m
f5-rabbit-67d6fc6f-c44d8            1/1     Running   0          74m
f5-spk-cwc-59cf778696-gccxn         2/2     Running   0          74m
f5-toda-fluentd-799ff854c4-s2cxf    1/1     Running   0          74m
```

</details>

**NOTE:** You may notice the **csrc** pod is missing. This is a bug and we will work around this
during the egress use case.

**NOTE:** The **f5-node-labeler** DaemonSet is stuck in the `Init` state. This is okay because
this is running on a VM environment. BNK will remain functional throughout this lab.



&nbsp;
&nbsp;


### 2.5 Load the [SPKVlan:](https://clouddocs.f5.com/service-proxy/spk-vlan-crd.html) definition
The **F5SPKVLAN** Custom Resource (CR) configures the **Traffic Management Microkernel (TMM)** network interface settings: VLAN tags, Self IP addresses, Maximum Transmission Size (MTU), bonding, and packet hashing algorithms. For the full list of CRs, refer to the [**BIG-IP Next for Kubernetes CRs**](https://clouddocs.f5.com/bigip-next-for-kubernetes/2.0.0-LA/spk-custom-resources.html).


**Before** we do this, let us look at the tmm network interface configuration before the SPKVLAN is instantiated.

Exec into an interactive BASH shell in the tmm debug container of the tmm  pod:

```bash
kubectl exec -it daemonset/f5-tmm -c debug -- ip -br a
```

<details markdown=1>
<summary>TMM interfaces before SPKVlan created</summary>

The **outside** and **inside** interfaces not yet created:

```bash
ubuntu@superjump:~/udf/uc-files/uc2-egress/lab/prep$ kubectl exec -it daemonset/f5-tmm -c debug -- ip -br a
lo               UNKNOWN        127.0.0.1/8 ::1/128 
xeth0@if14       UP             
net1@if3         UP             
net2@if4         UP             
tmm              UP             169.254.0.253/24 fc00:f5::1/64 fe80::201:23ff:fe45:6700/64 fe80::298:76ff:fe54:3210/64 
eth0             UNKNOWN        10.233.92.147/32 fe80::1cad:94ff:fecf:fb05/64 fe80::7419:2cff:fe99:6f8/64 
```  

</details>  


#### 2.5.1 Load the VLAN

```bash
kubectl create -f ~/udf/uc-files/uc2-egress/lab/prep/vlan.yaml
```
 
<details markdown=1>
<summary>Loading VLANs will fail if f5-tmm pod is not ready. Details:</summary>
Try again after f5-tmm is fully ready.
Example error when f5-tmm pod is not ready:

```bash
ubuntu@superjump:$ k create -f ~/udf/uc-files/prep/vlan.yaml

Error from server (InternalError): error when creating "/home/ubuntu/udf/uc-files/uc2-egress/lab/prep/vlan.yaml": 
Internal error occurred: failed calling webhook "f5validate.f5net.com": 
failed to call webhook: Post "https://f5-validation-svc.default.svc:5000/f5-validator?timeout=10s": 
tls: failed to verify certificate: x509: certificate has expired or is not yet valid: 
current time 2025-03-24T21:28:44Z is after 2025-02-25T22:49:36Z

Error from server (InternalError): error when creating "/home/ubuntu/udf/uc-files/uc2-egress/lab/prep/vlan.yaml": 
Internal error occurred: failed calling webhook "f5validate.f5net.com": 
failed to call webhook: Post "https://f5-validation-svc.default.svc:5000/f5-validator?timeout=10s": 
tls: failed to verify certificate: x509: certificate has expired or is not yet valid: 
current time 2025-03-24T21:28:44Z is after 2025-02-25T22:49:36Z
```  
*End error details*
</details>

<details markdown=1>
<summary>vlan.yaml file contents</summary>

```yaml
---
apiVersion: "k8s.f5net.com/v1"
kind: F5SPKVlan
metadata:
  name: outside
  namespace: default
spec:
  name: outside
  interfaces:
    - "1.1"
  tag: 0
  selfip_v4s:
    - 192.168.10.201
  prefixlen_v4: 24
  selfip_v6s:
    - 2001::192:168:10:201
  prefixlen_v6: 112
  auto_lasthop: "AUTO_LASTHOP_ENABLED"
---
apiVersion: "k8s.f5net.com/v1"
kind: F5SPKVlan
metadata:
  name: inside
  namespace: default
spec:
  name: inside
  interfaces:
    - "1.2"
  tag: 0
  selfip_v4s:
    - 10.1.20.201
  prefixlen_v4: 24
  selfip_v6s:
    - 2001::10:1:20:201
  prefixlen_v6: 112
  auto_lasthop: "AUTO_LASTHOP_ENABLED"
  internal: true
```  
</details>


<details markdown=1>
<summary>F5SPKVlan YAML details</summary>

The F5SPKVLAN Custom Resource (CR) configures the Traffic Management Microkernel (TMM) network interface settings: VLAN tags, Self IP addresses, Maximum Transmission Size (MTU), bonding, and packet hashing algorithms. 

Here’s a breakdown of each section of the YAML:

---

| **Field**         | **Details**                                                                                                                                                                                                                                                           |
|--------------------|------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|
| **`apiVersion`**   | Specifies the API group and version for the custom resource.<br> Indicates that the resource is managed by the F5SPK system and conforms to version `v1` of `k8s.f5net.com`.                                                                                           |
| **`kind`**         | Specifies the type of resource being defined.<br> In this case, it is `F5SPKVlan`, representing a VLAN configuration for an F5 BIG-IP system.                                                                                                                          |
| **`metadata`**     | Contains metadata about the resource:<br>   - **name**: The name assigned to the VLAN resource (`outside`,`inside`).<br>   - **namespace**: The Kubernetes namespace where the resource resides (`default`).                                                                     |
| **`spec`**         | Specifies the desired state and settings for the VLAN, including:                                                                                                                                                                                                    |
| **`name`**         | Specifies the name of the VLAN (`outside`, `inside`).                                                                                                                                                                                                                         |
| **`interfaces`**   | A list of physical or logical interfaces.<br> Specifies `1.1` and `1.2`, the interface on the `tmm` pod.                                                                                                                                                                       |
| **`tag`**          | A `tag` value of `0` means the traffic is untagged.                                                                                                                                                                                                 |
| **`selfip_v4s`**   | A list of IPv4 self IP addresses assigned to the VLAN.<br> Example: `192.168.10.201`.                                                                                                                                                                                   |
| **`prefixlen_v4`** | The subnet prefix length for the IPv4 self IP.<br> Example: `24` (equivalent to a subnet mask of `255.255.255.0`).                                                                                                                                                    |
| **`selfip_v6s`**   | A list of IPv6 self IP addresses assigned to the VLAN.<br> Example: `2001::192:168:10:201`.                                                                                                                                                                             |
| **`prefixlen_v6`** | The subnet prefix length for the IPv6 self IP.<br> Example: `112`.                                                                                                                                                                                                    |
| **`auto_lasthop`** | Controls the Auto Last Hop feature of the BIG-IP system.<br> Set to `AUTO_LASTHOP_ENABLED`, ensuring the system automatically tracks the last hop (return traffic path).                                                                                             |  
| **`internal`** |  Must be included and set to `true` on the internal face TMM VLAN |   


---



#### Purpose of the **SPKVLAN** YAML
This YAML file configures two VLANs named `outside` and `inside`, associating it with interfaces
`1.1` and `1.2`, respectively. It also configures the IPv4 and IPv6 self-IP addresses with their
respective subnet prefixes. The `tag: 0` configuration allows traffic to remain untagged.

*End SPKVlan yaml details*
</details>



#### 2.5.2 Have a look and see the "inside" and "outside" interface on the f5-tmm pod  

To verify this, run `ip -br a` on the f5-tmm debug container. 

```bash
kubectl exec -it daemonset/f5-tmm -c debug -- ip -br a
```  

You should see 192.168.10.201
assigned to the **outside** interface and 10.1.20.201 assigned to the **inside** interface.

<details markdown=1>
<summary>Example: **outside** and **inside** interfaces configured on TMM</summary>  

```bash
ubuntu@superjump:~$ kubectl exec -it daemonset/f5-tmm -c debug -- ip -br a
lo               UNKNOWN        127.0.0.1/8 ::1/128 
xeth0@if14       UP             
net1@if3         UP             
net2@if4         UP             
tmm              UP             169.254.0.253/24 fc00:f5::1/64 fe80::201:23ff:fe45:6700/64 fe80::298:76ff:fe54:3210/64 
eth0             UNKNOWN        10.233.92.147/32 fe80::1cad:94ff:fecf:fb05/64 fe80::7419:2cff:fe99:6f8/64 
outside          UNKNOWN        192.168.10.201/24 2001::10:1:10:201/112 fe80::dc24:9cff:fea4:807d/64 fe80::f810:71ff:fe9d:c536/64 
inside           UNKNOWN        10.1.20.201/24 2001::10:1:20:201/112 fe80::b46c:88ff:fe24:5a18/64 fe80::84fa:53ff:fe0a:88d3/64 
```

</details>

*End of BNK base lab objects*
Now we are ready to configure Egress!

---

&nbsp;
&nbsp;


## 3. Egress lab steps
Note: YAML files are located on Super Jumphost at `/home/ubuntu/udf/uc-files/uc2-egress/lab/`.

Before going further, remember when we noticed the **f5-spk-csrc** DaemonSet was missing? The CSRC
pods (known as the **pseudoCNI**) are responsible for creating the proper VXLAN routes on the node of
our NGINX deployment in this use case. Create a **CSRC** CR, which then will deploy the
**f5-spk-csrc** Daemonset as the workaround for this bug.

### 3.1 Create the workaround modified **f5-spk-csrc** Daemonset  

```bash
kubectl create -f /home/ubuntu/udf/uc-files/uc2-egress/lab/csrc.yaml
```

#### 3.1.1 Then wait until the csrc pods go into the Running state.

```bash
kubectl -n f5-utils get po -w
```

&nbsp;
&nbsp;


### 3.2 Create snatpool 
Here, we will create a **F5SPKSnatpool**, which is referenced by the **F5SPKEgress** object. That object is created in the
next step. We only listed one for IPv4 and IPv6 because we only have one **f5-tmm** pod in the
cluster. If we had multiple DPU nodes running **f5-tmm** pods, we would need at least one or more
for each **f5-tmm** pod.

On Super Jumphost:  

```bash
kubectl create -f ~/udf/uc-files/uc2-egress/lab/snatpool.yaml 
```  

<details markdown=1>
<summary>The snatpool.yaml file contents</summary>  

```yaml
apiVersion: "k8s.f5net.com/v1"
kind: F5SPKSnatpool
metadata:
  name: "pink-snat"
spec:
  name: "pink-snat"
  addressList:
    - - 192.168.10.221
      - 2001::192:168:10:221
```  

</details>

<details markdown=1>
<summary>F5SPKSnatpool `spec` section of snatpool.yaml:</summary>  


| **Field**        | **Description**                                                                                       | **Example Value**           |
|-------------------|-------------------------------------------------------------------------------------------------------|-----------------------------|
| `name`           | Defines the name of the SNAT pool within the F5 BIG-IP system.                                        | `pink-snat`                  |
| `addressList`    | Lists the SNAT pool addresses (IP addresses) that can be used.                                        |                             |
| `- IPv4 Address` | Specifies an IPv4 address as part of the SNAT pool.                                                   | `192.168.10.221`               |
| `- IPv6 Address` | Specifies an IPv6 address as part of the SNAT pool.                                                   | `2001::192:168:10:221`         |

</details>

**NOTE:** Make note we just changed our **external** subnet. We will reference this again later.

---  

&nbsp;
&nbsp;

### 3.3 Deploy Egress

Now, we will create an [F5SPKEgress](https://clouddocs.f5.com/bigip-next-for-kubernetes/2.0.0-GA/spk-egress-crd.html). 
The F5SPKEgress Custom Resource (CR) enables egress connectivity for internal Pods requiring access
to external networks. The VXLAN information is also configured in this CR. The F5SPKEgress
definition will use Source Network Address Translation (SNAT) referencing the pool named
`pink-snat`, configured in the previous step.

Use the existing `egress.yaml` to create the F5SPKEgress object:  

```bash
kubectl create -f ~/udf/uc-files/uc2-egress/lab/egress.yaml
```

<details markdown=1>
<summary>egress.yaml file contents:</summary>  

```bash
apiVersion: k8s.f5net.com/v3
kind: F5SPKEgress
metadata:
  name: pink-egress
spec:
  dualStackEnabled: true
  snatType: SRC_TRANS_SNATPOOL
  egressSnatpool: pink-snat
  pseudoCNIConfig:
    namespaces:
      - pink
    # Routing default pod interface eth0.
    # Assumes pod does not have additional interfaces configured.
    appPodInterface: eth0
    vxlan:
      create: true
      tmmInterfaceName: "inside"
      key: 100
```
</details>

<details markdown=1>
<summary>Details of the `spec` section in egress.yaml:</summary>  

| **Field**             | **Description**                                                                                     | **Example Value**       |
|------------------------|-----------------------------------------------------------------------------------------------------|-------------------------|
| `dualStackEnabled`     | Indicates whether dual-stack networking (support for both IPv4 and IPv6) is enabled.                | `true`                 |
| `snatType`             | Specifies the SNAT type being used.                                                                | `SRC_TRANS_SNATPOOL`   |
| `egressSnatpool`       | Name of the SNAT pool used for egress traffic.                                                     | `pink-snat`             |
| `pseudoCNIConfig`      | Configuration for pseudo-CNI (Container Network Interface).                                         | N/A                    |
| `pseudoCNIConfig.namespaces` | List of namespaces part of this configuration.                                                   | `pink`                  |
| `pseudoCNIConfig.appPodInterface` | The default pod interface used for routing (assumed to be eth0 unless additional interfaces exist). | `eth0`                 |
| `pseudoCNIConfig.vxlan.create`     | Determines if a VXLAN tunnel be created.                                                 | `true`                  |
| `pseudoCNIConfig.vxlan.tmmInterfaceName`     | Specifies the TMM VLAN interface on which the VXLAN is to be created.          | `inside`              |
| `pseudoCNIConfig.vxlan.key`     | Specifies the Virtual Network Identifier (VNI) to be used for the VXLAN tunnel.             | `100`                   |

</details>  

#### **Functionality and Usage:**
This definition is designed to:
1. Enable egress traffic.  
2. Facilitate communication between Kubernetes workers and DPU nodes using an overlay network decided by BNK if not defined.  
3. Associate specific tmm interface (`inside`) with the VXLAN configuration.  
4. Provide overlay connectivity for both IPv4 and IPv6 via self-IPs and peer endpoints.  
5. Maintain segmentation consistency with VNI `100`.

Example of a VXLAN UDP packet encapsulating a TCP packet with an HTTP request in it

![Titan Egress UDP VxLAN packet](../../images/uc2/VXLAN-demo-UDF-packet.png)

### 3.3.1 Use tmctl to see Listener names in TMM:     

```
kubectl exec daemonset/f5-tmm -c debug -- tmctl -d blade virtual_server_stat -s name
```  


<details markdown=1>
<summary>TMM virtual server <b>BEFORE</b> vxlan is configured</summary>

```bash
ubuntu@superjump:~$ kubectl exec daemonset/f5-tmm -c debug -- tmctl -d blade virtual_server_stat -s name
name                           
-------------------------------
```

</details>

<details markdown=1>
<summary>TMM virtual server <b>AFTER</b> vxlan is configured</summary>

```bash
ubuntu@superjump:~$ kubectl exec daemonset/f5-tmm -c debug -- tmctl -d blade virtual_server_stat -s name
name                           
-------------------------------
default-pink-egress-egress-ipv6
default-pink-egress-egress-ipv4
```

</details>


### 3.3.2 Get TMM network config:    

```  
kubectl exec daemonsets/f5-tmm -c debug -- ip -br a
```  

<details markdown=1>
<summary>TMM network config <b>BEFORE</b> vxlan is configured</summary>

```bash
ubuntu@superjump:~$ kubectl exec daemonsets/f5-tmm -c debug -- ip -br a
lo               UNKNOWN        127.0.0.1/8 ::1/128 
xeth0@if14       UP             
net1@if3         UP             
net2@if4         UP             
tmm              UP             169.254.0.253/24 fc00:f5::1/64 fe80::201:23ff:fe45:6700/64 fe80::298:76ff:fe54:3210/64 
eth0             UNKNOWN        10.233.92.147/32 fe80::1cad:94ff:fecf:fb05/64 fe80::7419:2cff:fe99:6f8/64 
outside          UNKNOWN        192.168.10.201/24 2001::10:1:10:201/112 fe80::dc24:9cff:fea4:807d/64 fe80::f810:71ff:fe9d:c536/64 
inside           UNKNOWN        10.1.20.201/24 2001::10:1:20:201/112 fe80::b46c:88ff:fe24:5a18/64 fe80::84fa:53ff:fe0a:88d3/64 
```

</details>

<details markdown=1>
<summary>TMM network config <b>AFTER</b> vxlan is configured</summary>  

```bash
ubuntu@superjump:~$ kubectl exec -it daemonset/f5-tmm -c debug -- ip -br a
lo               UNKNOWN        127.0.0.1/8 ::1/128 
xeth0@if17       UP             
net1@if3         UP             
net2@if4         UP             
tmm              UP             169.254.0.253/24 fc00:f5::1/64 fe80::201:23ff:fe45:6700/64 fe80::298:76ff:fe54:3210/64 
eth0             UNKNOWN        10.233.92.190/32 fe80::70a0:31ff:fead:f02c/64 fe80::7c9a:d8ff:fe65:462e/64 
outside          UNKNOWN        192.168.10.201/24 2001::10:1:10:201/112 fe80::1b:5bff:fec6:5041/64 fe80::9c90:1fff:fe48:664a/64 
inside           UNKNOWN        10.1.20.201/24 2001::10:1:20:201/112 fe80::7401:aeff:fe01:fa14/64 fe80::9037:8ff:fe61:3e88/64 
vxlan100         UNKNOWN        10.1.0.1/17 fd00::1:1/113 fe80::2cf5:aff:fe01:1/64 fe80::28ad:59ff:fe0c:49cf/64 
```

</details>


### 3.3.3 See application node (k8s-worker2) network information:
On **k8s-worker2** host in **UDF**:
```  
ip -br a
```  

<details markdown=1>
<summary>The k8s-worker2 node network <b>BEFORE</b> vxlan is configured</summary>  

```bash
ubuntu@k8s-worker2:~$ ip -br a
lo               UNKNOWN        127.0.0.1/8 ::1/128 
ens5             UP             10.1.1.7/24 metric 100 fe80::5054:ff:fedb:1e4d/64 
ens6             UP             10.1.10.7/24 fe80::5054:ff:fe8e:ad45/64 
ens7             UP             10.1.20.7/24 fe80::5054:ff:fe97:eb0b/64 
ens8             DOWN           
nodelocaldns     DOWN           169.254.25.10/32 
vxlan.calico     UNKNOWN        10.233.118.128/32 fe80::6480:85ff:fedf:2b56/64 
calibdb4810a695@if2 UP             fe80::ecee:eeff:feee:eeee/64 
calicb858d127a9@if2 UP             fe80::ecee:eeff:feee:eeee/64 
cali46d059639c1@if2 UP             fe80::ecee:eeff:feee:eeee/64 
cali73e6a84ed67@if2 UP             fe80::ecee:eeff:feee:eeee/64 
calie812bfb48a4@if2 UP             fe80::ecee:eeff:feee:eeee/64 
calic4f55885671@if2 UP             fe80::ecee:eeff:feee:eeee/64 
cali193ac0da394@if2 UP             fe80::ecee:eeff:feee:eeee/64 
calid5da565c874@if2 UP             fe80::ecee:eeff:feee:eeee/64 
calibb3aa23c18f@if2 UP             fe80::ecee:eeff:feee:eeee/64 
calib0d5d063ef0@if2 UP             fe80::ecee:eeff:feee:eeee/64 
cali172f88fd0be@if2 UP             fe80::ecee:eeff:feee:eeee/64 
```
</details>

<details markdown=1>
<summary>The k8s-worker2 node network <b>AFTER</b> vxlan</summary>  

```bash
ubuntu@k8s-worker2:~$ ip -br a
lo               UNKNOWN        127.0.0.1/8 ::1/128 
ens5             UP             10.1.1.7/24 metric 100 fe80::5054:ff:fedb:1e4d/64 
ens6             UP             10.1.10.7/24 fe80::5054:ff:fe8e:ad45/64 
ens7             UP             10.1.20.7/24 fe80::5054:ff:fe97:eb0b/64 
ens8             DOWN           
nodelocaldns     DOWN           169.254.25.10/32 
vxlan.calico     UNKNOWN        10.233.118.128/32 fe80::6480:85ff:fedf:2b56/64 
calibdb4810a695@if2 UP             fe80::ecee:eeff:feee:eeee/64 
calicb858d127a9@if2 UP             fe80::ecee:eeff:feee:eeee/64 
calid1320120881@if2 UP             fe80::ecee:eeff:feee:eeee/64 
calidac9e135ece@if2 UP             fe80::ecee:eeff:feee:eeee/64 
cali9574c3644ca@if2 UP             fe80::ecee:eeff:feee:eeee/64 
calica6352264a8@if2 UP             fe80::ecee:eeff:feee:eeee/64 
cali46d059639c1@if2 UP             fe80::ecee:eeff:feee:eeee/64 
cali4a7a079b20b@if2 UP             fe80::ecee:eeff:feee:eeee/64 
califd455812152@if2 UP             fe80::ecee:eeff:feee:eeee/64 
cali172f88fd0be@if2 UP             fe80::ecee:eeff:feee:eeee/64 
calib0d5d063ef0@if2 UP             fe80::ecee:eeff:feee:eeee/64 
vxlan100         UNKNOWN        10.1.64.0/32 fd00::1:4000/128 fe80::2f5:aff:fe01:4000/64 
```

</details>

---  

&nbsp;
&nbsp;


### 3.4 Deploy application to pink namespace
Now that we have egress configured, when we spin up the pink application pod, new ip route rules will be set on the application node (k8s-worker2) for each application pod in the pink namespace to direct egress traffic to be handled by tmm on the DPU node.

#### 3.4.1 Check IP route rules on application worker node **Before** deploying the application 
Let's look at the `ip rule show` command run on the application worker node before we create the application. 

1. On UDF host **k8s-worker2** open a WEBSHELL or SSH and run the command:

```
ip rule show
```

<details markdown=1>
<summary>Example: k8s-worker2 (application) node `ip rule show` **before** application</summary>  

```bash
ubuntu@k8s-worker2:~$ ip rule show
0:	from all lookup local
32254:	from all to 10.233.64.0/18 lookup main
32254:	from all to 10.233.0.0/18 lookup main
32254:	from all to 10.1.0.0/16 lookup main
32254:	from 10.233.64.0/18 to 10.233.64.0/18 lookup main
32766:	from all lookup main
32767:	from all lookup default
```

**IMPORTANT:** Notice the third `32254` entry which shows a large /16 network. The CSRC daemonset
tries to also exclude the mgmt node traffic from being processed by **f5-tmm**. It is unable to
find the netmask, so it will always use `/16`. Our node mgmt network is `10.1.1.0/24`. And since it
can not find the netmask, it uses `10.1.0.0/16` as an entry. This became a problem if your
**outside** SelfIP falls under the 10.1.0.0/16 entry. That was the case for us in this lab and
that is the reason why we had to use a completely different network.

</details>  


#### 3.4.2 Deploy the Nginx application  
We will deploy the pink-app.yaml. This contains an Nginx deployment, Service, and config map related to the deployment. It is deployed to the `pink` namespace. Pods created in this namespace will trigger routing rule updates on k8s-worker2 that will route traffic to a tmm pod running on a DPU node. 

```
kubectl create -f ~/udf/uc-files/uc2-egress/lab/pink-app.yaml 
```

<details markdown=1>
<summary>pink-app.yaml file contents</summary>

```
apiVersion: apps/v1
kind: Deployment
metadata:
  name: nginx-deployment
  namespace: pink
  labels:
    app: nginx-tcp
spec:
  replicas: 1
  selector:
    matchLabels:
      app: nginx-tcp
  template:
    metadata:
      labels:
        app: nginx-tcp
    spec:
      nodeSelector:
        kubernetes.io/hostname: k8s-worker2
      containers:
      - name: nginx-tcp
        image: nginx:latest
        ports:
        - containerPort: 80
        imagePullPolicy: IfNotPresent
        volumeMounts:
        - name: html-config-volume
          mountPath: /usr/share/nginx/html/index.html
          subPath: index.html
      - name: netshoot
        image: nicolaka/netshoot:latest
        command: [ "sleep", "infinity" ] # Keeps the container running
        imagePullPolicy: IfNotPresent
        # Optional: Add resources or limits if needed
      volumes:
      - name: html-config-volume
        configMap:
          name: pink-app-config
---
apiVersion: v1
kind: Service
metadata:
  name: nginx-app-svc
  namespace: pink
spec:
  ports:
  - port: 80
    targetPort: 80
  selector:
    app: nginx-tcp
---
apiVersion: v1
kind: ConfigMap
metadata:
  name: pink-app-config
  namespace: pink
data:
  index.html: |
    <!DOCTYPE html>
    <html>
    <head>
        <title>Red App</title>
    </head>
    <body>
        <h1>This is the pink app!</h1>
    </body>
    </html>
```

</details>


#### 3.4.3 Check IP routing rules on k8s-worker2 after application deploy    
On UDF host **k8s-worker2**, run `ip rule show` to see the updated ip route rules after the deployment.

```
ip rule show
```   

<details markdown=1>
<summary>Example `ip rule show` on k8s-worker2 **after** application and service deploy:</summary>

```bash
ubuntu@k8s-worker2:~$ ip rule show
0:	from all lookup local
32254:	from all to 10.233.64.0/18 lookup main
32254:	from all to 10.233.0.0/18 lookup main
32254:	from all to 10.1.0.0/16 lookup main
32254:	from 10.233.64.0/18 to 10.233.64.0/18 lookup main
32276:	from 10.233.118.172 lookup default_default-pink-egress_vxlan100_ipv4_276
32766:	from all lookup main
32767:	from all lookup default
```

**Notice the new entry `32276:	from 10.233.118.172 lookup default_default-pink-egress_vxlan100_ipv4_276`.** 

Remember when I mentioned the different network on the **outside** interface? Can you
explain why we used a 192.168.10.0/24 network instead of 10.1.10.0/24?

<details markdown=1>
<summary>Answer</summary>

In the ingress lab, the outside networks were defined as:  
- 10.1.10.0/24 on outside

Now, let's take a look at the two ip rules shown below. Let's say the external server's IP is **10.1.10.8**.
And the selfip from the **outside** vlan is configured such that **f5-tmm** can reach that external server.

If we tried to `curl` using 10.1.10.8, the host would try to route this traffic according to the
**main** route table because 10.1.10.8 matches the 10.1.0.0/16 rule (first one listed below because
it has higher priority). But we want it to route according to the second line, not the first one!
The second one will route traffic to **f5-tmm** through the **vxlan100** interface.

```
32254:	from all to 10.1.0.0/16 lookup main
32276:	from 10.233.118.172 lookup default_default-pink-egress_vxlan100_ipv4_276
```

For us to properly route egress traffic through f5-tmm, we must use IPs that fall
outside the 10.1.0.0/16 network. So, we choose to use 192.168.10.0/24.

</details>


We can look deeper into the new table:  

```bash
ubuntu@k8s-worker2:~$ cat /etc/iproute2/rt_tables
#
# reserved values
#
255	local
254	main
253	default
0	unspec
#
# local
#
#1	inr.ruhep
276	default_default-pink-egress_vxlan100_ipv4_276
277	default_default-pink-egress_vxlan100_ipv6_277
```

Now you can also look at ip route tables for the new rule.

```bash
ubuntu@k8s-worker2:~$ ip route show table default_default-pink-egress_vxlan100_ipv4_276
default via 10.1.0.1 dev vxlan100 metric 1234 
10.1.0.1 via 10.1.0.1 dev vxlan100 
```

End ip rules example  

</details>

---  

&nbsp;
&nbsp;

## 3.5 Test egress from the pink application container

## Flow of an Egress packet through TMM

<img src="../../images/uc2/egress-DEMO-Egress VXLAN view tmm.png" alt="VXLAN view from TMM" width="1000" height="800">  

Here is an egress traffic example of the first two parts of a TCP Three-way handshake traversing TMM via the VXLAN tunnel. Notice the TCP SYN packet that originated from a host inside the cluster is encapsulated in a UDP packet by the worker node. The UDP packet is sent to the TMM self-IP 10.1.20.201. TMM strips off the outer UDP and sends the TCP packet contained within to its destination address. Then, we see the reverse as the external web server responds with an SYN, ACK. The TCP packet arrives at the external interface of TMM. TMM encapsulates the TCP SYN/ACK into the payload of a UDP packet and sends the UDP packet to the ens7 interface of the worker node. The worker node unwraps the UDP-encapsulated TCP packet and processes it.  


### 3.5.1 Log into the Nginx container in the `pink` namespace and make an HTTP request to a host outside of the cluster:

1. On Super Jumphost:

    ```bash
    kubectl -n pink exec -it deployments/nginx-deployment -c nginx-tcp -- bash
    ```

1. Once inside the Nginx container, make an HTTP request to a server outside of the cluster, residing in the "external" subnet (10.1.10.0/24):

    ```bash
    curl 192.168.10.8
    ```

### 3.5.2 Tcpdumps and stuff on TMM
To look for this traffic on tmm exec into the tmm debug container and tcpdump on 0.0:

1. On Super Jumphost:
    ```bash
    kubectl exec -it  daemonsets/f5-tmm -c debug -- bash
    ```

1. Look at the IP info for the f5-tmm container:
    ```bash
    ip -br a
    ```  

1. Start capture to see all traffic port 80:
    ```bash
    tcpdump -s0 -ni 0.0 port 80
    ```

The above gives a lot of traffic.  

Here are three VLAN-only captures:  

#### 3.5.2.1 Capture on `vxlan100`

Run the following below in f5-tmm to capture traffic on the `vxlan100` interface.

```
tcpdump -s0 -qni vxlan100 port 80 
```

<details markdown=1>
<summary>Example output of tcpdump on the `vxlan100` interface</summary>  

```
/tcpdump -s0 -qni vxlan100 port 80 
tcpdump: verbose output suppressed, use -v[v]... for full protocol decode
listening on vxlan100, link-type EN10MB (Ethernet), snapshot length 65535 bytes
08:10:15.636018 IP 10.1.64.0.40742 > 192.168.10.8.80: tcp 0 in slot1/tmm0 lis= port=10.1.20.7 trunk=
08:10:15.638136 IP 192.168.10.8.80 > 10.1.64.0.40742: tcp 0 out slot1/tmm0 lis=default-pink-egress-egress-ipv4 port=10.1.20.7 trunk=
08:10:15.640355 IP 10.1.64.0.40742 > 192.168.10.8.80: tcp 0 in slot1/tmm0 lis=default-pink-egress-egress-ipv4 port=10.1.20.7 trunk=
08:10:15.640390 IP 10.1.64.0.40742 > 192.168.10.8.80: tcp 76 in slot1/tmm0 lis=default-pink-egress-egress-ipv4 port=10.1.20.7 trunk=
08:10:15.642485 IP 192.168.10.8.80 > 10.1.64.0.40742: tcp 0 out slot1/tmm0 lis=default-pink-egress-egress-ipv4 port=10.1.20.7 trunk=
08:10:15.642523 IP 192.168.10.8.80 > 10.1.64.0.40742: tcp 252 out slot1/tmm0 lis=default-pink-egress-egress-ipv4 port=10.1.20.7 trunk=
08:10:15.644542 IP 10.1.64.0.40742 > 192.168.10.8.80: tcp 0 in slot1/tmm0 lis=default-pink-egress-egress-ipv4 port=10.1.20.7 trunk=
08:10:15.644579 IP 10.1.64.0.40742 > 192.168.10.8.80: tcp 0 in slot1/tmm0 lis=default-pink-egress-egress-ipv4 port=10.1.20.7 trunk=
08:10:15.646732 IP 192.168.10.8.80 > 10.1.64.0.40742: tcp 0 out slot1/tmm0 lis=default-pink-egress-egress-ipv4 port=10.1.20.7 trunk=
08:10:15.648787 IP 10.1.64.0.40742 > 192.168.10.8.80: tcp 0 in slot1/tmm0 lis=default-pink-egress-egress-ipv4 port=10.1.20.7 trunk=
```
</details>



#### 3.5.2.2 Capture on `internal` VLAN

```
tcpdump -s0 -qni inside
```
*Note:* Here, I removed the port 80 filters from capture so we would see the UDP port 4789 packets



<details markdown=1>
<summary>Example output of tcpdump on the `internal` interface</summary>  

```
/tcpdump -s0 -qni inside
tcpdump: verbose output suppressed, use -v[v]... for full protocol decode
listening on inside, link-type EN10MB (Ethernet), snapshot length 65535 bytes
08:10:47.598521 IP 10.1.20.7.46090 > 10.1.20.201.4789: UDP, length 82 in slot1/tmm0 lis= port=1.2 trunk=
08:10:47.600765 IP 10.1.20.201.23344 > 10.1.20.7.4789: UDP, length 82 out slot1/tmm0 lis=_wcard_tunnel_vxlan100 port=1.2 trunk=
08:10:47.602884 IP 10.1.20.7.46090 > 10.1.20.201.4789: UDP, length 74 in slot1/tmm0 lis=_wcard_tunnel_vxlan100 port=1.2 trunk=
08:10:47.602920 IP 10.1.20.7.46090 > 10.1.20.201.4789: UDP, length 150 in slot1/tmm0 lis=_wcard_tunnel_vxlan100 port=1.2 trunk=
08:10:47.604937 IP 10.1.20.201.23344 > 10.1.20.7.4789: UDP, length 74 out slot1/tmm0 lis=_wcard_tunnel_vxlan100 port=1.2 trunk=
08:10:47.604973 IP 10.1.20.201.23344 > 10.1.20.7.4789: UDP, length 326 out slot1/tmm0 lis=_wcard_tunnel_vxlan100 port=1.2 trunk=
08:10:47.607124 IP 10.1.20.7.46090 > 10.1.20.201.4789: UDP, length 74 in slot1/tmm0 lis=_wcard_tunnel_vxlan100 port=1.2 trunk=
08:10:47.607160 IP 10.1.20.7.46090 > 10.1.20.201.4789: UDP, length 74 in slot1/tmm0 lis=_wcard_tunnel_vxlan100 port=1.2 trunk=
08:10:47.609135 IP 10.1.20.201.23344 > 10.1.20.7.4789: UDP, length 74 out slot1/tmm0 lis=_wcard_tunnel_vxlan100 port=1.2 trunk=
08:10:47.611416 IP 10.1.20.7.46090 > 10.1.20.201.4789: UDP, length 74 in slot1/tmm0 lis=_wcard_tunnel_vxlan100 port=1.2 trunk=
```

</details>


#### 3.5.2.1 Capture on `outside` VLAN  

```
tcpdump -s0 -qni outside port 80 
```

<details markdown=1>
<summary>Example output of tcpdump on the `outside` interface</summary>  

```
/tcpdump -s0 -qni outside port 80 
tcpdump: verbose output suppressed, use -v[v]... for full protocol decode
listening on outside, link-type EN10MB (Ethernet), snapshot length 65535 bytes
08:11:30.969269 IP 192.168.10.221.59580 > 192.168.10.8.80: tcp 0 out slot1/tmm0 lis=default-pink-egress-egress-ipv4 port=1.1 trunk=
08:11:30.971260 IP 192.168.10.8.80 > 192.168.10.221.59580: tcp 0 in slot1/tmm0 lis=default-pink-egress-egress-ipv4 port=1.1 trunk=
08:11:30.973372 IP 192.168.10.221.59580 > 192.168.10.8.80: tcp 0 out slot1/tmm0 lis=default-pink-egress-egress-ipv4 port=1.1 trunk=
08:11:30.973407 IP 192.168.10.221.59580 > 192.168.10.8.80: tcp 76 out slot1/tmm0 lis=default-pink-egress-egress-ipv4 port=1.1 trunk=
08:11:30.973407 IP 192.168.10.221.59580 > 192.168.10.8.80: tcp 76 out slot1/tmm0 lis=default-pink-egress-egress-ipv4 port=1.1 trunk=
08:11:30.975506 IP 192.168.10.8.80 > 192.168.10.221.59580: tcp 0 in slot1/tmm0 lis=default-pink-egress-egress-ipv4 port=1.1 trunk=
08:11:30.975538 IP 192.168.10.8.80 > 192.168.10.221.59580: tcp 252 in slot1/tmm0 lis=default-pink-egress-egress-ipv4 port=1.1 trunk=
08:11:30.977711 IP 192.168.10.221.59580 > 192.168.10.8.80: tcp 0 out slot1/tmm0 lis=default-pink-egress-egress-ipv4 port=1.1 trunk=
08:11:30.977745 IP 192.168.10.221.59580 > 192.168.10.8.80: tcp 0 out slot1/tmm0 lis=default-pink-egress-egress-ipv4 port=1.1 trunk=
08:11:30.979888 IP 192.168.10.8.80 > 192.168.10.221.59580: tcp 0 in slot1/tmm0 lis=default-pink-egress-egress-ipv4 port=1.1 trunk=
08:11:30.982030 IP 192.168.10.221.59580 > 192.168.10.8.80: tcp 0 out slot1/tmm0 lis=default-pink-egress-egress-ipv4 port=1.1 trunk=
```
</details>

---

&nbsp;
&nbsp;

### 3.5.3 Scale the application and view changes to the ip route rules on the application node

1. Log into **k8s-worker2** and view the current ip route rules:
On **k8s-worker2**:
```bash
ip rule
```

1. Scale pink application to 5 pods:
On Super Jumphost:
```bash
kubectl -n pink scale deployment nginx-deployment --replicas 6
```

1. View the updated ip route rules:
On k8s-worker2:
```
ip rule
```

You should see a new entry for each new pod IP in the pin namespace. 

1. Scale back to on pod and see ip rule removed:
On Super Jumphost:
```
kubectl -n pink scale deployment nginx-deployment --replicas 1
```
 
1. View the updated ip route rules:
On k8s-worker2:
```
ip rule
```

You should see that rules are cleaned up as the pod and IP address go out of use. 

##### End of interactive Lab
---

#### Optional Netshoot container in application deployment 
<details markdown=1>
<summary>netshoot container in the nginx pod for troubleshooting or more tools</summary>  

In my app Nginx pod, I also have a [netshoot](https://github.com/nicolaka/netshoot) container with tools unavailable on the Nginx container in the pod. We can use this to troubleshoot or explore further with the tools available on it, like tcpdump, ping, etc...


To exec into the netshoot container of the pod, specify it in the -c of the exec command:  

```bash
 kubectl -n pink exec -it deployments/nginx-deployment -c netshoot -- bash
```

Here is a traceroute showing the egress path:
```bash
nginx-deployment-b8fd74b9b-9dtrg:~# traceroute 192.168.10.8
traceroute to 192.168.10.8 (192.168.10.8), 30 hops max, 46 byte packets
 1  10-1-1-7.f5-csrc-grpc-svc.f5-utils.svc.cluster.local (10.1.1.7)  0.008 ms  0.007 ms  0.006 ms
 2  10.1.0.1 (10.1.0.1)  3.689 ms  2.377 ms  1.761 ms
 3  192.168.10.8 (192.168.10.8)  20.289 ms  2.821 ms  2.630 ms
 ```

 - 10.1.1.7 is ens5 on worker2 node ip 
 - 10.1.0.1 is the pink interface on the f5-tmm container
 - 192.168.10.8 is the web server outside of the cluster

</details>

#### End of Titan Egress Interactive Lab

### Appenix:
#### File reference:
- [egress.yaml](../../uc-files/uc2-egress/lab/egress.yaml)
- [pink-app.yaml](../../uc-files/uc2-egress/lab/pink-app.yaml)
- [snatpool.yaml](../../uc-files/uc2-egress/lab/snatpool.yaml)
- [network-attachments.yaml](../../uc-files/uc2-egress/lab/prep/network-attachments.yaml)
- [vlan.yaml](../../uc-files/uc2-egress/lab/prep/vlan.yaml)
- [pre-setup.sh](../../uc-files/uc2-egress/lab/prep/pre-setup.sh)
- [cleanup-uc2-lab.sh](../../uc-files/uc2-egress/lab/prep/cleanup-uc2-lab.sh)
- [big-clean.sh](../../uc-files/snippets/big-clean.sh)

#### BNK on Nvidia BlueField-3 DPU Documentation   
  - https://clouddocs.f5.com/bigip-next-for-kubernetes/2.0.0-GA/  


#### Site Navigation. 
Previous: [Egress Overview](../README.md)  
Top Page: [BIG-IP NEXT for Kubernetes, V2.0.0 UDF Lab Introduction-Overview](../../README.md)  
