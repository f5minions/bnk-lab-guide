# Titan Ingress Demo

## THIS IS A TEST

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
# BNK Ingress Interactive Lab

#### Start the UDF

<details markdown=1>
<summary>Expand: UDF SDE Titan base-lab BP:</summary>

[SDE UDF Titan lab-base](https://udf.f5.com/b/a3b09330-04c3-4799-9fb4-5dd7d6ee65a5)

Follow the link above, **deploy** and then **start** this Blueprint. Starting the lab can take approximately 10 minutes

<details markdown=1>
<summary>Expand: Access VMs in UDF via SSH from your local computer:</summary>

In your deployment enter **Components**(tab) > **Access**(dropdown) > **SSH**.
>***Note:*** You have to add your public key to your UDF profile to SSH into UDF
>For instructions on SSH from localhost to host in UDF see:  [UDF Accessing a component via SSH](https://help.udf.f5.com/en/articles/3347769-accessing-a-component-via-ssh)
</details>

<details markdown=1>
<summary>Expand: Error:You don't have deployment resources available...</summary>

##### Note on UDF Group Limits:
If you encounter an error saying, **"You don't have deployment resources available to you in this group. Contact a group manager or UDF administrator if you need to create a deployment in this group,"** follow these steps:

###### Finding if Your Group Has a Manager:
*Note: that not all groups have managers.*
1. Click on the "People" tab in the left sidebar.
1. Type your own name in the search bar.
1. Click "Details" on your record to see which groups you belong to.
1. Click "Details" on a group to view its information page.
1. On the group's information page, check the "Managers" tab to see the managers.
1. If there is a manager, ask them to make adjustments to your limits.
1. If your group does not have a manager, proceed to the next section.

##### Requesting Resources for Groups Without Managers:
*Note: The chat service is monitored from 8:00 AM to 5:00 PM Pacific Time.*
- Contact us via this chat for the fastest way to get resources.
- Provide a list of user emails.
- It helps if these users have signed in at least once at [https://udf.f5.com](https://udf.f5.com) using the "F5 Employees / Contractors" button.
- If users haven't signed in ahead of time and need more resources, they can click on this chat bubble to request them.
</details>

</details>


## Table of Contents


[Start the UDF](#start-the-udf)  

1. [Introduction](#1-introduction)  

2. [Main Configuration Kubernetes Objects](#2-main-configuration-kubernetes-objects)  

3. [Lab Steps](#3-lab-steps)  
 
4. [Tcpdump TMM Pod Debug Container](#4-tcpdump-tmm-pod-debug-container)  

5. [Use bdt_cli Route](#5-use-bdt_cli-route-to-view-route-changes-related-to-application-pods)  

6. [Watch F5-CNE-Controller Logs During App Scale](#6-watch-f5-cne-controller-logs-during-application-scale)  

7. [Watch Stats Using Large Amounts of Requests](#7-watching-stats-using-large-amount-of-requests)  

[Appendix](#appendix)  
   10.1 [Reference to YAML Files](#a-reference-to-yaml-files-used-in-use-case1)  
   10.2 [Site Navigation](#site-navigation)  


## 1. Introduction

In this interactive lab, you configure **BIG-IP NEXT for Kubernetes, V2.0.0** to handle ingress traffic, just like in the previous demo. The **BIG-IP NEXT for Kubernetes, V2.0.0 (BNK)** will be configured as a reverse proxy, load-balancing traffic from external clients to services within a namespace in the Kubernetes cluster.

![Titan Ingress Lab High-Level](../../images/uc1/ingress-interactive-hi-level.png)  

## 2. Main Configuration Kubernetes Objects

### 2.1 What We Will Do
The following components will be configured:
1. **NetworkAttachmentDefinition**: Attach **outside** and **inside** networks to the **t5-tmm** pods.
1. **BNKGatewayClass**: Deploy BNK 2.0 through the F5 Lifecycle Operator (FLO).
4. **Application**: Deploy an app in the "promo" namespace.
5. **Test Traffic**: Test outside client-to-pod connectivity.


## 3. Lab Steps

### 3.1 Log into UDF Host Super Jumphost

#### Setup Instructions
1. Access the UDF Lab:
   [SDE UDF Titan lab-base](https://udf.f5.com/b/a3b09330-04c3-4799-9fb4-5dd7d6ee65a5)

<details markdown=1>
<summary>Expand: Configure SSH-key auth to hosts in UDF</summary>

 Add your workstation's SSH public key to UDF if not already done:

   ```bash
   cat ~/.ssh/id_rsa.pub
   ```

   1. On UDF interface:
      - Click the user account icon (top-right corner).
      - Navigate to `Preferences > "+ CREATE SSH KEY"`.
</details>

2. SSH into the **Super Jumphost** using the UDF interface.


### **Important:**  If using WebShell, `su` into the "ubuntu" user:
```bash
su -l ubuntu
```

#### Navigate to the lab YAML Files
The YAML files for the interactive lab are located on Super Jumphost in the path below:
```bash
cd /home/ubuntu/udf/uc-files/uc1-ingress/lab/
```

&nbsp;
&nbsp;


#### To clean up from the use-case1 demo
<details markdown=1>
<summary>Expand: On Super Jumphost, run commands to clean up the previous configuration.</summary>

```bash
kubectl delete -f /home/ubuntu/udf/uc-files/uc1-ingress/demo/bnk-gatewayclass.yaml
kubectl delete -f /home/ubuntu/udf/uc-files/uc1-ingress/demo/red-app-gateway.yaml
kubectl delete -f /home/ubuntu/udf/uc-files/uc1-ingress/demo/red-app.yaml
kubectl delete -f /home/ubuntu/udf/uc-files/uc1-ingress/demo/vlan.yaml
kubectl delete -f /home/ubuntu/udf/uc-files/uc1-ingress/demo/network-attachments.yaml
kubectl delete ns red
```

</details>



#### To clean up from this lab or start over
<details markdown=1>
<summary>Expand: On Super Jumphost, run commands to clean up the previous configuration.</summary>

```bash
# Clean up after interactive lab use-case1
kubectl delete -f /home/ubuntu/udf/uc-files/uc1-ingress/lab/promo-configmap.yaml
kubectl delete -f /home/ubuntu/udf/uc-files/uc1-ingress/lab/bnk-gatewayclass.yaml
kubectl delete -f /home/ubuntu/udf/uc-files/uc1-ingress/lab/network-attachments.yaml
kubectl delete -f /home/ubuntu/udf/uc-files/uc1-ingress/lab/promo-app-gateway.yaml
kubectl delete -f /home/ubuntu/udf/uc-files/uc1-ingress/lab/promo-app.yaml
kubectl delete -f /home/ubuntu/udf/uc-files/uc1-ingress/lab/vlan.yaml
kubectl delete ns promo
```

</details>

### 3.2 Create network-attachments

#### Add networkAttachmentDefinitions
In Kubernetes, NetworkAttachmentDefinition is a Custom Resource Definition (CRD) that is used primarily in the Multus CNI (Container Network Interface) plugin framework to define and manage additional network configurations for pods. It allows containers to have multiple network interfaces, beyond the default network interface provided by Kubernetes.

In this lab, we will attach interfaces named `outside` and `inside`.

### **ACTION:**  Instantiate the network-attachments
In our definition file, we define an `outside` and `inside` interface.

Use the file network-attachments.yaml
```bash
kubectl create -f ~/udf/uc-files/uc1-ingress/lab/network-attachments.yaml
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


&nbsp;
&nbsp;


### 3.3 Create namespace "promo" to be used by the application
On Super Jumphost:

```bash
kubectl create ns promo
```


### 3.4 Deploy BNK

### **ACTION:** Instantiate the BNKGatewayClass CRD
This YAML describes a Custom Resource (CR) for a Kubernetes cluster with the `BNKGatewayClass`
resource type. The resource is defined within the Kubernetes ecosystem under the `k8s.f5.com`
API group and is used by FLO to deploy BNK.  

<details markdown=1>
<summary>Expand: Before deploying BNK, you should see the following in the `default` and `f5-utils` namespaces.</summary>

```bash
ubuntu@superjump:~/udf/uc-files/udf-titan$ kubectl get pods
NAME                                         READY   STATUS     RESTARTS        AGE
f5-ipam-operator-78d9c9d664-zsmgg            1/1     Running    1 (3h48m ago)   8h
flo-f5-lifecycle-operator-5db565fc76-pnwsr   2/2     Running    0               8h

ubuntu@superjump:~/udf/uc-files/udf-titan$ kubectl -n f5-utils get pods
No resources found in f5-utils namespace.
```

</details>

Create this CR using the provided `bnk-gatewayclass.yaml` file.

```bash
kubectl create -f ~/udf/uc-files/uc1-ingress/lab/bnk-gatewayclass.yaml
```

<details markdown=1>
<summary>Expand: bnk-gatewayclass.yaml file contents</summary>

Let’s look at the spec section of the YAML:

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

</details>


<details markdown=1>
<summary>Expand: Details about the `spec` section of the BNKGatewayClass definition</summary>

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
| **`pseudoCNI.enabled`**                  | Enable/Disable the the CSRC DaemonSet   |
| **`dynamicRouting.enabled`**             | Enable/Disable BGP  |
| **`coreCollection.enabled`**             | Enable/Disable collecting Core dumps from f5-tmm  |
| **`firewallACL.enabled`**                | Enable/Disable ACL firewall features  |
| **`advanced.DemoMode.enabled`**          | If enabled, f5-tmm will use minimal resources, which is single thread without HugePages and SR-IOV resources  |
| **`advanced.MaintenanceMode.enabled`**   | If disabled, allows modifying BNK resources such as Deployments, DaemonSet, Pods, etc. Otherwise you will not be able to change them.  |
| **`advanced.pseudoCNI.env`**             | You can add additional environment variables to CSRC. Setting `EXCLUDE_CIDR` with your k8s cluster's Pod and Service CIDR is recommended if you are using generic k8s<br> If you do not know your cluster CIDR, try finding it from `kubectl get cm kubeadm-config -n kube-system -o yaml`  |
| **`advanced.tmm.env`**                   | You can add additional environment variables to f5-tmm.  |

**NOTE:** We are adding the `TMM_MAPRES_ADDL_VETHS_ON_DP` variable to **f5-tmm** because this is a
VM specific environment.

*End of BNKGatewayClass YAML details*

</details>

After waiting a few minutes you should see BNK is now installed:  

<details markdown=1>
<summary>Expand: See example of pods running at this point:</summary>  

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

</details>  

&nbsp;
&nbsp;


### 3.5 Create vlan
The F5SPKVLAN Custom Resource (CR) configures the Traffic Management Microkernel (TMM) network interface settings: VLAN tags, Self IP addresses, Maximum Transmission Size (MTU), bonding, and packet hashing algorithms. For the full list of CRs, refer to the [BIG-IP Next for Kubernetes CRs](https://clouddocs.f5.com/bigip-next-for-kubernetes/2.0.0-LA/spk-custom-resources.html).


Let's first look at the tmm network interface configuration before the SPKVLAN is instantiated.
You can run the following command below to view interface details.  

**Try it:**  
```bash
kubectl exec daemonsets/f5-tmm -c debug -- ip -br a
```
<details markdown=1>
<summary>Example: TMM interfaces **before** **outside** and **inside** exist:</summary>

```bash
ubuntu@superjump:~/udf$ kubectl exec daemonsets/f5-tmm -c debug -- ip -br a
lo               UNKNOWN        127.0.0.1/8 ::1/128
xeth0@if12       UP
net1@if3         UP
net2@if4         UP
tmm              UP             169.254.0.253/24 fc00:f5::1/64 fe80::201:23ff:fe45:6700/64 fe80::298:76ff:fe54:3210/64
eth0             UNKNOWN        10.233.92.167/32 fe80::cca4:f7ff:fe94:79fb/64 fe80::70c8:50ff:fef6:d6c1/64
```  
</details>  


#### 3.5.1 **ACTION** Instantiate SPKVLAN

```bash
kubectl create -f ~/udf/uc-files/uc1-ingress/lab/vlan.yaml
```
The yaml file contains definitions for a VLANs named "outside" and "inside".
Create the VLAN using the provided `vlan.yaml` file:

**Note:** This will fail if the f5-tmm pod is not ready. Try again after f5-tmm is fully ready

<details markdown=1>
<summary>Example error when f5-tmm pod not ready</summary>

```bash
ubuntu@superjump:~/udf/uc-files/uc1-ingress$ kubectl create -f ~/udf/uc-files/uc1-ingress/lab/vlan.yaml

Error from server (InternalError): error when creating "/home/ubuntu/udf/uc-files/uc1-ingress/lab/vlan.yaml":
Internal error occurred: failed calling webhook "f5validate.f5net.com":
failed to call webhook: Post "https://f5-validation-svc.default.svc:5000/f5-validator?timeout=10s":
tls: failed to verify certificate: x509: certificate has expired or is not yet valid:
current time 2025-03-24T21:28:44Z is after 2025-02-25T22:49:36Z

Error from server (InternalError): error when creating "/home/ubuntu/udf/uc-files/uc1-ingress/lab/vlan.yaml":
Internal error occurred: failed calling webhook "f5validate.f5net.com":
failed to call webhook: Post "https://f5-validation-svc.default.svc:5000/f5-validator?timeout=10s":
tls: failed to verify certificate: x509: certificate has expired or is not yet valid:
current time 2025-03-24T21:28:44Z is after 2025-02-25T22:49:36Z
```

</details>


<details markdown=1>
<summary>vlan.yaml file contents</summary>

```yaml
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
    - 10.1.10.201
  prefixlen_v4: 24
  selfip_v6s:
    - 2001::10:1:10:201
  prefixlen_v6: 112
  auto_lasthop: "AUTO_LASTHOP_ENABLED"
---
apiVersion: "k8s.f5net.com/v1"
kind: F5SPKVlan
metadata:
  name: inside
  namespace: default
spec:
  name:  inside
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
<summary>Details about the F5SPKVLAN definition</summary>
The F5SPKVLAN Custom Resource (CR) configures the Traffic Management Microkernel (TMM) network interface settings: VLAN tags, Self IP addresses, Maximum Transmission Size (MTU), bonding, and packet hashing algorithms.
Here’s a breakdown of each section of the YAML:

| **Field**         | **Details**                                                                                                                                                                                                                                                           |
|--------------------|------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|
| **`apiVersion`**   | Specifies the API group and version for the custom resource.<br> Indicates that the resource is managed by the F5SPK system and conforms to version `v1` of `k8s.f5net.com`.                                                                                           |
| **`kind`**         | Specifies the type of resource being defined.<br> In this case, it is `F5SPKVlan`, representing a VLAN configuration for an F5 BIG-IP system.                                                                                                                          |
| **`metadata`**     | Contains metadata about the resource:<br>   - **name**: The name assigned to the VLAN resource (`outside`, `inside`).<br>   - **namespace**: The Kubernetes namespace where the resource resides (`default`).                                                             |
| **`spec`**         | Specifies the desired state and settings for the VLAN, including:                                                                                                                                                                                                    |
| **`name`**         | Specifies the name of the VLAN (`outside`, `inside`).                                                                                                                                                                                                                |
| **`interfaces`**   | A list of physical or logical interfaces.<br> Examples: `1.1` for `outside` and `1.2` for `inside`.                                                                                                                                                                  |
| **`tag`**          | A `tag` value of `0`, which typically means the traffic is untagged.                                                                                                                                                                                                 |
| **`selfip_v4s`**   | A list of IPv4 self IP addresses assigned to the VLAN.<br> Examples: `10.1.10.201` for `outside` and `10.1.20.201` for `inside`.                                                                                                                                      |
| **`prefixlen_v4`** | The subnet prefix length for the IPv4 self IP.<br> Examples: `24` (equivalent to a subnet mask of `255.255.255.0`).                                                                                                                                                   |
| **`selfip_v6s`**   | A list of IPv6 self IP addresses assigned to the VLAN.<br> Examples: `2001::10:1:10:201` for `outside` and `2001::10:1:20:201` for `inside`.                                                                                                                          |
| **`prefixlen_v6`** | The subnet prefix length for the IPv6 self IP.<br> Examples: `112`.                                                                                                                                                                                                   |
| **`auto_lasthop`** | Controls the Auto Last Hop feature of the BIG-IP system.<br> Set to `AUTO_LASTHOP_ENABLED`, ensuring the system automatically tracks the last hop (return traffic path).                                                                                               |
| **`internal`**     | Indicates whether the VLAN is for internal use.<br> This field exists only for the `inside` VLAN and is set to `true`.


### Purpose of the **SPKVLAN** YAML
This YAML file configures two VLANs named `outside` and `inside`, associating it with interfaces
`1.1` and `1.2`, respectively. It also configures the IPv4 and IPv6 self-IP addresses with their
respective subnet prefixes. The `tag: 0` configuration allows traffic to remain untagged.

</details>


At this point, you should see the "outside" and "inside" interfaces on the tmm  
**Try it:**  

```bash
kubectl exec daemonsets/f5-tmm -c debug -- ip -br a
```  

<details markdown=1>
<summary>Example: tmm interfaces after SPKVlan</summary>  

```bash
ubuntu@superjump:~/udf$ kubectl exec daemonsets/f5-tmm -c debug -- ip -br a
. . .
outside          UNKNOWN        10.1.10.201/24 2001::10:1:10:201/112 fe80::1c66:a1ff:fee9:5d3d/64 fe80::9464:c5ff:feff:4d9/64
inside           UNKNOWN        10.1.20.201/24 2001::10:1:20:201/112 fe80::e44c:69ff:fed2:f7d5/64 fe80::c4f2:48ff:fe98:d6a7/64
```

</details>  

<details markdown=1>
<summary>Expand: Not seeing the vlans being populated?</summary>  

This is typically related to licensing but if you are doing this for the first time on our UDF
environment, it will take about 3-4 minutes for this process to complete.

There are a few areas where you can follow logs related to licensing.

```bash
kubectl -n f5-utils logs deployments/f5-spk-cwc
kubectl logs deployments/f5-cne-controller -c f5-lic-helper
```

A license created for this session expires on **5/14/2025**. So if your vlans are not appearing
and we are past this date, contact someone from SDE to get a renewed license.

Here is an example output where license was successful from the **f5-spk-cwc** pod. This takes
about 3-4 minutes. So if **f5-tmm** configuration isn't showing up past 5 minutes, there might be
an issue with licensing.


```bash
ubuntu@superjump:~$ kubectl -n f5-utils logs -f deployments/f5-spk-cwc
. . .
"ts"="2025-04-16 16:16:24.658"|"l"="info"|"m"="Mode is configured"|"lt"="A"|"id"="18030-000088"|"mode"="connected"|"ct"="spkcwc"|"v"="1.0"
"ts"="2025-04-16 16:16:24.658"|"l"="info"|"m"="Signature verification successful"|"lt"="A"|"id"="18030-000106"|"status"=""|"payload"="{\"reportType\":\"initialize\",\"reportName\":\"BNK-6e59333c-1199-4119-bd39-c0245c11ad7d\",\"observationStartTime\":\"2025-04-16T16:15:32Z\",\"observationEndTime\":\"2025-04-16T16:15:32Z\",\"telemetryRecords\":[{\"metricName\":\"cluster_kru\",\"timestamp\":\"2025-04-16T16:15:33Z\",\"modeValue\":16},{\"metricName\":\"crd_cluster\",\"timestamp\":\"2025-04-16T16:15:41Z\",\"crdUsageRecords\":[]},{\"metricName\":\"crd_ns\",\"timestamp\":\"2025-04-16T16:16:01Z\",\"crdUsageRecords\":[{\"crdPerNS\":[],\"namespace\":\"default\",\"tmm\":[{\"maxValue\":1,\"metricName\":\"tmm_replicas\"},{\"maxValue\":1,\"metricName\":\"tmm_cpus\"}]}]}],\"entitledFeature\":[{\"featureFlag\":\"spk_cluster_kru\",\"featureValueType\":\"integral\",\"featureUnlimited\":false,\"featurePermitted\":1000,\"featureUsed\":480,\"featureRemain\":520,\"uomTerm\":\"\",\"uomTermStart\":0,\"entitledFeatureId\":\"8facf8cc-c9cc-4747-85a4-3fc780e25ac8\"}],\"operatingEnvironment\":\"{\\\"clusterName\\\":\\\"My Cluster\\\",\\\"clusterWideControllerVersion\\\":\\\"\\\",\\\"containerRuntime\\\":\\\"containerd://1.7.24\\\",\\\"kubernetesVersion\\\":\\\"v1.32.0\\\",\\\"productVersion\\\":\\\"\\\"}\",\"signedAck\":\"eyJhbGciOiJSUzUxMiIsImtpZCI6InYxIiwiamt1IjoiaHR0cHM6Ly9wcm9kdWN0LXRzdC5hcGlzLmY1bmV0d29ya3MubmV0L2VlL3YxL2tleXMvandrcyJ9.eyJkb2N1bWVudFR5cGUiOiJDbG91ZC1OYXRpdmUgVGVsZW1ldHJ5IiwiZG9jdW1lbnRWZXJzaW9uIjoiMSIsInJlcG9ydE5hbWUiOiJCTkstNmU1OTMzM2MtMTE5OS00MTE5LWJkMzktYzAyNDVjMTFhZDdkIiwicmVwb3J0VHlwZSI6ImluaXRpYWxpemUiLCJkaWdpdGFsQXNzZXRJZCI6Ijk5NjcwMDhhLWU4YzItNDUxNy1hNDQ3LWJmYWQzNmU2YzViOCIsImRpZ2l0YWxBc3NldE5hbWUiOiJDTkUiLCJkaWdpdGFsQXNzZXRWZXJzaW9uIjoiMS4yLjAiLCJjdXN0b21lclByb3ZpZGVkSWQiOiJNeSBDbHVzdGVyIiwiZXBvY2hUaW1lIjoxNzQ0ODIwMTMyLCJvYnNlcnZhdGlvblN0YXJ0VGltZSI6IjIwMjUtMDQtMTZUMTY6MTU6MzJaIiwib2JzZXJ2YXRpb25FbmRUaW1lIjoiMjAyNS0wNC0xNlQxNjoxNTozMloiLCJ0ZWxlbWV0cnlSZWNvcmRzIjpbeyJtZXRyaWNOYW1lIjoiY2x1c3Rlcl9rcnUiLCJ0aW1lc3RhbXAiOiIyMDI1LTA0LTE2VDE2OjE1OjMzWiIsIm1vZGVWYWx1ZSI6MTZ9LHsibWV0cmljTmFtZSI6ImNyZF9jbHVzdGVyIiwidGltZXN0YW1wIjoiMjAyNS0wNC0xNlQxNjoxNTo0MVoiLCJjcmRVc2FnZVJlY29yZHMiOltdfSx7Im1ldHJpY05hbWUiOiJjcmRfbnMiLCJ0aW1lc3RhbXAiOiIyMDI1LTA0LTE2VDE2OjE2OjAxWiIsImNyZFVzYWdlUmVjb3JkcyI6W3sibmFtZXNwYWNlIjoiZGVmYXVsdCIsInRtbSI6W3sibWV0cmljTmFtZSI6InRtbV9yZXBsaWNhcyIsIm1heFZhbHVlIjoxfSx7Im1ldHJpY05hbWUiOiJ0bW1fY3B1cyIsIm1heFZhbHVlIjoxfV0sImNyZFBlck5TIjpbXX1dfV0sImVuYWJsZWRGZWF0dXJlcyI6bnVsbCwib3BlcmF0aW5nRW52aXJvbm1lbnQiOnsiY2x1c3Rlck5hbWUiOiJNeSBDbHVzdGVyIiwia3ViZXJuZXRlc1ZlcnNpb24iOiJ2MS4zMi4wIiwiY29udGFpbmVyUnVudGltZSI6ImNvbnRhaW5lcmQ6Ly8xLjcuMjQiLCJjbHVzdGVyV2lkZUNvbnRyb2xsZXJWZXJzaW9uIjoiIiwicHJvZHVjdFZlcnNpb24iOiIifSwiandrcyI6eyJrZXlzIjpbeyJraWQiOiJ2MSIsImFsZyI6IlJTNTEyIiwia3R5IjoiUlNBIiwibiI6IjI2RmNBMTI2OVJDNldOZ1JnaElCN1g3NzJ6VFR0czAyTnNxcU4tX2tlU3o1RlZxMUVrZzE1MU5GdV81M1RnejFGR3NVaVg0T1VqLWZPbXVoSzl1emtRdjB6WVpnWFk2em1Sb185UC1RZ2l5Y3VGbzdEV3F1RHdFeDRyWmlNeFh3bEE5RVI1NnM4UERkYlh5ZmkzY2VNVi1hVVFaRnFNaVU2Z09UbDVkN3VNZnNrb2NQRjRqYThaUnJMbFhBenpSSVI2MlZnYlFhLTNzVDBfU1o0dzFNRTRlTHpPMXliLUV4OXZhNEpud1RvVkxTS2ZzWnA2allzOW52QUdqWjhhTjJfbHpCeDh1aVoxSFFvekdxY2YwQUVqVS1GRVk3M1Vtdm15dnpkNHdvUUxRbGJ2eXJSdEw5X0lrTDJ5U2RROVpuaDJsWEJkc21BOWNMejRaQVlQZG12Y2pzeUJhWm1oMTVFT2tjenBWVmFuMV9WVkQ0bzI4dUxEcHpRVkRrX0dOVVlvWklSc3VPenVLdnppaDBna3YtU3RIMjl1bUhiZEtYclVobE1XTTF6eWF4ejhna0hhdG4tZzV1aDcwV3dWd3FQdGZIYU5yUTBmRmlXb3lHVk9BXy1YcXNKV0E5TkxKb3Jld3A5SE9WbHlGOHF6dTVzOWNGTzRVR1FhczBmRjJRUjlRdmhnQ3ltSzdpV2JFRkYzUFhxVVFUTGZGc0lUZ2l4M21tZVhWWUMzT0RzUEt2Y0ZoTkJxUXhtZVhNMDROMlhNTGx1ejJxcDU4MU5VSnlnV0FBZnE3bGEweWxESjFNdGVmeUVTRDhTQnMxYXQyYThrU0VCSkNkQ3RBdU5YMnEzM0pqeFFQM0FpR3ZIY0tFQWpkMXVhTmVTZ2RIQzkzQnpUM3UwZ2JoMk9rIiwiZSI6IkFRQUIiLCJ4NWMiOlsiTUlJRnFEQ0NCSkNnQXdJQkFnSVJBSytMYnJTMmdrYUpTZW9VUXBNSzBMc3dEUVlKS29aSWh2Y05BUUVMQlFBd2dhY3hDekFKQmdOVkJBWVRBbFZUTVJNd0VRWURWUVFJREFwWFlYTm9hVzVuZEc5dU1Sb3dHQVlEVlFRS0RCRkdOU0JPWlhSM2IzSnJjeXdnU1c1akxqRWVNQndHQTFVRUN3d1ZRMlZ5ZEdsbWFXTmhkR1VnUVhWMGFHOXlhWFI1TVRVd013WURWUVFEREN4R05TQlRWRWNnU1hOemRXbHVaeUJEWlhKMGFXWnBZMkYwWlNCQmRYUm9iM0pwZEhrZ1ZFVkZUU0JXTVRFUU1BNEdBMVVFQnd3SFUyVmhkSFJzWlRBZUZ3MHlNVEV3TVRFeU16STBOVEZhRncweU5qRXdNVEV3TURJME5URmFNSUdCTVFzd0NRWURWUVFHRXdKVlV6RVRNQkVHQTFVRUNBd0tWMkZ6YUdsdVozUnZiakVRTUE0R0ExVUVCd3dIVTJWaGRIUnNaVEVhTUJnR0ExVUVDZ3dSUmpVZ1RtVjBkMjl5YTNNc0lFbHVZeTR4RFRBTEJnTlZCQXNNQkZSRlJVMHhJREFlQmdOVkJBTU1GMFkxSUZOVVJ5QlVSVVZOSUVwWFZDQkJkWFJvSUhZeE1JSUNJakFOQmdrcWhraUc5dzBCQVFFRkFBT0NBZzhBTUlJQ0NnS0NBZ0VBMjZGY0ExMjY5UkM2V05nUmdoSUI3WDc3MnpUVHRzMDJOc3FxTisva2VTejVGVnExRWtnMTUxTkZ1LzUzVGd6MUZHc1VpWDRPVWorZk9tdWhLOXV6a1F2MHpZWmdYWTZ6bVJvLzlQK1FnaXljdUZvN0RXcXVEd0V4NHJaaU14WHdsQTlFUjU2czhQRGRiWHlmaTNjZU1WK2FVUVpGcU1pVTZnT1RsNWQ3dU1mc2tvY1BGNGphOFpSckxsWEF6elJJUjYyVmdiUWErM3NUMC9TWjR3MU1FNGVMek8xeWIrRXg5dmE0Sm53VG9WTFNLZnNacDZqWXM5bnZBR2paOGFOMi9sekJ4OHVpWjFIUW96R3FjZjBBRWpVK0ZFWTczVW12bXl2emQ0d29RTFFsYnZ5clJ0TDkvSWtMMnlTZFE5Wm5oMmxYQmRzbUE5Y0x6NFpBWVBkbXZjanN5QmFabWgxNUVPa2N6cFZWYW4xL1ZWRDRvMjh1TERwelFWRGsvR05VWW9aSVJzdU96dUt2emloMGdrditTdEgyOXVtSGJkS1hyVWhsTVdNMXp5YXh6OGdrSGF0bitnNXVoNzBXd1Z3cVB0ZkhhTnJRMGZGaVdveUdWT0EvK1hxc0pXQTlOTEpvcmV3cDlIT1ZseUY4cXp1NXM5Y0ZPNFVHUWFzMGZGMlFSOVF2aGdDeW1LN2lXYkVGRjNQWHFVUVRMZkZzSVRnaXgzbW1lWFZZQzNPRHNQS3ZjRmhOQnFReG1lWE0wNE4yWE1MbHV6MnFwNTgxTlVKeWdXQUFmcTdsYTB5bERKMU10ZWZ5RVNEOFNCczFhdDJhOGtTRUJKQ2RDdEF1TlgycTMzSmp4UVAzQWlHdkhjS0VBamQxdWFOZVNnZEhDOTNCelQzdTBnYmgyT2tDQXdFQUFhT0I4akNCN3pBSkJnTlZIUk1FQWpBQU1COEdBMVVkSXdRWU1CYUFGTERkSzMzUUQ5RmRMbnJWRncrWkFrUVVheXhDTUIwR0ExVWREZ1FXQkJRdy9oTmdmMkFvSkFGMDg2TlY3SkdRaitCMk56QU9CZ05WSFE4QkFmOEVCQU1DQmFBd0hRWURWUjBsQkJZd0ZBWUlLd1lCQlFVSEF3RUdDQ3NHQVFVRkJ3TUNNSE1HQTFVZEh3UnNNR293YUtCbW9HU0dZbWgwZEhBNkx5OWpjbXd0ZEdWbGJTMXpkR2N0YjNKbExXWTFMbk16TG5WekxYZGxjM1F0TWk1aGJXRjZiMjVoZDNNdVkyOXRMMk55YkM4NVpHRm1OR1ZsTnkxaU9HTmtMVFJpT0RFdE9XRTBNQzAwWWpVM01HWTBOMlZoWVdVdVkzSnNNQTBHQ1NxR1NJYjNEUUVCQ3dVQUE0SUJBUUFwemtTbnNmdU5TTUh4Vm1MNzhwT1ErUnhrejF1WVNWVDBrMVc0NWl1ZlZtUDBpeGQ4aEZQY2ZiOHUxUm9IWi81OEdsNTJKUEN1ZEFCMnNjNGsvbEhOVDljS0w0dzVGOEx5YkI4dU5KWGlrQXF6dTRIRm9iUllNaVB0VlE3TThjRno1U2d2R2NseHpCQWJaeks1dTV4WnVHU2tJNnRHOWwrRDVKaFcyTGVzUnVRU0JRbmlCZ1JobXRBSkI3U1h1WjJzTktzcTA0aDdEV2NwZGpDU2ZlcnltZUNPTFFjZ3k1RjNyYWdLTUw4enl1TmVLcXR2Wm5VekpFbEtvVThHK09vN01RWE83UDVuNkhYME5MZnFxaXN2OENmU0pVWlRhMUlSY2ZGVURKcmNIdENnemluZ2FsekxMS3p5ZWxxUitZZVkrajIxandWZG5EVlpJa0ZpZDJIZSIsIk1JSUZEakNDQXZhZ0F3SUJBZ0lCQlRBTkJna3Foa2lHOXcwQkFRc0ZBRENCaERFTE1Ba0dBMVVFQmhNQ1ZWTXhDekFKQmdOVkJBZ1RBbGRCTVJnd0ZnWURWUVFLRXc5R05TQk9aWFIzYjNKcmN5QkpibU14SGpBY0JnTlZCQXNURlVObGNuUnBabWxqWVhSbElFRjFkR2h2Y21sMGVURXVNQ3dHQTFVRUF4TWxSalVnU1c1MFpYSnRaV1JwWVhSbElFTmxjblJwWm1sallYUmxJRUYxZEdodmNtbDBlVEFlRncweE9ERXlNVE14T1RVM05EbGFGdzB5T0RFeU1UQXhPVFUzTkRsYU1JR25NUXN3Q1FZRFZRUUdFd0pWVXpFVE1CRUdBMVVFQ0F3S1YyRnphR2x1WjNSdmJqRWFNQmdHQTFVRUNnd1JSalVnVG1WMGQyOXlhM01zSUVsdVl5NHhIakFjQmdOVkJBc01GVU5sY25ScFptbGpZWFJsSUVGMWRHaHZjbWwwZVRFMU1ETUdBMVVFQXd3c1JqVWdVMVJISUVsemMzVnBibWNnUTJWeWRHbG1hV05oZEdVZ1FYVjBhRzl5YVhSNUlGUkZSVTBnVmpFeEVEQU9CZ05WQkFjTUIxTmxZWFIwYkdVd2dnRWlNQTBHQ1NxR1NJYjNEUUVCQVFVQUE0SUJEd0F3Z2dFS0FvSUJBUUMxelFWekZBa3pKZERNaytibGNtUTUwNitHaFdaT29lMzJyU1dwa3p0ZEg3bllIdEU2SVR4NDRuSEVyUkxPWFhjWXNmOG5RWnlWMlJpRTVHeXh3dmRnM0NsQzlYcWZUNzAyRnhGV0xQcEQvSTUzY1JaYXNZSDNkRmZkdkR6dEVPbFRzVXJNZm83QnpmaDdaTWFNa0JjekhubzBEZFA2MWxwNnBmenNRUkxTZmRhV3hMS2tDeGMzUDJ4RFV5eDlGN3VYM2xYc1QwNDJPdWlacG9Dck11bU81M2htdnc2WnRQNm1IN2Q2ZE03bmhZaFRJR3hSTVlyekVBSEtsK0pNMEpuYWFid3h3NFVCTWt4b3p4UCtrTHZEWHJ3TEFEak1zbEV1VmVxMXI3V3dOYTMzeThhWGZCVVpwRENnSktmWXZ2UFFJVUQ1ZDZ1aTB2N3Z3QVFSZ1gvZkFnTUJBQUdqWmpCa01CMEdBMVVkRGdRV0JCU3czU3Q5MEEvUlhTNTYxUmNQbVFKRUZHc3NRakFmQmdOVkhTTUVHREFXZ0JSejF1VkZ2UU1OMFNXWjh6akdmUUxaK3ZydDZUQVNCZ05WSFJNQkFmOEVDREFHQVFIL0FnRUJNQTRHQTFVZER3RUIvd1FFQXdJQmhqQU5CZ2txaGtpRzl3MEJBUXNGQUFPQ0FnRUFCQjh5Z3NmdnBJZDJPUE1oM2puVHRFcGZjSnk4MHl1N3ZGVlNNRFEvNHhLVEJTUjBpRmNDTm1NSjhpNFBMMEU4UnFGemNzVWFHOVJxMnV5aVc3MVkvK1FpQzAveE44cFhUdWE5ekgxYVlQTEtUYTYySUI1RG5mYXgrUWNjTkNlaENBb0ovVzR5VmVZOS9uSGJTbFl0OCtlT01TZFVKZi9oY2FQdUhiTHM2ckpJOUdIbzlDTmVCdFdIMHErWHczclJBWFNyTlhNZytDUkU1NUpPVmFEZHpSVU9FZGY5NjJQZC9NUk43K1N5cHlqMmRSOXJDSi9TS3hmMEhRcjZOT0dTQWMzUWJMdW4wYnpldy8wTmx3dzhVcENYVi9BQmlCRlVCRHZJaGFwTVFxb0VyTXVQbTBDdnFCZFZDV2FmT2E4cXlsSEhPQ2tFVXhUbHh0azNXVHdFSTRSY3JIbkhWTzRlSWtzdExlOCs0SHZLdkN3WHdvRGxjbXM0NGxJelFwb1B2VmNsa1lZS0gwZDlHalkxZERTWHhZZUltN2FQZUE2VnV0UW9UZDhvektxWkZqdWVFU0pCN0pBVEMxcTVQU2lPaE5JVXIxZDlZN0NiVHBMV0FsN2t0SnQ1eVpsY0pCZDMrNXd6dHVDdHdmUW5jakVSUmw4U2V5M1V1Q2pEODM2RTdkNFpQbGRLVWFKcERLcGR6WElpaXdEV0NUTDNHMWlQQnorTzFZeVBBb1F6Nk5GVXNpSERudUlhR01mWUxvdWYwbHR1SFRCd3pjUWJrRnRIN1BlWTVRd3RzNjE3QVFCeTVsQ0ozSExkSjlIZzNDd1RYbEJxRlIrVC84dkYwbjYrQXVFMFpGam1iSllKczBtNEVPYmswSU9jZXg0ZnQzM2ZQREVGV1JKcEhJcz0iLCJNSUlHRnpDQ0EvK2dBd0lCQWdJQkFqQU5CZ2txaGtpRzl3MEJBUXNGQURDQnNERVlNQllHQTFVRUNoTVBSalVnVG1WMGQyOXlhM01nU1c1ak1TRXdId1lEVlFRTEV4aEdOU0JEWlhKMGFXWnBZMkYwWlNCQmRYUm9iM0pwZEhreEhUQWJCZ2txaGtpRzl3MEJDUUVXRG5KdmIzUkFiRzlqWVd4b2IzTjBNUkF3RGdZRFZRUUhFd2RUWldGMGRHeGxNUXN3Q1FZRFZRUUlFd0pYUVRFTE1Ba0dBMVVFQmhNQ1ZWTXhKakFrQmdOVkJBTVRIVVkxSUZKdmIzUWdRMlZ5ZEdsbWFXTmhkR1VnUVhWMGFHOXlhWFI1TUI0WERUSXlNRGN5TVRJeE1UUXhPVm9YRFRNeU1EY3hPREl4TVRReE9Wb3dnWVF4Q3pBSkJnTlZCQVlUQWxWVE1Rc3dDUVlEVlFRSUV3SlhRVEVZTUJZR0ExVUVDaE1QUmpVZ1RtVjBkMjl5YTNNZ1NXNWpNUjR3SEFZRFZRUUxFeFZEWlhKMGFXWnBZMkYwWlNCQmRYUm9iM0pwZEhreExqQXNCZ05WQkFNVEpVWTFJRWx1ZEdWeWJXVmthV0YwWlNCRFpYSjBhV1pwWTJGMFpTQkJkWFJvYjNKcGRIa3dnZ0lpTUEwR0NTcUdTSWIzRFFFQkFRVUFBNElDRHdBd2dnSUtBb0lDQVFDZy91TGl1NkJieklmWm5laG9hQmVwTFZWUUllRWdDVVB4ZzZpSE5BTnZsUkMzRlRFbHJpTElETEozekFrdGRkM0IxQ1N0dEc4c1M0ejNUS21OMStDMUdYSlJVWjJUbFBSU2FQQkloUHMzeEdGUmd3QlRKcFRrblkyb1pJVHBmb0RlZ0FJdVpjdmZGNXJ3YmN2bmRvMlNpQ2JOSEZ5dEQvdElqV09KKzJhOGs0VCs4dEJqYUJ4UnlnUFNReWNSNmRjaUZvMUFSSktmZVdRVjdKa2MwbnpPZDBUNkpZaDJGamt5engyRUpjYTF6eDg4ZXRJaGZSZzdYTW8zU1dMRjZYSkVvTUJHb1RlQUFuRTNvbys3S2JCbWNNWWZjV0drd2EvYk9yQkw0R0NFL3UzT1M5ejB3SW9aOC9FeGRJdnd2WGZZQ3JITzdRN21XL1RMOVZiblhRanFRaVV1NktVYXc3U25QMlZucU9tV3haeWVLR01QbnAxQ0ROemxqbzk3TlVxK1lCWFdOVU1yZEcvYWhlbWNLb0xRajZYOVZOWHJ2NXBFMnU0SGRzVEhzWExFK2JmNGd2aFdTUE9vSlIwNmQ3N0MwZXBwTUdtc2VZVElwaHZyRlliT2t5VXFKM1FQZWgwYWx5UkVSUHdabzdLV1hiaVd3d1RzMllhMElQNG5kVnhmblBKQ0FkeUxzNWRaY0NQd2FTWmNxS1MrcnVHcS9OQ2RwdjljNHFRbG9nNGNnUEphTGpkdnloZ3R0SHhLRmI4Z0x3ZW5zRTJSNWoyRUtrL2VEVlNNWkg3RE14QU1WQ093QVhDN3lVLy9qenhiTTc5b0xYSkt0R1VPcUk1THFvMTRvQlE5R045ak1hZEg3UUlmOThXVUt4b0k5akcyYjdSVlRhVkk2M3hVdVFJREFRQUJvMll3WkRBZEJnTlZIUTRFRmdRVWM5YmxSYjBERGRFbG1mTTR4bjBDMmZyNjdla3dId1lEVlIwakJCZ3dGb0FVdnQzLzc2cE5aMUlxa3VqeTFhV1lFbVpzNGJvd0VnWURWUjBUQVFIL0JBZ3dCZ0VCL3dJQkFUQU9CZ05WSFE4QkFmOEVCQU1DQVlZd0RRWUpLb1pJaHZjTkFRRUxCUUFEZ2dJQkFGOEVtRXIwNkxlZ2ppMDQxZGkyTmJHNDJvUTBKZ2FhNGR1L1Y5amxvVXAvTjRRbzV0MXVwRHJTUWNFR2RrTENndkdCRFVLSGFaV2RKU1J0b1c0T3hsTlVmT2VVMEhFa3QyNFRqd3JXMDhlWERqbW1EbnFZamhQaGVlVkpOTVAyZTArS2o1bDNuY1RXUEQvYVM4SHRaVWRnZ3BVOEw5WTh2ZzZUbDE0M2RaYWVQUUVqK0ZIZ2htUmVJa1JvSjJHVC9oWEZwMTdwMGxUVGxjamRSdi96VS9ZdnRwN0YwSkw4dGprTXF5MUFsNXhaWURXWnpuYW1LZE1VVDcxaWtNRlZIT1ZSZ0s0TCttZkxHakEzckhUL2hUV1E2RWVudFFtV3d2MSt3RzhmdlNoQkw0OFl3SUZDVzAyVnhEL3FkSmpnY0xHSjNLQjl4eE8ySUJHbzk5YlQyRDF4TFhnbnU1b2RMV01JQjNyVVIyaEtKV1JKSStoYU9EWGdFOHgrdnpIak1wUWprdjBVZDBUZEwxL1VMbkxrVzBySWlrc1JRdnRXTlhmSmUzM01uTXgrUCtjUTh3dnBDYnRjTFpWVmxucHFSbWZpTitZSzlzdHZaUzBSS09pMTBXZFIydEpwWU9VaS90SjRkUS91N2VyWVVybXUvb25WYmUwTThQOHc0Q3VEeGh5RUMzczFHazR3cHBlOVNxWmdNMk9wNEZhUkJ6dm03b3hNZzI3Um5nWjZCZEs1SkJsRFk0U1ZYbTVZeEdrS011cFRqWE1vOThwU240bXhscjVvNE1VMFlLc3JVV0VOQk0rTVBVS2IyclJScTB5eXkweHNudnIzM2hyOU9JbFJqWVlyMDZNaUdITTVZTEt4c0ptNzNZaXZPaFpLQXdoV0VIU0E2dVo3ZEN2QSIsIk1JSUdGekNDQS8rZ0F3SUJBZ0lCQVRBTkJna3Foa2lHOXcwQkFRc0ZBRENCc0RFWU1CWUdBMVVFQ2hNUFJqVWdUbVYwZDI5eWEzTWdTVzVqTVNFd0h3WURWUVFMRXhoR05TQkRaWEowYVdacFkyRjBaU0JCZFhSb2IzSnBkSGt4SFRBYkJna3Foa2lHOXcwQkNRRVdEbkp2YjNSQWJHOWpZV3hvYjNOME1SQXdEZ1lEVlFRSEV3ZFRaV0YwZEd4bE1Rc3dDUVlEVlFRSUV3SlhRVEVMTUFrR0ExVUVCaE1DVlZNeEpqQWtCZ05WQkFNVEhVWTFJRkp2YjNRZ1EyVnlkR2xtYVdOaGRHVWdRWFYwYUc5eWFYUjVNQjRYRFRFM01UQXpNVEl5TVRRMU9Wb1hEVEkzTVRBeU9USXlNVFExT1Zvd2dZUXhDekFKQmdOVkJBWVRBbFZUTVFzd0NRWURWUVFJRXdKWFFURVlNQllHQTFVRUNoTVBSalVnVG1WMGQyOXlhM01nU1c1ak1SNHdIQVlEVlFRTEV4VkRaWEowYVdacFkyRjBaU0JCZFhSb2IzSnBkSGt4TGpBc0JnTlZCQU1USlVZMUlFbHVkR1Z5YldWa2FXRjBaU0JEWlhKMGFXWnBZMkYwWlNCQmRYUm9iM0pwZEhrd2dnSWlNQTBHQ1NxR1NJYjNEUUVCQVFVQUE0SUNEd0F3Z2dJS0FvSUNBUUNnL3VMaXU2QmJ6SWZabmVob2FCZXBMVlZRSWVFZ0NVUHhnNmlITkFOdmxSQzNGVEVscmlMSURMSjN6QWt0ZGQzQjFDU3R0RzhzUzR6M1RLbU4xK0MxR1hKUlVaMlRsUFJTYVBCSWhQczN4R0ZSZ3dCVEpwVGtuWTJvWklUcGZvRGVnQUl1WmN2ZkY1cndiY3ZuZG8yU2lDYk5IRnl0RC90SWpXT0orMmE4azRUKzh0QmphQnhSeWdQU1F5Y1I2ZGNpRm8xQVJKS2ZlV1FWN0prYzBuek9kMFQ2SlloMkZqa3l6eDJFSmNhMXp4ODhldEloZlJnN1hNbzNTV0xGNlhKRW9NQkdvVGVBQW5FM29vKzdLYkJtY01ZZmNXR2t3YS9iT3JCTDRHQ0UvdTNPUzl6MHdJb1o4L0V4ZEl2d3ZYZllDckhPN1E3bVcvVEw5VmJuWFFqcVFpVXU2S1VhdzdTblAyVm5xT21XeFp5ZUtHTVBucDFDRE56bGpvOTdOVXErWUJYV05VTXJkRy9haGVtY0tvTFFqNlg5Vk5YcnY1cEUydTRIZHNUSHNYTEUrYmY0Z3ZoV1NQT29KUjA2ZDc3QzBlcHBNR21zZVlUSXBodnJGWWJPa3lVcUozUVBlaDBhbHlSRVJQd1pvN0tXWGJpV3d3VHMyWWEwSVA0bmRWeGZuUEpDQWR5THM1ZFpjQ1B3YVNaY3FLUytydUdxL05DZHB2OWM0cVFsb2c0Y2dQSmFMamR2eWhndHRIeEtGYjhnTHdlbnNFMlI1ajJFS2svZURWU01aSDdETXhBTVZDT3dBWEM3eVUvL2p6eGJNNzlvTFhKS3RHVU9xSTVMcW8xNG9CUTlHTjlqTWFkSDdRSWY5OFdVS3hvSTlqRzJiN1JWVGFWSTYzeFV1UUlEQVFBQm8yWXdaREFkQmdOVkhRNEVGZ1FVYzlibFJiMEREZEVsbWZNNHhuMEMyZnI2N2Vrd0h3WURWUjBqQkJnd0ZvQVV2dDMvNzZwTloxSXFrdWp5MWFXWUVtWnM0Ym93RWdZRFZSMFRBUUgvQkFnd0JnRUIvd0lCQVRBT0JnTlZIUThCQWY4RUJBTUNBWVl3RFFZSktvWklodmNOQVFFTEJRQURnZ0lCQUdnWGhkRmFMdnFZeXpCVHNjMmpyZkpXdm53d1F6dHdraysrUjJ2UjVTa3doeTFrZTUrZnljbWFpd0VSdE91cXFqcTBwSnBGSmlPNjFUMHdsbS92RjJIcXNNTWlidk5nclNDdkd1ckd5Q2RWVEthaFlOS3FIV3NldmhobnFqb0dXU2xtN2hnVno1d3RHUW95SW1KTWEzK3FGdk10T1pTRnBIelNsdGVpbkx1Y1ByQTRFRXVUTmgxUmpSTm1xN0owb0FsMytQRzViSzVEcHlTT2g0algxMTlHN1A5VmhYK2FMVmFuZ1lpOVprQkpnbXg0dG1zZzdDYXFnN1JGMHRJc25UZGFkOXVJK1dLdHkvdnNYRG50Yjh6em9uVGc1OUJoVzN6TWNUMXA2WHV0ejRXeUMwQkhlY3VscSs4THRMTzBHMkR4eHplaWsvVjlaMDNtT1c4YnNjamtQaDVHY1h0d1RkU1ppeWgxZXdHdHlSMEpjajZ2WXFCTGtYUXRmWDVKRVJ1Q3VGY2IxNU5FMU1yM1Y5MWtkSnMxV1BQWTdmY3dnUFZFZEJDYTRZby9Gcnd6b0t1WXFRSUU4am5MRVgrWU9BY1M4VlMxZXVyUFJsN3Y1WlpTTVUyUm5hY3ZYTDlUSi9XazMyS2dVQ09MankyTzNNbWFQWkxuYXNnRFZRR1hPZFA0UTJwcDdUUndqdlIzR0p2TENGUXR2S0JPWk8zNUVodkYwQXdBeGk1UG1Ud1NMM2szemRZbFlBREl5eW8xWU1oaVMvRlF1ZW8wNmR0eVNoc29TUHRtbzdKdGh1czl4S3hveVFWaWgxMVVkRGllUjlaZGlrTlJYODA1dzFqYzVPMERXRmtxOUFLRHhMWUtVa0UvTXh1dlh6WGxzOVJGSFN3S012emZ4YTByIl0sInVzZSI6InNpZyJ9XX0sImVudGl0bGVtZW50Ijp7ImNvbXBsaWFuY2UiOnsiZGlnaXRhbEFzc2V0Q29tcGxpYW5jZVN0YXR1cyI6InZhbGlkIiwiZGlnaXRhbEFzc2V0RXhwaXJpbmdTb29uIjpmYWxzZSwiZGlnaXRhbEFzc2V0T3V0T2ZDb21wbGlhbmNlRGF0ZSI6IiIsImRpZ2l0YWxBc3NldERheXNSZW1haW5pbmdJblN0YXRlIjpudWxsLCJlbnRpdGxlbWVudEV4cGlyeVN0YXR1cyI6InZhbGlkIiwiZW50aXRsZW1lbnRDaGVja1N0YXR1cyI6InZhbGlkIiwidGVsZW1ldHJ5U3RhdHVzIjoidmFsaWQiLCJ1c2FnZUV4Y2VlZGVkU3RhdHVzIjoidmFsaWQifSwiZW50aXRsZWRGZWF0dXJlcyI6W3siZmVhdHVyZVJlbWFpbiI6NTIwLCJmZWF0dXJlVXNlZCI6NDgwLCJlbnRpdGxlZEZlYXR1cmVJZCI6IjhmYWNmOGNjLWM5Y2MtNDc0Ny04NWE0LTNmYzc4MGUyNWFjOCIsImZlYXR1cmVGbGFnIjoic3BrX2NsdXN0ZXJfa3J1IiwiZmVhdHVyZVBlcm1pdHRlZCI6MTAwMCwiZmVhdHVyZVZhbHVlVHlwZSI6ImludGVncmFsIiwiZmVhdHVyZVVubGltaXRlZCI6ZmFsc2V9XSwiZW50aXRsZW1lbnRNZXRhZGF0YSI6eyJlbnRpdGxlbWVudEV4cGlyeURhdGUiOiIyMDI1LTA1LTEyVDAwOjAwOjAwLjAwMFoiLCJlbmZvcmNlbWVudEJlaGF2aW9yIjoidmlzaWJpbGl0eSIsIm9yZGVyVHlwZSI6InBhaWQiLCJlbnRpdGxlbWVudE1vZGVsIjoiYWdncmVnYXRlZCIsImV4cGlyaW5nU29vbk5vdGlmaWNhdGlvbkRheXMiOjUsIm5vbkNvbnRhY3RQZXJpb2RIb3VycyI6MC4xLCJncmFjZVBlcmlvZERheXMiOjAuMDAxLCJlbmZvcmNlbWVudFBlcmlvZERheXMiOjAuMDAxLCJub25GdW5jdGlvbmFsUGVyaW9kRGF5cyI6MC4wMDEsInRlbGVtZXRyeUZyZXF1ZW5jeSI6MSwiY29tcGxpYW5jZUVuZm9yY2VtZW50cyI6WyJlbnRpdGxlbWVudCJdLCJjb21wbGlhbmNlU3RhdGVzIjp7ImRldmljZS10d2luIjpbImluLWdyYWNlLXBlcmlvZCIsImluLWVuZm9yY2VtZW50LXBlcmlvZCIsIm5vbi1mdW5jdGlvbmFsIl0sImVudGl0bGVtZW50IjpbImluLWdyYWNlLXBlcmlvZCIsImluLWVuZm9yY2VtZW50LXBlcmlvZCIsIm5vbi1mdW5jdGlvbmFsIl0sInRlbGVtZXRyeSI6WyJpbi1ncmFjZS1wZXJpb2QiLCJpbi1lbmZvcmNlbWVudC1wZXJpb2QiLCJub24tZnVuY3Rpb25hbCJdLCJ1c2FnZSI6WyJpbi1ncmFjZS1wZXJpb2QiLCJpbi1lbmZvcmNlbWVudC1wZXJpb2QiXX19LCJzdWJzY3JpcHRpb25NZXRhZGF0YSI6eyJwcm9ncmFtTmFtZSI6ImxpbWl0LWVuZm9yY2UiLCJwcm9ncmFtVHlwZURlc2NyaXB0aW9uIjoibGltaXQtZW5mb3JjZSIsInN1YnNjcmlwdGlvbklkIjoiU1VCLTcyZGEyZjJlLWM1ZGUtNDJiZC05MTZlLTQ2ZDg1YjI3N2FmYyIsInN1YnNjcmlwdGlvbkV4cGlyeURhdGUiOiIyMDI1LTA1LTEyVDAwOjAwOjAwLjAwMFoiLCJzdWJzY3JpcHRpb25Ob3RpZnlEYXlzIjoiMzAifSwidGVuYW50TWV0YWRhdGEiOnsiZW50aXRsZW1lbnRJZCI6IjU4YTdmMTg1LTZjYzItNGVlNC1iOWM3LTBlZTVjZGY4MWZkNSJ9fX0.NsauuG6K-ERh40lZEkUuDnP6lGJbCWVhzBxBRwAmiVDmmBPdsT_WrtVZFQsbB9Tx1QgRbu8N1Ojtc7qAel82QWqXQODk4CRVmuqQ_isoSboZ5e1wOgr-Koj6UFpNeLJ5ee4wkdumVBGqIZkrHmLCzZqPey2c7eM_xTMGC2I7GhaPBoOYVaypYfSWcPB4amekrhvso6VMAa3nc6dp3lWNrHQbK6U1RA4MKBXMmUuWfCuSc36do_7wVJIUQAEMsdlwiLV1XbEtVy9b2uLInioaMNMTjTCzsoHdlwm0oIO6gkurK6Qh_rzXUM1c3e23lboM_be6LgpcncS_4BTJ7FmrtdxbaOMDFNHA0GZgldmOScFAczhDf6gwI-5CMTAGxCN-xnhrx9SmfZNRIVYubDBDUjj1Kh2NuhF4oEQjTsUnNDDYwHBBn_mUu8xsJmOf48opqW9DF_J4qlg0jMbyZXOsCWmoD_7HQTOnnt01PDCQ42vjVsYFN2H9h0cWfjGHXF0J_jPbrIvjsnOSgVUy8qX6ZgM-E9T5feZTMoyc11LSPfWLx5LbbCluAQTXaSI1EigVEGFfKkReVuVWkXB1yQ_gm2cPnq35c9IxecG4I49euWkp2-49JqS45BMUvdH-sPnIDuwETUj1FS6JNTzQfv4bfYYB_vTTwhstLkxJcSH1Hlo\",\"digitalAssetId\":\"9967008a-e8c2-4517-a447-bfad36e6c5b8\"}"|"ct"="spkcwc"|"v"="1.0"
"ts"="2025-04-16 16:16:26.054"|"l"="info"|"m"="Storing license status to secret"|"lt"="A"|"id"="18030-000132"|"licenseStatusSecret"="{\"Name\":\"\",\"State\":3,\"ErrCode\":0,\"ErrString\":\"\",\"OperatorAction\":\"\",\"DigitalAssetId\":\"9967008a-e8c2-4517-a447-bfad36e6c5b8\",\"LicenseExpiryDate\":\"2025-05-12T00:00:00Z\",\"EntitlementType\":\"paid\",\"IsActive\":true}"|"ct"="spkcwc"|"v"="1.0"
"ts"="2025-04-16 16:16:26.455"|"l"="info"|"m"="Status copied to ContextNone"|"lt"="A"|"id"="18030-000160"|"status"="&{context:0 Name: DigitalAssetID: EntitlementType: LicenseExpiryDate: state:{st:1 stString: ch:0xc000c3a120} err:{errCode:0 errString: operatorAction:} isActive:false}"|"context"="Initial Registration"|"ct"="spkcwc"|"v"="1.0"
"ts"="2025-04-16 16:16:26.456"|"l"="info"|"m"="Changing the error"|"lt"="A"|"id"="18030-000090"|"to"=""|"from"=""|"ct"="spkcwc"|"v"="1.0"
"ts"="2025-04-16 16:16:26.456"|"l"="info"|"m"="Changing error message"|"lt"="A"|"id"="18030-000091"|"to"=""|"from"=""|"ct"="spkcwc"|"v"="1.0"
"ts"="2025-04-16 16:16:26.456"|"l"="info"|"m"="Storing license status to secret"|"lt"="A"|"id"="18030-000132"|"licenseStatusSecret"="{\"Name\":\"\",\"State\":0,\"ErrCode\":0,\"ErrString\":\"\",\"OperatorAction\":\"\",\"DigitalAssetId\":\"\",\"LicenseExpiryDate\":\"\",\"EntitlementType\":\"\",\"IsActive\":false}"|"ct"="spkcwc"|"v"="1.0"
```

Below are statuses that may be good to check as well. The output below is what you will see when
licensing is successful. The `licensestatus` ConfigMap will also show you 

```bash
ubuntu@superjump:~$ kubectl -n f5-utils get secrets activationstatus --template={{.data.activationstatus}} | base64 -d
ACK_VERIFICATION_COMPLETE

ubuntu@superjump:~$ kubectl -n f5-utils get secrets licensestatus --template={{.data.licensestatus}} | base64 -d
{"Name":"","State":12,"ErrCode":0,"ErrString":"","OperatorAction":"","DigitalAssetId":"9967008a-e8c2-4517-a447-bfad36e6c5b8","LicenseExpiryDate":"2025-05-12T00:00:00Z","EntitlementType":"paid","IsActive":true}
```

</details>  

&nbsp;
&nbsp;


## 3.6 Setup and test ingress
We will deploy and apply it to the promo app namespace and expose it to external connections outside the K8s cluster.
We will configure a GatewayClass, Gateway, and L4Route to enable ingress from a client external to the cluster. A tmm listener will be automatically created to listen for connections on the `outside` interface based on the Gateway and L4Route configuration.

The promo app Deployment creates pods with an nginx container providing a website.



| Client1 --> | Listener --> | tmm -->     | Pod IP in promo NS |
|-------------|--------------|-------------|--------------------|
| 10.1.10.8   | 10.1.101:80  | 10.1.20.201 | 10.233.118.185     |

**Note:** Pod IP will vary, you can find yours by running `kubectl -n promo get pods -owide`.



### 3.7 Deploy app in promo namespace
We will deploy an nginx web application in the **promo** namespace and a port 80 service to make it available within the cluster.
This is the app you will access from a client outside the cluster to test.


#### 3.7.1 **ACTION:** Instantiate the promo application
Use the promo-app.yaml to deploy the application into the promo ns.

```bash
kubectl create -f ~/udf/uc-files/uc1-ingress/lab/promo-app.yaml
```

<details markdown=1>
<summary>Expand: Application YAML definition</summary>

```yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: nginx-deployment
  namespace: promo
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
      volumes:
      - name: html-config-volume
        configMap:
          name: promo-app-config
---
apiVersion: v1
kind: Service
metadata:
  name: nginx-app-svc
  namespace: promo
spec:
  ports:
  - port: 80
    targetPort: 80
  selector:
    app: nginx-tcp
```

</details>

&nbsp;
&nbsp;


### 3.8 Create Gateway to listen for 10.1.10.101:80

Creating a Gateway and L4Route in the promo namespace will trigger the creation of a Listener in the tmm configuration.


See TMM showing no Virtual Servers before the Gateway and L4Route are deployed:  

**Try it:**  
```bash
kubectl exec daemonset/f5-tmm -c debug -- tmctl -d blade virtual_server_stat -s name
```


#### 3.8.1 **ACTION:** Instantiate the promo-app-gateway.yaml
```bash
kubectl create -f ~/udf/uc-files/uc1-ingress/lab/promo-app-gateway.yaml
```

<details markdown=1>
<summary>Expand: promo-app-gateway.yaml</summary>

```yaml
apiVersion: gateway.networking.k8s.io/v1
kind: GatewayClass
metadata:
  name: f5-gateway-class
  namespace: promo
spec:
  controllerName: "f5.com/default-f5-cne-controller"
  description: "F5 BIG-IP Kubernetes Gateway"
---
apiVersion: gateway.networking.k8s.io/v1
kind: Gateway
metadata:
  name: my-l4route-tcp-gateway
  namespace: promo
spec:
  addresses:
  - type: "IPAddress"
    value: 10.1.10.101
  gatewayClassName: f5-gateway-class
  listeners:
  - name: nginx
    protocol: TCP
    port: 80
    allowedRoutes:
      kinds:
      - kind: L4Route
        group: gateway.k8s.f5net.com
---
apiVersion: gateway.k8s.f5net.com/v1
kind: L4Route
metadata:
  name: l4-tcp-app
  namespace: promo
spec:
  protocol: TCP
  parentRefs:
  - name: my-l4route-tcp-gateway
    sectionName: nginx
  rules:
  - backendRefs:
    - name: nginx-app-svc
      namespace: promo
      port: 80
```

</details>



<details markdown=1>
<summary>Expand: Details about the Gateway/L4Route YAML definitions</summary>

#### Components in Gateway YAML

| **Resource**      | **Property**                | **Description**                                                                 |
|--------------------|-----------------------------|---------------------------------------------------------------------------------|
| **GatewayClass**   | `name`                     | `f5-gateway-class`: The name of the GatewayClass resource.                     |
|                    | `namespace`                | `promo`: The namespace (optional; GatewayClass is cluster-wide).                 |
|                    | `controllerName`           | `f5.com/default-f5-cne-controller`: Specifies the controller for this GatewayClass.|
|                    | `description`              | "F5 BIG-IP Kubernetes Gateway": Clarifies its role or purpose.                 |
| **Gateway**        | `name`                     | `my-l4route-tcp-gateway`: Name of the Gateway instance.                        |
|                    | `namespace`                | `promo`: The namespace for the Gateway.                                          |
|                    | `addresses`                | `10.1.10.101`: IP address used for the gateway traffic endpoint.               |
|                    | `gatewayClassName`         | `f5-gateway-class`: Links the Gateway to the specified GatewayClass.           |
|                    | `listeners`                | Listens on `TCP`, port `80`, and allows route types of `L4Route`.              |
| **L4Route**        | `name`                     | `l4-tcp-app`: Name of the L4Route resource.                                    |
|                    | `namespace`                | `promo`: The namespace for the L4Route.                                          |
|                    | `protocol`                 | `TCP`: Protocol used for the L4Route.                                          |
|                    | `parentRefs`               | Refers to `my-l4route-tcp-gateway` (specifically the `nginx` section).         |
|                    | `rules.backendRefs.name`   | Links traffic to `nginx-app-svc`.                                              |
|                    | `rules.backendRefs.port`   | Specifies the backend service's port as `80`.                                  |

<details markdown=1>
<summary>Expand: More promo-app-gateway.yaml details</summary>
### Detailed Breakdown

#### 1. **GatewayClass**
```yaml
apiVersion: gateway.networking.k8s.io/v1
kind: GatewayClass
metadata:
  name: f5-gateway-class
  namespace: promo
spec:
  controllerName: "f5.com/default-f5-cne-controller"
  description: "F5 BIG-IP Kubernetes Gateway"
```
- **Purpose**: Defines the **GatewayClass**, which provides a templated abstraction for Gateways, linking them to a specific controller (here, the F5 BIG-IP Gateway Controller).
- **Fields**:
  - `name`: Unique name for the GatewayClass (`f5-gateway-class`).
  - `namespace`: Specified as `promo` (though technically optional because GatewayClass is cluster-scoped).
  - `controllerName`: Declares the F5 controller managing this GatewayClass. Here, it must be `f5.com/default-f5-cne-controller`
  - `description`: A human-readable note about the GatewayClass.

#### 2. **Gateway**
```yaml
apiVersion: gateway.networking.k8s.io/v1
kind: Gateway
metadata:
  name: my-l4route-tcp-gateway
  namespace: promo
spec:
  addresses:
  - type: "IPAddress"
    value: 10.1.10.101
  gatewayClassName: f5-gateway-class
  listeners:
  - name: nginx
    protocol: TCP
    port: 80
    allowedRoutes:
      kinds:
      - kind: L4Route
        group: gateway.k8s.f5net.com
```
- **Purpose**: Represents a specific Gateway instance, which handles external traffic and routes it based on the given GatewayClass.
- **Fields**:
  - `name`: `my-l4route-tcp-gateway`: Identifies the Gateway.
  - `namespace`: `promo`: Ensures the resource is in the appropriate namespace.
  - `addresses`: Assigns the external IP `10.1.10.101` for client connections.
  - `gatewayClassName`: Links the Gateway to the `f5-gateway-class`.
  - `listeners`: Listens for `TCP` traffic on port `80` with the name `nginx` and allows routing of `L4Route` objects.

#### 3. **L4Route**
```yaml
apiVersion: gateway.k8s.f5net.com/v1
kind: L4Route
metadata:
  name: l4-tcp-app
  namespace: promo
spec:
  protocol: TCP
  parentRefs:
  - name: my-l4route-tcp-gateway
    sectionName: nginx
  rules:
  - backendRefs:
    - name: nginx-app-svc
      namespace: promo
      port: 80
```
- **Purpose**: Defines **L4 routing rules** for handling TCP traffic and forwarding it to backend services.
- **Fields**:
  - `name`: `l4-tcp-app`: Name of the L4Route resource.
  - `namespace`: `promo`: Operates within the `promo` namespace.
  - `protocol`: `TCP`: Specifies the protocol as TCP.
  - `parentRefs`: References the Gateway `my-l4route-tcp-gateway` under the `nginx` listener.
  - `rules`:
    - `backendRefs`: Specifies the backend service (`nginx-app-svc`) in the `promo` namespace and directs traffic to port `80`.


### Summary
This YAML defines a complete configuration for routing external TCP traffic to an internal Kubernetes service (`nginx-app-svc`) using the F5BNK as the gateway. The setup includes a `GatewayClass` for the F5 controller, a specific `Gateway` bound to an external IP and configured for TCP traffic on port 80, and a `L4Route` to match rules for forwarding traffic to the backend service. The resources are all scoped within the `promo` namespace.
</details>

</details>

Now have a look at the Virtual Server created by running a non-interactive shell in the debut utility to run tmctl:  

**Try it:**  

```bash
kubectl exec daemonset/f5-tmm -c debug -- tmctl -d blade virtual_server_stat -s name
```

<details markdown=1>
<summary>Expand: Example output showing Listener name</summary>  

```bash
ubuntu@superjump:~/udf$ kubectl exec daemonset/f5-tmm -c debug -- tmctl -d blade virtual_server_stat -s name
name
-------------------------------------------------
promo-my-l4route-tcp-gateway-10.1.10.101-nginx-vs
```  

</details>  


&nbsp;
&nbsp;

### 3.9 **ACTION** Test with client1 10.1.10.8 to 10.1.10.101:80

| Component | IP   |
| --------- | ---- |
| Client1   | 10.1.10.8 |
| Listener  | 10.1.10.101:80 |
| outside   | 10.1.10.201  (self-IP) |
| inside    | 10.1.20.201  (self-IP) |
| App pod   | 10.233.118.xxx  - *This will be unique in your lab* |

To test this setup we can log into **Client1** host in UDF and make some requests to the application.  

**Try it:**  

```bash
curl 10.1.10.101
```

We can use this **tmctl** non-interactive command to exec into the debug utility and run **tmctl** to see tmm Virtual Server stats increment:

**Try it:**  

```bash
kubectl exec daemonset/f5-tmm -c debug  -- tmctl -d blade virtual_server_stat -s name,clientside.max_conns,clientside.tot_conns -w 160
```

### 4. Tcpdump TMM pod `debug` container

In the tmm debug container:
- a capture on the `outside` will see client side of request
- a capture on `inside` will see server-side
- a capture on 0.0 will see both

##### Generate traffic by making requests from **Client1**:
   
**Try it:**  

```bash
curl 10.1.10.101
```

From the `debug` container in the f5-tmm pod, you can watch packets using tcpdump. You can enter
the debug container from f5-tmm.

```bash
kubectl exec -it daemonset/f5-tmm -c debug  -- bash
```

##### See captures on both client and server side  

Once you are in the debug container, you can run the `tcpdump` commands.

**Try it:**  

```bash
tcpdump -s0 -ni 0.0 port 80
```

##### Client-side capture  

**Try it:**  

```bash
tcpdump -s0 -ni outside port 80
```
##### Server-side capture:

**Try it:**  

```bash
tcpdump -s0 -ni inside port 80
```

##### Capture with hostname resolsolution

Interested inseeing a capture with hostname resolution enabled in tcpdump? You can see the K8s dns names.
This is the same server-side as above but without the `-n` option.

**Try it:**  

```bash
tcpdump -s0 -i  0.0 port 80
```

### 5. Use `bdt_cli route` to view route changes related to application pods

First, let get the IP address the the application pod:

**Try it:**  

```bash
kubectl -n promo get po -o jsonpath="{.items[*].status.podIP}"
```  

Then, have a look at the current routes by running `bdt_cli route` on TMM:  

**Try it:**  

```bash
kubectl exec daemonsets/f5-tmm -c debug -- bdt_cli route
```  

If the application is scaled there will be an entry for each new IP resulting from the pods.  

*Scale deployment:*  
Lets scale the deployment ad see the new entries coresponding to the new pod IP addresses:  

**Try it:**  

```  
kubectl -n promo scale deployment nginx-deployment --replicas 12
```

Look at route entries
**Try it:**  

```bash
kubectl exec daemonsets/f5-tmm -c debug -- bdt_cli route
```  
  
Lets scale the deployment back to one pod.  

**Try it:**  

```  
kubectl -n promo scale deployment nginx-deployment --replicas 1
```
---  

### 6. Watch f5-cne-controller logs during application scale
In this section opem two sessions to **Super Jumphost**. One to follow the *f5-cne-controller** logs and the other to run kubectl commands in.  

In sessio one, watch the logs for the **f5-cne-controller** pod:

**Try it:**

```  
kubectl logs -f deployments/f5-cne-controller

```

In session two, get the current pod IP for the promo application so you can look for it later in the logs

**Try it:**  

```  
kubectl -n promo get po -o wide
```  

Now scale the delployment by set `--replicas 0` to terminate the one pod in the application

**Try it:**  

```
kubectl -n promo scale deployment nginx-deployment --replicas 0 
```  

Go back to the **Super Jumphost** session one, and observe what is logged relating to the IP address of the pod that got removed when scaling to zero.

<details markdown=1>
<summary>Example removing 10.233.118.154</summary>  
The first message related to the IP of the removed pod is a error message:

```
"ts"="2025-04-13 18:06:02.108"|"l"="error"|"m"="Error getting vtep IP: Vxlan manager could not get VtepMac for 10.233.118.154's node."|"lt"="A"|"pod"="f5-cne-controller-7d896cff88-btwp2"|"ct"="f5-controller"|"v"="1.0"

```
</details>  

Scale up and see new logs:
On **Super Jumphost** session Two:

Keep the session one following the logs and in the other session scale the deployment to one:

**Try it:**  

```
kubectl -n promo scale deployment nginx-deployment --replicas 1
```  

Get the IP of the new pod:

**Try it:**  

```  
kubectl -n promo get po -o wide
```  

Look a new related log entries:
On **Super Jumphost**:

Set variable and grep the f5-cne logs:  

Manually set variable for IP address:

**Try it:**  

```   
pod_ip=<promo_pod_ip>
```  

Find IP in the logs:  

**Try it:**  

```  
kubectl logs deployments/f5-cne-controller | grep "$pod_ip"

```  

<details markdown=1>
<summary>Example adding 10.233.118.156</summary>  
The first message related to the IP of the removed pod is a error message, same as removing the pod:

```
"ts"="2025-04-13 19:09:16.336"|"l"="error"|"m"="Error getting vtep IP: Vxlan manager could not get VtepMac for 10.233.118.156's node."|"lt"="A"|"pod"="f5-cne-controller-7d896cff88-btwp2"|"ct"="f5-controller"|"v"="1.0"
```
</details>  


### 7. Watching stats using large amount of requests

We can send a large amount of requests using [`ab`](https://httpd.apache.org/docs/2.4/programs/ab.html) on **Client1**.

***Send a larger amount of requests:**
```bash
ab -n 99999 -c 300 http://10.1.10.101/
```


<details markdown=1>
<summary>Example: tmctl -d blade virtual_server_stat -s name,clientside.tot_conns,serverside.tot_conns -w 100</summary>

```bash
kubectl exec  daemonset/f5-tmm  -c debug  --  tmctl -d blade virtual_server_stat -s name,clientside.max_conns,clientside.tot_conns,serverside.tot_conns -w 100
```
</details>


</details>

---

*End of UDF Ingress interactive lab*

## Cleanup

Now to cleanup this environment. Run the following commands to cleanup objects that were created.
```bash
kubectl delete -f /home/ubuntu/udf/uc-files/uc1-ingress/lab/promo-app-gateway.yaml
kubectl delete -f /home/ubuntu/udf/uc-files/uc1-ingress/lab/promo-app.yaml
kubectl delete -f /home/ubuntu/udf/uc-files/uc1-ingress/lab/promo-configmap.yaml
kubectl delete -f /home/ubuntu/udf/uc-files/uc1-ingress/lab/vlan.yaml
kubectl delete -f /home/ubuntu/udf/uc-files/uc1-ingress/lab/bnk-gatewayclass.yaml
kubectl wait pods -l app=f5-tmm --for=delete --timeout=2m # Wait for f5-tmm to become Ready
kubectl delete -f /home/ubuntu/udf/uc-files/uc1-ingress/lab/network-attachments.yaml
kubectl delete ns promo
```

## Appendix:
### a. Reference to YAML files used in use-case1

- [network-attachments.yaml](../../uc-files/uc1-ingress/lab/network-attachments.yaml)
- [bnk-gatewayclass.yaml](../../uc-files/uc1-ingress/lab/bnk-gatewayclass.yaml)
- [vlan.yaml](../../uc-files/uc1-ingress/lab/vlan.yaml)
- [promo-app-gateway.yaml](../../uc-files/uc1-ingress/lab/promo-app-gateway.yaml)
- [promo-app.yaml](../../uc-files/uc1-ingress/lab/promo-app.yaml)

### b. [BNK on Nvidia BlueField-3 DPU Documentation](https://clouddocs.f5.com/bigip-next-for-kubernetes/2.0.0-GA/)  
  - **Great docs!** CloudDocs is the best place to get official details about the Titan flavor of BNK.



#### Site Navigation

<!-- Next: [Use-case1-fixit Lab](../fixit/README.md)
 If fixit does not get done in time uncoment the Next that points to uc2-overview and remove current nav -->  

Next: [Use-case2-Egress Overview](../../use-case2-egress/README.md)

Previous: [Ingress Introduction/Overview](../README.md)

Top Page: [BIG-IP NEXT for Kubernetes, V2.0.0 UDF Lab Introduction-Overview](../../README.md)
