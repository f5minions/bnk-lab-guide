# Titan Ingress Demo

## Table of Contents

1. [Introduction](#1-introduction)
   - [High-Level Architecture](#high-level-architecture)

2. [Main Configuration Kubernetes Objects](#2-main-configuration-kubernetes-objects)
   - [2.1 What We Will Do](#21-what-we-will-do)

3. [Demo Steps](#3-demo-steps)
   - [3.1 Log into UDF Host Super Jumphost](#31-log-into-udf-host-super-jumphost)
     - [Local client auth SSH pub key UDF hosts ](#setup-instructions)
     - [If Accessing with WebShell](#if-accessing-with-webshell)
     - [Navigate to Demo YAML Files](#navigate-to-demo-yaml-files)
   - [3.2 Create Network-Attachments](#32-create-network-attachments)
   - [3.3 Deploy BNK](#33-deploy-bnk)
   - [3.6 Create VLANs](#36-create-vlans)
 
4. [Setup and Test Ingress](#setup-and-test-ingress)
   - [4.1 Deploy App in "red" Namespace](#41-deploy-app-in-red-namespace)
   - [4.2 Create Gateway to Listen for 10.1.10.100:80](#42-create-gateway-to-listen-for-1011010080)
   - [4.3 Test with Client](#43-test-with-client1-101108-to-1011010080)
5. [Appendix](#appendix)
    a. [YAML file reference](#a-reference-to-yaml-files-used-in-use-case1)

## 1. Introduction

In this document, we demonstrate how to configure **Big-IP for Kubernetes 2.0 (BNK2)** to handle ingress traffic. Here, the **Big-IP for Kubernetes 2.0 (BNK2)** will be configured to behave as a reverse proxy, load-balancing traffic from external clients to services within the Kubernetes cluster.

BNK in CloudDocs(*Recommended*): [BNK on Nvidia BlueField-3 DPU Documentation](https://clouddocs.f5.com/bigip-next-for-kubernetes/2.0.0-GA/)  
    - **Great docs!** CloudDocs is the best place to get official details about the Titan flavor of BNK.

### High-Level Architecture


![High Level Ingress](../../images/uc1/titan-ingress-high-level.png)

## 2. Main Configuration Kubernetes Objects

### 2.1 What We Will Do
The following components will be configured:
1. **NetworkAttachmentDefinition**: Attach **external** and **internal** networks to the **t5-tmm** pods.
1. **BNKGatewayClass**: Deploy BNK 2.0 through the F5 Lifecycle Operator (FLO).
4. **Application**: Deploy an app in the **red** namespace.
5. **Test Traffic**: Test external client-to-pod connectivity.



## 3. Demo Steps

### 3.1 Log into UDF Host Super Jumphost

#### Setup Instructions
1. Access the UDF Lab:
   [SDE UDF Titan lab-base](https://udf.f5.com/b/a3b09330-04c3-4799-9fb4-5dd7d6ee65a5)

2. Add your workstation's SSH public key to UDF if not already done:
   ```bash
   cat ~/.ssh/id_rsa.pub
   ```
   1. On UDF interface:
      - Click the user account icon (top-right corner).
      - Navigate to `Preferences > "+ CREATE SSH KEY"`.

3. SSH into the **Super Jumphost** using the UDF interface:

    *UDF -> <Running Deployment> Systems -> Super Jumphost -> Access (dropdown) -> SSH (47000)*

#### If Accessing with WebShell
If using WebShell, `su` into the "ubuntu" user:
```bash
su -l ubuntu
```

#### Navigate to Demo YAML Files
The YAML files for the demo are located in the path below:
```bash
cd /home/ubuntu/udf/uc-files/uc1-ingress/demo/
```

---
&nbsp;
&nbsp;


### 3.2 Create network-attachments

#### Add NetworkAttachmentDefinition

In Kubernetes, NetworkAttachmentDefinition is a Custom Resource Definition (CRD) that is used primarily in the Multus CNI (Container Network Interface) plugin framework to define and manage additional network configurations for pods. It allows containers to have multiple network interfaces, beyond the default network interface provided by Kubernetes.

In this demo we will attach two interfaces: **external** and **internal**.

Here is the configuration for the external:

```yaml
apiVersion: k8s.cni.cncf.io/v1
kind: NetworkAttachmentDefinition
metadata:
  name: external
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
```


Here is an explanation of the spec section above:

##### Details about the values in the NetworkAttachmentDefinition definition above

| **Field**              | **Description**                                                                                     |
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


#### What Does This Configuration Achieve?

1. **Type of Network**: Creates a secondary network for pods using the `macvlan` plugin on the `ens6` host NIC in bridge mode.
2. **Traffic Isolation**: Allows pods to communicate with each other over a virtual layer-2 bridge while sharing the physical NIC (`ens6`).
3. **No IPAM Config**: Since the `ipam` field is empty, the pods connected to this network will not
    automatically receive an IP address. And **f5-tmm** does not require a network to be setup.
4. **Logging**: Debug logs will be written to `/var/log/net-attach-external.log`, providing detailed insights into the network setup process.

---



### 3.2.1 **ACTION:**  Instantiate the network-attachments
In our definition file we define both a **external** and **internal** interface.

Use the file `network-attachments.yaml` to create networks to be used by pods.
```
kubectl create -f ~/udf/uc-files/uc1-ingress/demo/network-attachments.yaml
```
&nbsp;
&nbsp;



### 3.3 Deploy BNK

This YAML describes a Custom Resource (CR) for a Kubernetes cluster with the `BNKGatewayClass`
resource type. The resource is defined within the Kubernetes ecosystem under the `k8s.f5.com/v1`
API group and is used by FLO to deploy BNK.

Let’s look at the spec section of the YAML:

##### **General Structure**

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
  - external
  - internal

  # Features
  # CSRC Egress
  pseudoCNI:
    enabled: true
  # BGP: Disable
  dynamicRouting:
    enabled: false
  # Core dump files
  coreCollection:
    enabled: true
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

##### **What Does This YAML Configuration Achieve?**

| **Field**                                | **Details**                                                                                                    |
|------------------------------------------|----------------------------------------------------------------------------------------------------------------|
| **`manifestVersion`**                    | Specifies the BNK Version to use, also known as the manifest version. It has versions all containers when BNK is deployed. |
| **`containerPlatform`**                  | Specifies the platform where BNK is deployed on, in the case it is a generic k8s cluster.                                 |
| **`telemetry.loggingSubsystem.enabled`** | Enable/Disable the FluentBit Sidecar         |
| **`telemetry.metricSubsystem.enabled`**  | Enable/Disable Toda Stats in the f5-tmm pod         |
| **`certificate`**                        | Specifies the name of your ClusterIssuer from Cert Manager     |
| **`deploymentSize`**                     | Specifies the size of f5-tmm.<br>- Small uses 2 threads<br> - Medium uses 4 threads<br> - Large uses 8 threads<br> - Max uses 16 thread<br> * 1 thread requires about 1.5 GB Hugepages |
| **`image`**                              | Specifies the container image repository to use when deploying BNK |
| **`pseudoCNI.enabled`**                  | Enable/Disable the CSRC DaemonSet   |
| **`dynamicRouting.enabled`**             | Enable/Disable BGP  |
| **`coreCollection.enabled`**             | Enable/Disable collecting Core dumps from f5-tmm  |
| **`firewallACL.enabled`**                | Enable/Disable ACL firewall features  |
| **`advanced.DemoMode.enabled`**          | If enabled, f5-tmm will use minimal resources, which is single thread without HugePages and SR-IOV resources  |
| **`advanced.MaintenanceMode.enabled`**   | If disabled, allows modifying BNK resources such as Deployments, DaemonSet, Pods, etc. Otherwise you will not be able to change them.  |
| **`advanced.pseudoCNI.env`**             | You can add additional environment variables to CSRC. Setting `EXCLUDE_CIDR` with your k8s cluster's Pod and Service CIDR is recommended if you are using generic k8s<br> If you do not know your cluster CIDR, try finding it from `kubectl get cm kubeadm-config -n kube-system -o yaml`  |
| **`advanced.tmm.env`**                   | You can add additional environment variables to f5-tmm:<br>- "TMM_CALICO_ROUTER" : "default" <br>- "TMM_MAPRES_ADDL_VETHS_ON_DP" : "true" |

**NOTE:** We are adding the `TMM_MAPRES_ADDL_VETHS_ON_DP` variable to **f5-tmm** because this is a
VM specific environment.

Take a look at the [BNKGatewayClass CR](https://clouddocs.f5.com/bigip-next-for-kubernetes/2.0.0-GA/bnk-gatewayclass-parameters.html?highlight=bnkgatewayclass)
and the [Install BIG-IP Next for Kubernetes](https://clouddocs.f5.com/bigip-next-for-kubernetes/2.0.0-GA/bnk-install-bnk.html)
pages for additional details.

This YAML file creates an `BNKGatewayClass` custom resource which BNK will get deployed though FLO.
Ensure that:
- The `networkAttachment` names (`external`, `internal`) correspond to valid
NetworkAttachmentDefinitions in the cluster.

<details markdown=1>
<summary>Expand: Before deploying BNK, you should see the following in the `default` and `f5-utils` namespaces</summary>

```bash
ubuntu@superjump:~/udf/uc-files/udf-titan$ kubectl get pods
NAME                                         READY   STATUS     RESTARTS        AGE
f5-ipam-operator-78d9c9d664-zsmgg            1/1     Running    1 (3h48m ago)   8h
flo-f5-lifecycle-operator-5db565fc76-pnwsr   2/2     Running    0               8h

ubuntu@superjump:~/udf/uc-files/udf-titan$ kubectl -n f5-utils get pods
No resources found in f5-utils namespace.
```

</details>  

### 3.3.2 **ACTION** follow flo-f5-lifecycle-operator logs before BNKGatewayClass instantiation 
*Optional:* Open a new session on *Super Jumphost* and follow the FLO logs
```
kubectl logs deployments/flo-f5-lifecycle-operator -f
```  

&nbsp;

### 3.3.1 **ACTION:** Instantiate the BNKGatewayClass CRD  

Use the `bnk-gatewayclass.yaml` file:  

```
kubectl create -f ~/udf/uc-files/uc1-ingress/demo/bnk-gatewayclass.yaml
```

After waiting a few minutes you should see BNK is now installed.

```bash
ubuntu@superjump:~/udf/uc-files/udf-titan$ kubectl get pods
NAME                                         READY   STATUS     RESTARTS        AGE
f5-cne-controller-7d896cff88-tfqtm           3/3     Running    0               8h
f5-ipam-operator-78d9c9d664-zsmgg            1/1     Running    1 (3h48m ago)   8h
f5-node-labeler-w4ntg                        0/1     Init:0/1   0               8h
f5-tmm-5kw2g                                 2/2     Running    2 (3h48m ago)   8h
flo-f5-lifecycle-operator-5db565fc76-pnwsr   2/2     Running    0               8h

ubuntu@superjump:~/udf/uc-files/udf-titan$ kubectl -n f5-utils get pods
NAME                                READY   STATUS    RESTARTS        AGE
f5-coremond-l84f8                   1/1     Running   1 (3h48m ago)   8h
f5-coremond-p4rhs                   1/1     Running   1 (8h ago)      8h
f5-coremond-qvtgf                   1/1     Running   1 (3h48m ago)   8h
f5-crdconversion-7d6b7f5f64-8vc5l   1/1     Running   0               8h
f5-dssm-db-0                        2/2     Running   1 (3h23m ago)   3h48m
f5-dssm-db-1                        2/2     Running   3 (3h23m ago)   8h
f5-dssm-db-2                        0/2     Pending   0               3h22m
f5-dssm-sentinel-0                  2/2     Running   4 (3h27m ago)   8h
f5-dssm-sentinel-1                  2/2     Running   0               3h22m
f5-dssm-sentinel-2                  2/2     Running   2 (3h27m ago)   8h
f5-ipam-ctlr-6df47f8c4d-tz9wk       1/1     Running   1 (3h48m ago)   8h
f5-rabbit-67d6fc6f-kfvl2            1/1     Running   0               8h
f5-spk-cwc-59cf778696-9hcvc         2/2     Running   0               8h
f5-toda-fluentd-799ff854c4-zwhq5    1/1     Running   0               8h
```

**NOTE:** You may notice the **csrc** pod is missing. This is bug and we will work around this
during the egress use case.

**NOTE:** The **f5-node-labeler** DaemonSet is stuck in the `Init` state. This is okay because
this is running on a VM environment. BNK will remain functional throughout this lab.

**NOTE:** You may also notice some pods in the **f5-utils** namespace that are in the `Pending`
state. BNK is pushing our CPU resources on our cluster so some can not start. This one here is
related to **dssm** so it is okay for now in this lab.

---
&nbsp;
&nbsp;


### 3.6 Create vlans
*The F5SPKVLAN Custom Resource (CR) configures the Traffic Management Microkernel (TMM) network interface for direct connections to the phycical interfaces. In addtion it handles the settings: VLAN tags, Self IP addresses, Maximum Transmission Size (MTU), bonding, and packet hashing algorithms. This overview discusses the F5SPKVLAN CR. For the full list of CRs, refer to the [BIG-IP Next for Kubernetes CRs](https://clouddocs.f5.com/bigip-next-for-kubernetes/2.0.0-GA/bnk-configure-network.html).*

```yaml
apiVersion: "k8s.f5net.com/v1"
kind: F5SPKVlan
metadata:
  name: external
  namespace: default
spec:
  name: external
  interfaces:
    - "1.1"
  tag: 0
  selfip_v4s:
    - 10.1.10.201
  prefixlen_v4: 24
  selfip_v6s:
    - 2001::10:1:10:201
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
| **`interfaces`**   | A list of physical or logical interfaces.<br> Specifies `1.1`, the interface on the `tmm` pod.                                                                                                                                                                       |
| **`tag`**          | A `tag` value of `0`, which typically means the traffic is untagged.                                                                                                                                                                                                 |
| **`selfip_v4s`**   | A list of IPv4 self IP addresses assigned to the VLAN.<br> Example: `10.1.10.201`.                                                                                                                                                                                   |
| **`prefixlen_v4`** | The subnet prefix length for the IPv4 self IP.<br> Example: `24` (equivalent to a subnet mask of `255.255.255.0`).                                                                                                                                                    |
| **`selfip_v6s`**   | A list of IPv6 self IP addresses assigned to the VLAN.<br> Example: `2001::10:1:10:201`.                                                                                                                                                                             |
| **`prefixlen_v6`** | The subnet prefix length for the IPv6 self IP.<br> Example: `112`.                                                                                                                                                                                                    |
| **`auto_lasthop`** | Controls the Auto Last Hop feature of the BIG-IP system.<br> Set to `AUTO_LASTHOP_ENABLED`, ensuring the system automatically tracks the last hop (return traffic path).                                                                                               |

---

### Purpose of the **SPKVLAN** YAML
This YAML file in this example is configuring a VLAN named `external`, associating it with interface `1.1`, and configuring both IPv4 and IPv6 self-IP addresses with their respective subnet prefixes. The `tag: 0` configuration allows traffic to remain untagged. The F5 BIG-IP acts as a load balancer in a Kubernetes environment and requires proper VLAN and networking configuration to route traffic correctly.


#### 3.6.1 **ACTION:** Instantiate SPKVLAN
The yaml file contains definitions for both an **external** and **internal** network.
Create the vlan using the `vlan.yaml` file:
Note: Ths will fail if the **f5-tmm** pod is not ready. Try again after **f5-tmm** is fully **Ready**
<details markdown=1>
<summary>Expand: example error when f5-tmm pod not ready</summary>

```bash
ubuntu@superjump:~$ kubectl create -f ~/udf/uc-files/uc1-ingress/demo/vlan.yaml  

Error from server (InternalError): error when creating "/home/ubuntu/udf/uc-files/uc1-ingress/demo/vlan.yaml": Internal error occurred: failed calling webhook "f5validate.f5net.com": failed to call webhook: Post "https://f5-validation-svc.default.svc:3340/f5-validator?timeout=10s": dial tcp 10.233.52.31:3340: connect: connection refused
Error from server (InternalError): error when creating "/home/ubuntu/udf/uc-files/uc1-ingress/demo/vlan.yaml": Internal error occurred: failed calling webhook "f5validate.f5net.com": failed to call webhook: Post "https://f5-validation-svc.default.svc:3340/f5-validator?timeout=10s": dial tcp 10.233.52.31:3340: connect: connection refused
```
</details>


```bash
kubectl create -f ~/udf/uc-files/uc1-ingress/demo/vlan.yaml
```

### At this point you should see the "internal" and "external" interface on the tmm pod

You should see two additional interfaces associated to the IPs configured in `vlan.yaml`.

| IP          | interface name |
| ----------  | -------------- |
| 10.1.10.201 | external       |
| 10.1.20.201 | internal       |

<details markdown=1>
<summary>Expand: f5-tmm container network config <b>before</b> vlans installed</summary>

```bash
ubuntu@superjump:/$ kubectl exec daemonsets/f5-tmm -c debug -- ip -br a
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
ubuntu@superjump:$ kubectl exec daemonsets/f5-tmm -c debug -- ip -br a
lo               UNKNOWN        127.0.0.1/8 ::1/128
xeth0@if16       UP
net1@if3         UP
net2@if4         UP
tmm              UP             169.254.0.253/24 fc00:f5::1/64 fe80::201:23ff:fe45:6700/64 fe80::298:76ff:fe54:3210/64
eth0             UNKNOWN        10.233.92.169/32 fe80::8c89:38ff:fe4b:fa8e/64 fe80::5855:92ff:fec5:c689/64
external         UNKNOWN        10.1.10.201/24 2001::10:1:10:201/112 fe80::d7:c1ff:fef9:6fa5/64 fe80::d8da:d5ff:fe61:e7b1/64
internal         UNKNOWN        10.1.20.201/24 2001::10:1:20:201/112 fe80::c87f:feff:feb2:6658/64 fe80::d826:c6ff:fe6c:50f3/64
```
</details>

<details markdown=1>
<summary>Expand: Important: Did you Annotate the  worker nodes with the IPs of internal facing interfaces?</summary>
**No action needed for this lab. This is already taken care of in the UDF lab**

Annotate Internal-facing interfaces
You must add an annotation to the Host node to establish static routes that direct traffic to the TMM pod on the DPU. The IP’s CIDR range must match the internal network’s CIDR range.

Here is what we did for the UDF. We only are IPv4:
```
kubectl annotate node k8s-worker2 k8s.ovn.org/node-primary-ifaddr='{"ipv4":"10.1.20.7/24"}
```
See: [Annotate Internal-facing interfaces](https://clouddocs.f5.com/bigip-next-for-kubernetes/2.0.0-GA/bnk-configure-network.html#:~:text=the%20network%20successfully%3A-,Annotate%20Internal%2Dfacing%20interfaces,-%C2%B6)

</details>

---
&nbsp;
&nbsp;


## Setup and test ingress
We are going to deploy and application to the red app NS and expose it outside the K8s cluster.
We will configure a **GatewayClass**, **Gateway**, and **L4Route** to enable ingress from a client outside the cluster. A tmm listener will be automatically created to listen for connections on the "external" interface based on the Gateway and L4Route configuration.

The red app Deployment create pods that will have an nginx container and a [netshoot](https://github.com/nicolaka/netshoot) container with tools.


|Client1 -->|Listener --> |Pod IP in red NS|
|---|---|---|
|10.1.10.8|10.1.100:80|10.233.118.185|

### 4.1 Deploy app in red namespace

We will deploy an nginx web application in the red namespace and a port 80 service to make it available within the cluster.

At this point, there are no TMM Virtual Servers before the red app is deployed because we did not
create a **Gateway** and **L4Route**

<details markdown=1>
<summary>Expand: TMM Virtual Servers before creating listener for the red application</summary>

```bash
ubuntu@superjump:~$ kubectl exec daemonset/f5-tmm -c debug -- tmctl -d blade virtual_server_stat -s name
name
----
```

</details>

The details in this yaml are not explained since they are general kubernetes features.

```yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: nginx-deployment
  namespace: red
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
          name: red-app-config
---
apiVersion: v1
kind: Service
metadata:
  name: nginx-app-svc
  namespace: red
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
  name: red-app-config
  namespace: red
data:
  index.html: |
    <!DOCTYPE html>
    <html>
    <head>
        <title>Red App</title>
    </head>
    <body>
        <h1>This is the red app!</h1>
    </body>
    </html>
```

---





#### 4.1.1 **ACTION:** Create `red` namespace

```
kubectl create ns red
```


#### 4.1.2 **ACTION:** Instantiate the red application
Use the `red-app.yaml` to deploy the application into the **red** namespace.

```bash
kubectl create -f ~/udf/uc-files/uc1-ingress/demo/red-app.yaml
```

Now we have our application deployed, we still do not have Virtual Servers configured on TMM. Why?

<details markdown=1>
<summary>Expand: TMM Virtual Servers AFTER deploying the red application</summary>

```bash
ubuntu@superjump:~$ kubectl exec daemonset/f5-tmm -c debug -- tmctl -d blade virtual_server_stat  -s name
name
----
```

</details>

### 4.2 Create Gateway to listen for 10.1.10.100:80

Creating a **Gateway** and **L4Route** in the red namespace will trigger the creation of a Listener in the tmm configuration.

From Super Jumphost we can look to see that **f5-tmm** has no configured Listeners (Virtual Servers):

```bash
ubuntu@superjump:~$ kubectl exec daemonset/f5-tmm -c debug  -- tmctl -d blade virtual_server_stat -s name
name
----
```



##### red-app-gateway.yaml

```yaml
apiVersion: gateway.networking.k8s.io/v1
kind: GatewayClass
metadata:
  name: f5-gateway-class
spec:
  controllerName: "f5.com/default-f5-cne-controller"
  description: "F5 BIG-IP Kubernetes Gateway"
---
apiVersion: gateway.networking.k8s.io/v1
kind: Gateway
metadata:
  name: my-l4route-tcp-gateway
  namespace: red
spec:
  addresses:
  - type: "IPAddress"
    value: 10.1.10.100
  gatewayClassName: f5-gateway-class
  listeners:
  - name: nginx
    protocol: TCP
    port: 80
    allowedRoutes:
      kinds:
      - kind: L4Route
        group: gateway.k8s.f5net.com/v1
---
apiVersion: gateway.k8s.f5net.com/v1
kind: L4Route
metadata:
  name: l4-tcp-app
  namespace: red
spec:
  protocol: TCP
  parentRefs:
  - name: my-l4route-tcp-gateway
    sectionName: nginx
  rules:
  - backendRefs:
    - name: nginx-app-svc
      namespace: red
      port: 80
```

#### Components in Gateway YAML

| **Resource**      | **Property**                | **Description**                                                                 |
|--------------------|-----------------------------|---------------------------------------------------------------------------------|
| **GatewayClass**   | `name`                     | `f5-gateway-class`: The name of the GatewayClass resource.                     |
|                    | `namespace`                | `red`: The namespace (optional; GatewayClass is cluster-wide).                 |
|                    | `controllerName`           | `f5.com/default-f5-cne-controller`: Specifies the controller for this GatewayClass.|
|                    | `description`              | "F5 BIG-IP Kubernetes Gateway": Clarifies its role or purpose.                 |
| **Gateway**        | `name`                     | `my-l4route-tcp-gateway`: Name of the Gateway instance.                        |
|                    | `namespace`                | `red`: The namespace for the Gateway.                                          |
|                    | `addresses`                | `10.1.10.100`: IP address used for the gateway traffic endpoint.               |
|                    | `gatewayClassName`         | `f5-gateway-class`: Links the Gateway to the specified GatewayClass.           |
|                    | `listeners`                | Listens on `TCP`, port `80`, and allows route types of `L4Route`.              |
| **L4Route**        | `name`                     | `l4-tcp-app`: Name of the L4Route resource.                                    |
|                    | `namespace`                | `red`: The namespace for the L4Route.                                          |
|                    | `protocol`                 | `TCP`: Protocol used for the L4Route.                                          |
|                    | `parentRefs`               | Refers to `my-l4route-tcp-gateway` (specifically the `nginx` section).         |
|                    | `rules.backendRefs.name`   | Links traffic to `nginx-app-svc`.                                              |
|                    | `rules.backendRefs.port`   | Specifies the backend service's port as `80`.                                  |

<details markdown=1>
<summary>Expand: More red-app-gateway.yaml details</summary>

### Detailed Breakdown

#### 1. **GatewayClass**
```yaml
apiVersion: gateway.networking.k8s.io/v1
kind: GatewayClass
metadata:
  name: f5-gateway-class
spec:
  controllerName: "f5.com/default-f5-cne-controller"
  description: "F5 BIG-IP Kubernetes Gateway"
```
- **Purpose**: Defines the **GatewayClass**, which provides a templated abstraction for Gateways, linking them to a specific controller (here, the F5 BIG-IP Gateway Controller).
- **Fields**:
  - `name`: Unique name for the GatewayClass (`f5-gateway-class`).
  - `controllerName`: Declares the F5 controller managing this GatewayClass, here it is **f5-cne-controller** in the **default** namespace
  - `description`: A human-readable note about the GatewayClass.

#### 2. **Gateway**
```yaml
apiVersion: gateway.networking.k8s.io/v1
kind: Gateway
metadata:
  name: my-l4route-tcp-gateway
  namespace: red
spec:
  addresses:
  - type: "IPAddress"
    value: 10.1.10.100
  gatewayClassName: f5-gateway-class
  listeners:
  - name: nginx
    protocol: TCP
    port: 80
    allowedRoutes:
      kinds:
      - kind: L4Route
        group: gateway.k8s.f5net.com/v1
```
- **Purpose**: Represents a specific Gateway instance, which handles external traffic and routes it based on the given GatewayClass.
- **Fields**:
  - `name`: `my-l4route-tcp-gateway`: Identifies the Gateway.
  - `namespace`: `red`: Ensures the resource is in the appropriate namespace.
  - `addresses`: Assigns the external IP `10.1.10.100` for client connections.
  - `gatewayClassName`: Links the Gateway to the `f5-gateway-class`.
  - `listeners`: Listens for `TCP` traffic on port `80` with the name `nginx` and allows routing of `L4Route` objects.

#### 3. **L4Route**
```yaml
apiVersion: gateway.k8s.f5net.com/v1
kind: L4Route
metadata:
  name: l4-tcp-app
  namespace: red
spec:
  protocol: TCP
  parentRefs:
  - name: my-l4route-tcp-gateway
    sectionName: nginx
  rules:
  - backendRefs:
    - name: nginx-app-svc
      namespace: red
      port: 80
```
- **Purpose**: Defines **L4 routing rules** for handling TCP traffic and forwarding it to backend services.
- **Fields**:
  - `name`: `l4-tcp-app`: Name of the L4Route resource.
  - `namespace`: `red`: Operates within the `red` namespace.
  - `protocol`: `TCP`: Specifies the protocol as TCP.
  - `parentRefs`: References the Gateway `my-l4route-tcp-gateway` under the `nginx` listener.
  - `rules`:
    - `backendRefs`: Specifies the backend service (`nginx-app-svc`) in the `red` namespace and directs traffic to port `80`.

---

### Summary
This YAML defines a complete configuration for routing external TCP traffic to an internal Kubernetes service (`nginx-app-svc`) using the F5 BIG-IP as the gateway. The setup includes a `GatewayClass` for the F5 controller, a specific `Gateway` bound to an external IP and configured for TCP traffic on port 80, and a `L4Route` to match rules for forwarding traffic to the backend service. The resources are all scoped within the `red` namespace.
</details>




####  4.2.1 **ACTION:** Instantiate the red-app-gateway.yaml
```
kubectl create -f ~/udf/uc-files/uc1-ingress/demo/red-app-gateway.yaml
```

See that there is now a Virtual Server in the tmm config:
```
ubuntu@superjump:~$ kubectl exec daemonset/f5-tmm -c debug -- tmctl -d blade virtual_server_stat -s name
name
-----------------------------------------------
red-my-l4route-tcp-gateway-10.1.10.100-nginx-vs
```


### 4.3 Test with client1 10.1.10.8  to 10.1.10.100:80

1. Log into host **client1** in UDF
1. Make request to app

```bash
ubuntu@client1:~$ curl 10.1.10.100
<!DOCTYPE html>
<html>
<head>
    <title>Red App</title>
</head>
<body>
    <h1>This is the red app!</h1>
</body>
</html>
```

See tmm Virtual Server stats increment with tmctl run in debug utility container. You may need to
run the below command 1 or 2 more times for the stats to collect.

```bash
ubuntu@superjump:~$ kubectl exec daemonset/f5-tmm -c debug -- tmctl -d blade virtual_server_stat -s name,clientside.max_conns,clientside.tot_conns -w 160
name                                       clientside.max_conns clientside.tot_conns
------------------------------------------ -------------------- --------------------
red-gatewayapi-l4-tcp-app-0-virtual-server                    0                    0
```

Note: Above output is an example of no stats yet.

You can also `watch` if you prefer not to manually run the above command repeatly.

```bash
watch kubectl exec daemonset/f5-tmm -c debug -- tmctl -d blade virtual_server_stat -s name,clientside.max_conns,clientside.tot_conns -w 160
```

<details markdown=1>
<summary>Expand: See details of tcpdump ingress with client with client</summary>

## Test ingress with client outside of the cluster

Client1:  10.1.10.8  
Listener: 10.1.10.100:80  
external: 10.1.10.201 (tmm)  
internal: 10.1.20.201 (tmm)  
App pod:  10.233.118.xxx  


In the tmm debug container:
- a capture on the `external` will see client side of request
- a capture on `internal` will see server-side
- a capture on `0.0` will see both

### Capture on tmm handling traffic:

#### Exec into the f5-tmm debug container
On superjump host:
```bash
kubectl exec -it daemonset/f5-tmm -c debug -- bash
```

#### Start capture in tmm debug container:
```bash
tcpdump -s0 -ni 0.0 port 80
```

#### Make request on Client1 using webshell or ssh:

On UDF host **Client1**:
```bash
curl 10.1.10.100
```

#### Example response when working:
```
ubuntu@ubuntu:~$ curl 10.1.10.100
<!DOCTYPE html>
<html>
<head>
    <title>Red App</title>
</head>
<body>
    <h1>This is the red app!</h1>
</body>
</html>
```

#### Traffic shown in capture:

**External (client-side) only:**
```bash
tcpdump  -ni external 
tcpdump: verbose output suppressed, use -v[v]... for full protocol decode
listening on external, link-type EN10MB (Ethernet), snapshot length 65535 bytes

21:21:43.887265 IP 10.1.10.8.55646 > 10.1.10.100.80: Flags [S], seq 1307655994, win 64240, options [mss 1460,sackOK,TS val 4091786661 ecr 0,nop,wscale 7], length 0 in slot1/tmm0 lis= port=1.1 trunk=
21:21:43.889411 IP 10.1.10.100.80 > 10.1.10.8.55646: Flags [S.], seq 2282583096, ack 1307655995, win 64308, options [mss 1410,sackOK,TS val 2244578590 ecr 4091786661,nop,wscale 7], length 0 out slot1/tmm0 lis=red-my-l4route-tcp-gateway-10.1.10.100-nginx-vs port=1.1 trunk=
21:21:43.891484 IP 10.1.10.8.55646 > 10.1.10.100.80: Flags [.], ack 1, win 502, options [nop,nop,TS val 4091786666 ecr 2244578590], length 0 in slot1/tmm0 lis=red-my-l4route-tcp-gateway-10.1.10.100-nginx-vs port=1.1 trunk=
...
```


**Server-side from capture :**

To find the IP of the backend server, run the following and look under the IP column

```bash
kubectl -n red get pods -owide
```

Once you have that, you can go back to your f5-tmm to do a `tcpdump`.

```bash
tcpdump  -ni internal 
tcpdump: verbose output suppressed, use -v[v]... for full protocol decode
listening on internal, link-type EN10MB (Ethernet), snapshot length 65535 bytes

21:26:00.308005 ARP, Request who-has 10.1.20.7 tell 10.1.20.201, length 57
21:26:00.310038 ARP, Reply 10.1.20.7 is-at 52:54:00:97:eb:0b, length 57
21:26:00.310079 IP 10.1.20.201.44748 > 10.233.118.143.80: Flags [S], seq 3401432179, win 64240, options [mss 1460,sackOK,TS val 4092043082 ecr 0,nop,wscale 7], length 0 out slot1/tmm0 lis=red-my-l4route-tcp-gateway-10.1.10.100-nginx-vs port=1.2 trunk=
21:26:00.312074 IP 10.233.118.143.80 > 10.1.20.201.44748: Flags [S.], seq 412594283, ack 3401432180, win 64308, options [mss 1410,sackOK,TS val 
. . .
```

**Interested seeing the above on `internal` with hostname resolution enabled in tcpdump? Remove the  `-n` option on tcpdump:**
```bash
tcpdump  -i internal
tcpdump: verbose output suppressed, use -v[v]... for full protocol decode
listening on internal, link-type EN10MB (Ethernet), snapshot length 65535 bytes

21:33:41.828292 IP 10.1.20.201.45814 > 10-233-118-143.nginx-app-svc.red.svc.cluster.local.80: Flags [S], seq 1919522840, win 64240, options [mss 1460,sackOK,TS val 4092504603 ecr 0,nop,wscale 7], length 0 out slot1/tmm0 lis=red-my-l4route-tcp-gateway-10.1.10.100-nginx-vs port=1.2 trunk=
21:33:41.830364 IP 10-233-118-143.nginx-app-svc.red.svc.cluster.local.80 > 10.1.20.201.45814: Flags [S.], seq 2890053075, ack 1919522841, win 64308, options [mss 1410,sackOK,TS val 2245296531 ecr 4092504603,nop,wscale 7], length 0 in slot1/tmm0 lis=red-my-l4route-tcp-gateway-10.1.10.100-nginx-vs port=1.2 trunk=
21:33:41.832453 IP 10.1.20.201.45814 > 10-233-118-143.nginx-app-svc.red.svc.cluster.local.80: Flags [.], ack 1, win 502, options [nop,nop,TS val 4092504607 ecr 2245296531], length 0 out slot1/tmm0 lis=red-my-l4route-tcp-gateway-10.1.10.100-nginx-vs port=1.2 trunk=
21:33:41.832465 IP 10.1.20.201.45814 > 10-233-118-143.nginx-app-svc.red.svc.cluster.local.80: Flags [P.], seq 1:76, ack 1, win 502, options [nop,nop,TS val 4092504607 ecr 2245296531], length 75: HTTP: GET / HTTP/1.1 out slot1/tmm0 lis=red-my-l4route-tcp-gateway-10.1.10.100-nginx-vs port=1.2 trunk=
...
```

**Both sides of traffic:**  

```bash
tcpdump  -ni 0.0 port 80
tcpdump: verbose output suppressed, use -v[v]... for full protocol decode
listening on 0.0, link-type EN10MB (Ethernet), snapshot length 65535 bytes

21:27:26.030965 IP 10.1.10.8.41836 > 10.1.10.100.80: Flags [S], seq 976459624, win 64240, options [mss 1460,sackOK,TS val 4092128805 ecr 0,nop,wscale 7], length 0 in slot1/tmm0 lis= port=1.1 trunk=
21:27:26.031139 IP 10.1.20.201.41836 > 10.233.118.143.80: Flags [S], seq 976459624, win 64240, options [mss 1460,sackOK,TS val 4092128805 ecr 0,nop,wscale 7], length 0 out slot1/tmm0 lis=red-my-l4route-tcp-gateway-10.1.10.100-nginx-vs port=1.2 trunk=
21:27:26.033131 IP 10.233.118.143.80 > 10.1.20.201.41836: Flags [S.], seq 3922555506, ack 976459625, win 64308, options [mss 1410,sackOK,TS val 2244920734 ecr 4092128805,nop,wscale 7], length 0 in slot1/tmm0 lis=red-my-l4route-tcp-gateway-10.1.10.100-nginx-vs port=1.2 trunk=
21:27:26.033181 IP 10.1.10.100.80 > 10.1.10.8.41836: Flags [S.], seq 3922555506, ack 976459625, win 64308, options [mss 1410,sackOK,TS val 2244920734 ecr 4092128805,nop,wscale 7], length 0 out slot1/tmm0 lis=red-my-l4route-tcp-gateway-10.1.10.100-nginx-vs port=1.1 trunk=
21:27:26.035249 IP 10.1.10.8.41836 > 10.1.10.100.80: Flags [.], ack 1, win 502, options [nop,nop,TS val 4092128810 ecr 2244920734], length 0 in slot1/tmm0 lis=red-my-l4route-tcp-gateway-10.1.10.100-nginx-vs port=1.1 trunk=

. . .
```
</details>

## Cleanup

Now to cleanup this environment. Run the following commands to cleanup objects that were created.
```bash
kubectl delete -f /home/ubuntu/udf/uc-files/uc1-ingress/demo/red-app-gateway.yaml
kubectl delete -f /home/ubuntu/udf/uc-files/uc1-ingress/demo/red-app.yaml
kubectl delete -f /home/ubuntu/udf/uc-files/uc1-ingress/demo/vlan.yaml
kubectl delete -f /home/ubuntu/udf/uc-files/uc1-ingress/demo/bnk-gatewayclass.yaml
kubectl wait pods -l app=f5-tmm --for=delete --timeout=2m # Wait for f5-tmm to become Ready
kubectl delete -f /home/ubuntu/udf/uc-files/uc1-ingress/demo/network-attachments.yaml
kubectl delete ns red
```

## Appendix:
### a. Reference to YAML files used in use-case1

- [network-attachments.yaml](../../uc-files/uc1-ingress/demo/network-attachments.yaml)
- [red-app-gateway.yaml](../../uc-files/uc1-ingress/demo/red-app-gateway.yaml)
- [red-app.yaml](../../uc-files/uc1-ingress/demo/red-app.yaml)
- [bnk-gatewayclass.yaml](../../uc-files/uc1-ingress/demo/bnk-gatewayclass.yaml)
- [vlan.yaml](../../uc-files/uc1-ingress/demo/vlan.yaml)

---

Next: [Use-case1-Ingress Lab](../lab/README.md)

Previous: [Ingress Introduction/Overview](../README.md)

Top Page: [BIG-IP NEXT for Kubernetes, V2.0.0 UDF Lab Introduction-Overview](../../README.md)
