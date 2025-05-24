# BIG-IP Next for Kubernetes (BNK)
## EMEA UDF Lab Guide
 
1. [Lab Introduction](01-intro.md)  
1. [Kubernetes configuration](02-kubernetes.md)
1. [DPU configuration](03-dpu.md)
1. [BNK deployment](04-bnk.md)
1. [L4 Ingress](05-ingress.md)
1. [HTTP Ingress](06-http-ingress.md)
1. [Egress](07-egress.md)
1. [BGP Routing](08-routing.md)
1. [Troubleshooting](09-troubleshooting.md)
1. [Analytics](10-analytics.md)

## Reference
* BNK in CloudDocs(*Recommended*): [BNK on Nvidia BlueField-3 DPU Documentation](https://clouddocs.f5.com/bigip-next-for-kubernetes/2.0.0-GA/)  
    - **Great docs!** This is the best place to get official details about BNK.

## BIG-IP Next for Kubernetes, v2.0.0 GA 

BIG-IP Next for Kubernetes (BNK) runs TMM in a containerized environment. The predecessors to BNK are CNF and SPK. Currently, we have 3 code-bases: SPK, CNF, and BNK. They plan to merge into one common code-base known as BIG-IP Next for Kubernetes (BNK). The internal F5 code-name 'Titan' refers explicitly to the ARM flavor of BNK, intended to run on Nvidia BlueField-3 DPU systems.

Offloading networking tasks to the DPU, conserves CPU resources in the cluster for applications and GPU-related workloads. Only the data-plane (TMM) runs on the DPU cards - the Control Plane functions still run on other CPU/x86 nodes.

### What makes up the System we call BNK?
*Note this section: Links and quotes are from F5 BNK official documentation on CloudDocs: [BNK on Nvidia BlueField-3 DPU Documentation](https://clouddocs.f5.com/bigip-next-for-kubernetes/2.0.0-GA/)  

#### [BIG-IP Next for Kubernetes Software Images](https://clouddocs.f5.com/bigip-next-for-kubernetes/2.0.0-GA/software-images.html#)

The Big-IP Next for Kubernetes manifest file, Helm charts, Docker images, and other utilities are available via the [Artifacts via F5 Artifact Registry (FAR)](https://clouddocs.f5.com/bigip-next-for-kubernetes/2.0.0-GA/far.html). For more information, see Artifacts via F5 Artifact Registry (FAR). The following table provides a description of the software images included in this software release.

---

#### [Labels and taints](https://clouddocs.f5.com/bigip-next-for-kubernetes/2.0.0-GA/node-label.html)  
> During the installation of BIG-IP Next for Kubernetes, the data plane components will be installed on cluster nodes that carry the ‘f5-tmm’ label. To ensure the successful installation of data plane components on one or more NVIDIA BlueField-3 DPU cluster nodes, we need to identify the desired nodes and ensure that they have the ‘f5-tmm’ label applied.

---

#### [Cert Manager](https://clouddocs.f5.com/bigip-next-for-kubernetes/2.0.0-GA/cert-manager.html)  
>Cert Manager generates certificates and keys to enable Zero-trust encrypted communication between pod workloads in Kubernetes. For this setup, we recommend an open-source version of Cert Manager optimized for the ARM architecture.  

---

#### [Cluster Wide Controller](https://clouddocs.f5.com/bigip-next-for-kubernetes/2.0.0-GA/cwc-certificate.html)
>The BIG-IP Next for Kubernetes Cluster Wide Controller (CWC) enables BIG-IP Next for Kubernetes software licensing and billing capabilities. Once the BIG-IP Next for Kubernetes software is installed and licensed, the CWC collects and reports software usage telemetry statistics based on the number of BIG-IP Next for Kubernetes CRs used by the licensed BIG-IP Next for Kubernetes Controller instances in the cluster. BIG-IP Next for Kubernetes uses F5’s flexible consumption software licensing model, billing only for the BIG-IP Next for Kubernetes features used. Users can now install all F5 Use Case Custom Resource Definitions (CRDs) by following the instructions in the Install F5 Use Case Custom Resource Definitions section.  

---

#### [Storage Class](https://clouddocs.f5.com/bigip-next-for-kubernetes/2.0.0-GA/bnk-storage-class.html)
>F5 recommends creating a [Kubernetes Storage Class](https://kubernetes.io/docs/concepts/storage/storage-classes/) using Network File System (NFS) with ReadWriteMany (RWX) access mode. This recommendation exists because TMMs and Observer pods, which collect and aggregate metrics across all TMM pods, always run on separate nodes. Due to this distributed architecture, using local storage is not practical.
>
>The [F5 Lifecycle Operator (FLO)](https://clouddocs.f5.com/bigip-next-for-kubernetes/2.0.0-GA/bnk-f5-lifecycle-operator.html) automatically defines the Persistent Volume Claim (PVC) with RWX access and its associated naming, after which Kubernetes dynamically creates the Persistent Volume (PV) using the available storage classes. These persistent volumes ensure important data such as core dumps, stats, and other essential files are consistently available—even across pod reboots or node restarts.

---

#### [BIG-IP Next for Kubernetes License](https://clouddocs.f5.com/bigip-next-for-kubernetes/2.0.0-GA/spk-cluster-license.html)  
>The BIG-IP Next for Kubernetes software requires a valid license to process the application traffic using [BIG-IP Next for Kubernetes CRs](https://clouddocs.f5.com/bigip-next-for-kubernetes/2.0.0-GA/spk-custom-resources.html). Once the [BIG-IP Next for Kubernetes CWC](https://clouddocs.f5.com/bigip-next-for-kubernetes/2.0.0-GA/spk-cluster-license.html#spk-cwc-deploy.md) obtains a valid license, it begins collecting and reporting monthly usage summary of the BIG-IP Next for Kubernetes CRDs and telemetry statistics for the cluster. BIG-IP Next for Kubernetes uses F5’s flexible consumption software licensing model, billing only for the BIG-IP Next for Kubernetes features used.
>
> Note: BIG-IP Next for Kubernetes Licensing applies to the cluster level, and is performed after installing BIG-IP Next for Kubernetes.

---

#### [F5 Lifecycle Operator (FLO)](https://clouddocs.f5.com/bigip-next-for-kubernetes/2.0.0-GA/bnk-f5-lifecycle-operator.html)  
>F5 Lifecycle Operator (FLO) is a life cycle management operator that manages BNK pods and deployments as Kubernetes resources. By leveraging the [BnkGatewayClass custom resource (CR)](https://clouddocs.f5.com/bigip-next-for-kubernetes/2.0.0-GA/bnk-gatewayclass-parameters.html), FLO seamlessly deploys these resources to the desired state, including component versions and configurations such as TMM, TODA, BGP, and the OpenTelemetry collector.
>
>FLO streamlines the installation, upgrading, and uninstallation processes for BNK, requiring minimal user input. Upon application of the BnkGatewayClass CR, FLO effectively deploys all necessary BNK pods by instantiating a CR for each component, such as CWC, F5 Ingress, DSSM, and TMM. Furthermore, FLO continuously monitors the BnkGatewayClass CR, automatically redeploying any modified configurations to ensure optimal performance.
>
> Before applying the BnkGatewayClass CR, ensure that you deploy the Gateway API CRDs and BNK CRDs. This guarantees the readiness of BNK to monitor any customer-deployed use case CRs post-installation. It should be noted that CRDs are cluster-scoped resources and can be deployed either before or after the installation of FLO.

---  

#### [Custom Resource Definitions](https://clouddocs.f5.com/bigip-next-for-kubernetes/2.0.0-GA/bnk-install-f5crds.html)  
>The F5 BIG-IP Next for Kubernetes Custom Resource Definitions (CRDs) extend the Kubernetes API, enabling the Traffic Management Microkernel (TMM) to be set up using Custom Resources (CRs). F5 BNK CRDs are cluster-scoped and available to all namespaces. [List of F5 BNK use-case CRD helm charts and supported versions](https://clouddocs.f5.com/bigip-next-for-kubernetes/2.0.0-GA/bnk-install-f5crds.html)  

---  

#### [Gateway API CRD](https://clouddocs.f5.com/bigip-next-for-kubernetes/2.0.0-GA/bnk-install-gatewayapi-crds.html)  
>The BNK supports the [Kubernetes GateWay API](https://gateway-api.sigs.k8s.io/) open source standards and utilize its route resources such as HTTPRoute and GRPCRoute to configure BNK to route Ingress traffic. GatewayClass users must set up BNK controller (f5-cne-controller) in GatewayClass. This will make BNK controller recognize the GatewayClass and set up the TMM accordingly, see [Gateway](https://clouddocs.f5.com/bigip-next-for-kubernetes/2.0.0-GA/bnk-install-gatewayapi-crds.html#).    

---  

#### [BIG-IP Next for Kubernetes](https://clouddocs.f5.com/bigip-next-for-kubernetes/2.0.0-GA/bnk-install-bnk.html)  

>The BIG-IP Next for Kubernetes is deployed through the application of the BnkGatewayClass CR, which allows users to specify the desired state of the BIG-IP Next for Kubernetes cluster. The F5 Lifecycle Operator (FLO) utilizes this BnkGatewayClass CR as an input file to instantiate the BIG-IP Next for Kubernetes component CRs, which deploy the necessary BIG-IP Next for Kubernetes pods with predefined configurations. At the same time, the IPAM Operator utilizes the IPAM Controller CR, created by FLO, as an input file to deploy the IPAM Controller. For information on the bnkgatewayclass spec parameters featured in this example, or for a comprehensive list of available parameters that a user can use to define the desired state of BIG-IP Next for Kubernetes, see [bnkgatewayclass CRD parameters](https://clouddocs.f5.com/bigip-next-for-kubernetes/2.0.0-GA/bnk-gatewayclass-parameters.html).   

---

### How does this do what it does?  

A simplified version of how BNK works is that when you instantiate the BnkGatewayClass custom resource (CR), among other objects, it will spin up F5-TMM pods that are part of a daemon set, and an F5-CNE-Controller pod. In the example of an Ingress setup, the f5-cne-controller (pod) will recognize the GatewayClass.  Creating a new Gateway object will prompt the f5-cne-controller to update the TMM configuration to process the traffic the configured gateway accepts, routing it to the application pod. In other words, you create a gateway in a namespace. The f5-cne-controller will register the change and configure TMM to handle the connection.   

We will cover both ingress and egress in the labs.

---  

&nbsp;
&nbsp;



#### Navigation
Next: 1. [Introduction](01-intro.md)  
Lab Guide [Table of Contents](00-overview.md)

# 1. Lab Introduction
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

<details>
<summary>SECTION SUMMARY</summary>
1. Introduction<br>
    - start lab<br><br>  
    - lab-script.sh - client, router config<br>
    - bash 010-deploy-jumphost-conf.sh
    - bash 020-deploy-client-conf.sh
    - NFS
2. Kubernetes configuration<br>
    - label nodes
    - deploy Cert Manager<br><br> 
3. DPU configuration<br>
    030 --> bash ~/udf-cne/bnk-2.0.0-ga/create-internal-links.sh
    - set up DPU networking<br><br>
4. BNK deployment<br>
    - Deploy FLO<br>
    - Deploy BNKgateway class<br><br>
5. L4 Ingress<br>
    - Deploy Red Gateway, App<br><br>
6. HTTP Ingress<br>
    - Deploy Blue gateway, App<br><br>
7. Egress<br>
    - Deploy egress, SNAT<br><br>
8. BGP Routing<br>
    - Deploy Zebos<br><br>
9. Analytics<br>
    - Deploy Prometheus, Grafana<br><br>
10. Troubleshooting<br>
    - QKView<br>
    - Logs<br><br>

</details>

## 1.1 Overview

In these labs, we will demonstrate how to configure **Big-IP for Kubernetes 2.0.0 GA** to handle ingress and egress traffic. BNK will be configured to behave as a full proxy, load-balancing traffic from external clients to services within the Kubernetes cluster.

## 1.2 Prerequisites for labs

### 1.2.1 Start the UDF
BNK K8s lab blueprint :
[EMEA UDF BNK lab](https://udf.f5.com/b/3f0450b2-509d-4844-820b-72222208ea35)

Follow the link above, deploy, and then start this Blueprint. Starting the lab can take approximately 10 minutes.

### 1.2.2 UDF Environment
![lab diagram](images/lab-diagram.png)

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

#### 1.2.2.1 Preinstalled components

<details markdown="1">
<summary>Expand: Expand to see the components of the lab that have bee pre-configured.</summary>

The lab blueprint includes a Kubernetes cluster that has been deployed with the default settings, with the addition of Multus.

- Container Network Interface [CNI](https://www.cni.dev/) plugins
    - [Calico](https://docs.tigera.io/calico/latest/about) to handle the default k8s networking
- Container Network Interface (CNI)) - [Multus](https://github.com/k8snetworkplumbingwg/multus-cni/blob/master.md) installed to allow multiple interfaces to pods



1. Patch `felixconfiguration` to configure Calico CNI to allow VXLAN from **f5-tmm** exposed self-ips:  

    ```bash
    kubectl patch felixconfiguration default --type='merge' -p='{"spec": {"externalNodesList": ["10.1.20.201"]}}'
    ```

    - [Calico](https://docs.tigera.io/calico/latest/about) and [Multus](https://github.com/k8snetworkplumbingwg/multus-cni) are installed
</details>


### 1.2.3 Capture the Flag

In another browser window, connect to the **Capture the Flag** challenge for various questions as you progress through the labs.  

```bash
https://ctf.secure-demo.net
```

**Please request a user-name and password if you have not been provide with one**

## 1.3 Lab Environment Configuration

### 1.3.1 Log into UDF Host Jumphost

#### Setup Instructions
1. Access the UDF Lab:
   [EMEA UDF BNK lab](https://udf.f5.com/b/3f0450b2-509d-4844-820b-72222208ea35)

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

2. SSH into the **Jumphost** using the UDF interface.


**Important:**  If using WebShell, make sure you are logged in as "ubuntu" and not "root". If necessary `su` into the "ubuntu" user:
```bash
su -l ubuntu
```



### 1.3.2 Configure the Environment

Run the following scripts to get the latest configuration files. This pulls updates to files in the udf-cne directory from a public repo in GitLab.

```bash
bash ~/udf-cne/reclone.sh
```

These labs includes details on configuring the Kubernetes environment to enable BNK to be deployed. If you just want to jump straight to deploying BNK, run the following script to configure the environment. This performs the configurations detailed in Sections 1, 2 and 3 of this lab guide.

```bash
bash ~/udf-cne/bnk-2.0.0-ga/scripts/deploy-environment.sh
```

**When this script has completed, jump directly to [BNK deployment](04-bnk.md) (section 4)**

The above script calls multiple bash scripts, shown below. See the links below if more details are required for each script. View the scripts in ~/my-bnk/scripts/deploy if required.

<details markdown=1><summary>021-deploy-jumphost-conf.sh</summary>
- pulls secrets (f5 repo key, JWT token, TLS certs) from a private GitLab repo, using the JumpHost SSH key for Authentication. These secrets must be created if using these configurations outside of UDF.
- adds some aliases to the Jumphost. These are not required for the lab but may be useful when using this UDF deployment for additional testing.

</details>

<details markdown=1><summary>022-deploy-client-conf.sh</summary>
- Configures Networking on Client instance

</details>

<details markdown=1><summary>023-deploy-router-conf.sh</summary>
* Configures static routes on the Access Router<br>
* Traffic foe the "red" namespace (i.e. 172.16.201.0/24) will use self-ip 10.2.201.201 as the next-hop. Typically, this is the TMM in "DPU 1" (i.e. Node 4)<br>
* Traffic foe the "blue" namespace (i.e. 172.16.202.0/24) will use self-ip 10.2.202.202 as the next-hop. Typically, this is the TMM in "DPU 5" (i.e. Node 5)<br>
* Configures BGP and BFD. This uses ECMP to load-balance traffic across all TMMs.<br>
* BGP will not be used until dynamic routing is configured on the BNK instance<br>
* **Note:** static routes have priority over routes learned from BGP and need to be deleted when testing dynamic routing.

</details>

<details markdown=1><summary>024-deploy-host-conf.sh</summary>
- Configures NFS (Network File System) on Node 1 to be used for storage by BNK.

</details>


#### Navigate to the lab YAML Files
The YAML configuration files for the lab are located on Jumphost in the path below:
```bash
cd ~/udf-cne/bnk-2.0.0-ga
```

#
#### Navigation
Next: 2. [Kubernetes configuration](02-kubernetes.md)  
Lab Guide [Table of Contents](00-overview.md)


# 2.Kubernetes Configuration 
[Main page](00-overview.md)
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

## 2.1 Configure Kubernetes

The Kubernetes cluster has been created using using Kubespray. A default configuration has been deployed, including the default Calico CNI installational.

Additionally, Multus has been enabled

If necessary, you can remove and recreate the Kubernetes cluster. Note that this will take 20-30 minutes.

```bash
# only run these scripts if you want to re-install K8s!
bash ~/udf-cne/uninstall/70-remove-cluster.sh
bash ~/udf-cne/install/70-deploy-cluster.sh
``` 


### 2.1.1 Verify Kubernetes infrastructure

Check all the Kubernetes nodes are running once the UDF Blueprint has deployed.

```bash
kubectl get nodes
``` 

Note: if any nodes are not ready, restart kubelet and containerd on that node. You can do this from the Jumphost using ssh. For example, for Node 1:

```bash
ssh node1 sudo systemctl restart kubelet
ssh node1 sudo systemctl restart containerd
``` 

Check that all nodes are now ready.

![CTF challenge](images/ctf.png)

### 2.1.2 Verify Multus configuration

Kubespray does not deploy Multus by default. It has been added to the Kubespray inventory. Verify that Multus is running.

```bash
kubectl get daemonset kube-multus-ds-amd64 -n kube-system
``` 

### Node Labels and Taints

The following commands ensure that the BNK TMMs and no other pods run on the DPU nodes:

```bash
kubectl taint node node4 dpu=true:NoSchedule
kubectl taint node node5 dpu=true:NoSchedule
kubectl label node node4 app=f5-tmm
kubectl label node node5 app=f5-tmm
```

### NFS

BNK uses Network File System (NFS) to store persistent data. In this lab, we will create NFS on the Control Plane node.

```bash
ssh node1 sudo apt update
ssh node1 sudo apt install nfs-kernel-server -y
ssh node1 sudo mkdir -p /mnt/nfs
ssh node1 sudo chown nobody:nogroup /mnt/nfs
ssh node1 "echo '/mnt/nfs  *(rw,sync,no_subtree_check,no_root_squash)' | sudo tee -a /etc/exports > /dev/null"
ssh node1 sudo exportfs -ra

helm repo add csi-driver-nfs https://raw.githubusercontent.com/kubernetes-csi/csi-driver-nfs/master/charts
helm install csi-driver-nfs csi-driver-nfs/csi-driver-nfs --namespace kube-system --set kubeletDir=/var/lib/kubelet
kubectl apply -f storageclass.yaml 
kubectl patch storageclass nfs -p '{"metadata": {"annotations":{"storageclass.kubernetes.io/is-default-class":"true"}}}'
```


### Certificate Manager

We will use an open source Certificate Manager for issuing and rotating the certificates used to secure the gRPC communication between the pods.

```bash
cat cne_pull_64.json | helm registry login -u _json_key_base64 --password-stdin repo.f5.com

kubectl apply -f https://github.com/cert-manager/cert-manager/releases/download/v1.17.0/cert-manager.yaml
helm pull oci://repo.f5.com/utils/f5-cert-gen --version 0.9.1
tar zxvf f5-cert-gen-0.9.1.tgz
chmod 755 cert-gen/gen_cert.sh
cert-gen/gen_cert.sh -s=api-server -a=f5-spk-cwc.f5-utils -n=1

kubectl create ns f5-utils
kubectl apply -f cwc-license-certs.yaml -n f5-utils
kubectl apply -f cwc-license-client-certs.yaml -n f5-utils
```

Once Certificate Manager is running, create a Cluster Issuer resource. It may take a couple of minutes. Do not continue until this command completes without error.

```bash
kubectl apply -f certmgr_cluster_issuer.yaml 
```



#
#### Navigation
Next: 3. [DPU configuration](03-dpu.md)  
Lab Guide [Table of Contents](00-overview.md)# 3. Configure DPU Networking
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

## 3.1 DPU Deployment
In production deployments, the BNK dataplane (TMM pods) run on ARM cores on the Nvidia Bluefield-3 DPU cards. Each DPU card is configured as an separate Kubernetes Node and attached to the cluster. The DPU interfaces to the CPUs within the server over the PCIe bus

### 3.1.1 Configure DPU connectivity

In this lab, we will simulate the DPU cards by deploying additional Ubuntu instances. A GRE tunnel is configured to represent the PCIe bus.

Run the following Bash script configures the required networking from the Jumphost. 
```bash
bash ~/udf-cne/bnk-2.0.0-ga/deploy/030-deploy-dpu.sh
``` 


### 3.1.2 Create network-attachments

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

#### Instantiate the network-attachments
In our definition file we define both a **external** and **internal** interface.

Use the file `network-attachments.yaml` to create networks to be used by pods. (note the DPU script above also creates these network-attachments - do not worry if the resources already exist)

```bash
kubectl create ns f5-bnk
kubectl apply -f network-attachments.yaml -n f5-bnk
kubectl annotate node node2 k8s.ovn.org/node-primary-ifaddr='{"ipv4":"10.1.20.13/24"}'
kubectl annotate node node3 k8s.ovn.org/node-primary-ifaddr='{"ipv4":"10.1.20.14/24"}'
```


**Note:** The **External** interface is attached to interface **ens6** on the "DPU" nodes; the **Internal** interface is attached to interface **br0** on the "DPU"nodes.




#
#### Navigation
Next: 4. [BNK deployment](04-bnk.md)  
Lab Guide [Table of Contents](00-overview.md)# 4. Deploy BNK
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


## 4.1 Deployment

### 4.1.1 Deploy FLO

BNK deployments are orchestrated by the F5 Lifecycle Operator (FLO). FLO is deployed using HELM. Prior to deploying FLO, we need to configure a secret to allow HELM to access the F5 Repo (FAR). Also, the CRDs must be separately deployed in the current BNK release.

All configuration is performed on the Jumphost, from the directory below:

```bash
cd ~/udf-cne/bnk-2.0.0-ga
```

** Note: By default, the BNKGatewayClass CR deployment will install the product in the ```default``` namespace. However, this approach is not recommended. Therefore, we will create the ```f5-bnk``` for BNK deployment. Ensure you configure resources in the correct namespace! **

From the Jumphost, run the following commands:
```bash
kubectl apply -f far-secret.yaml -n f5-bnk
kubectl apply -f far-secret.yaml -n f5-utils

helm upgrade --install f5-spk-crds-common oci://devrepo.f5.com/charts/f5-spk-crds-common --version 8.7.4 -f crd-values.yaml

helm upgrade --install f5-spk-crds-service-proxy oci://devrepo.f5.com/charts/f5-spk-crds-service-proxy --version 8.7.4 -f crd-values.yaml

helm upgrade --install flo oci://devrepo.f5.com/charts/f5-lifecycle-operator --version v1.7.8-0.3.37 -f flo-values.yaml -n f5-bnk
```

### 4.1.2 Deploy BNK

BNK follows the GatewayAPI specification to reduce the dependency of vendor-proprietary CRDs. These are complemented with F5-specific CRDs which add additional functionality.

Apply the following configuration to install the GatewayAPI features.

```bash
kubectl apply -f https://github.com/kubernetes-sigs/gateway-api/releases/download/v1.2.0/standard-install.yaml
```

Deployment of Gateways is performed at two levels:

GatewayClass - a Cluster-wide configuration. In BNK, this comprises the following objects:

**GatewayClass**
- BNKGatewayClass (F5 CRD)
- GatewayClass (GatewayAPI CRD)<br>

**Gateways**
- Gateway (GatewayAPI CRD)

In this section, we will configure the GatewayClass CRDs. This will cause FLO to instantiate all the required BNK components, ready for Services to be deployed.

The YAML configuration below describes a Custom Resource (CR) for a Kubernetes cluster with the `BNKGatewayClass`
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
ubuntu@jumphost:~/my-bnk$ kubectl get pods
NAME                                         READY   STATUS     RESTARTS        AGE
f5-ipam-operator-78d9c9d664-zsmgg            1/1     Running    1 (3h48m ago)   8h
flo-f5-lifecycle-operator-5db565fc76-pnwsr   2/2     Running    0               8h

ubuntu@jumphost:~/my-bnk$ kubectl -n f5-utils get pods
No resources found in f5-utils namespace.
```

</details>  

### Follow flo-f5-lifecycle-operator logs before BNKGatewayClass instantiation 
*Optional:* Open a new session on *Jumphost* and follow the FLO logs
```
kubectl logs deployments/flo-f5-lifecycle-operator -f
```  

&nbsp;

### Instantiate the BNKGatewayClass CRD  

Use the `bnk-gatewayclass.yaml` file:  

```bash
kubectl apply -f bnk-gatewayclass.yaml -n f5-bnk
```

After waiting a few minutes you should see BNK is now installed.

```bash
ubuntu@jumphost:~/my-bnk$ kubectl get pods
NAME                                         READY   STATUS     RESTARTS        AGE
f5-cne-controller-7d896cff88-tfqtm           3/3     Running    0               8h
f5-ipam-operator-78d9c9d664-zsmgg            1/1     Running    1 (3h48m ago)   8h
f5-node-labeler-w4ntg                        0/1     Init:0/1   0               8h
f5-tmm-5kw2g                                 2/2     Running    2 (3h48m ago)   8h
flo-f5-lifecycle-operator-5db565fc76-pnwsr   2/2     Running    0               8h

ubuntu@jumphost:~/my-bnk$ kubectl -n f5-utils get pods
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

**NOTE:** You may notice the **csrc** pod is missing. This is required for Egress features. CSRC will automatically be deployed in future versions of BNK but in this lab it is necessary to deploy manually.

The CSRC pods (known as the
**pseudoCNI**) are responsible for creating the proper VXLAN routes on the node of our application deployment. Create a **CSRC** CR, which then will deploy the **f5-spk-csrc** Daemonset.

```bash
kubectl create -f csrc.yaml
```

**NOTE:** The **f5-node-labeler** DaemonSet is stuck in the `Init` state. This is expected because BNK is running on a VM environment rather than on actual DPU hardware. BNK will remain functional throughout this lab.

**NOTE:** You may also notice some pods in the **f5-utils** namespace that are in the `Pending`
state. BNK is pushing our CPU resources on our cluster so some can not start. This one here is
related to **dssm** so it is okay for now in this lab.

```bash
kubectl apply -f gatewayclass.yaml -n f5-bnk
```

**Wait for all containers to reach the running state before attempting to configure networking. This may take a few minutes.**

### 4.5 Create vlan
The F5SPKVLAN Custom Resource (CR) configures the Traffic Management Microkernel (TMM) network interface settings: VLAN tags, Self IP addresses, Maximum Transmission Size (MTU), bonding, and packet hashing algorithms. For the full list of CRs, refer to the [BIG-IP Next for Kubernetes CRs](https://clouddocs.f5.com/bigip-next-for-kubernetes/2.0.0-LA/spk-custom-resources.html).

Let's first look at the tmm network interface configuration before the SPKVLAN is instantiated.
You can run the following command below to view interface details.  

```bash
kubectl exec daemonsets/f5-tmm -c debug -- ip -br a
```
<details markdown=1>
<summary>Example: TMM interfaces **before** **outside** and **inside** exist:</summary>

```bash
ubuntu@jumphost:~/udf$ kubectl exec daemonsets/f5-tmm -c debug -- ip -br a
lo               UNKNOWN        127.0.0.1/8 ::1/128
xeth0@if12       UP
net1@if3         UP
net2@if4         UP
tmm              UP             169.254.0.253/24 fc00:f5::1/64 fe80::201:23ff:fe45:6700/64 fe80::298:76ff:fe54:3210/64
eth0             UNKNOWN        10.233.92.167/32 fe80::cca4:f7ff:fe94:79fb/64 fe80::70c8:50ff:fef6:d6c1/64
```  
</details>  

#### 3.5.1 Instantiate VLANs

Create the VLAN using the provided `internal-vlan.yaml` file:

```bash
kubectl apply -f internal-vlan.yaml -n f5-bnk
```
The yaml file contains definitions for a VLAN named "internal". This is used to connect to the internal CNI. Note that this vlan (and only this vlan) is configured with the `internal: true` setting.

We will create additional vlans on the external interface as we add services to BNK.

It is helpful to name the VLANs xxxx-vlan to avoid confusing them with interfaces and network-attachments.

**Note:** This will fail if the f5-tmm pod is not ready. Try again after f5-tmm is fully ready

<details markdown=1>
<summary>Example error when f5-tmm pod not ready</summary>

```bash
ubuntu@jumphost:~/udf/uc-files/uc1-ingress$ kubectl create -f vlan.yaml

Error from server (InternalError): error when creating "vlan.yaml":
Internal error occurred: failed calling webhook "f5validate.f5net.com":
failed to call webhook: Post "https://f5-validation-svc.default.svc:5000/f5-validator?timeout=10s":
tls: failed to verify certificate: x509: certificate has expired or is not yet valid:
current time 2025-03-24T21:28:44Z is after 2025-02-25T22:49:36Z

Error from server (InternalError): error when creating "vlan.yaml":
Internal error occurred: failed calling webhook "f5validate.f5net.com":
failed to call webhook: Post "https://f5-validation-svc.default.svc:5000/f5-validator?timeout=10s":
tls: failed to verify certificate: x509: certificate has expired or is not yet valid:
current time 2025-03-24T21:28:44Z is after 2025-02-25T22:49:36Z
```
</details>

<details markdown=1>
<summary>internal-vlan.yaml file contents</summary>

```yaml
apiVersion: "k8s.f5net.com/v1"
kind: F5SPKVlan
metadata:
  name: internal-vlan
  namespace: f5-bnk
spec:
  name:  internal-vlan
  interfaces:
    - "1.2"
  tag: 0
  selfip_v4s:
    - 10.1.20.201
    - 10.1.20.202
    - 10.1.20.203
  prefixlen_v4: 24
  selfip_v6s:
    - 2001::10:1:20:201
    - 2001::10:1:20:202
    - 2001::10:1:20:203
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
This YAML file configures a VLAN named `internal-vlan`, associating it with interfaces `1.2`, respectively. It also configures the IPv4 and IPv6 self-IP addresses with their respective subnet prefixes. The `tag: 0` configuration allows traffic to remain untagged.
</details>


At this point, you should see the "external" and "internal" interfaces on the tmm  

```bash
kubectl exec daemonsets/f5-tmm -c debug -- ip -br a
```  

<details markdown=1>
<summary>Example: tmm interfaces after SPKVlan</summary>  

```bash
ubuntu@jumphost:~/udf$ kubectl exec daemonsets/f5-tmm -c debug -- ip -br a
. . .
outside          UNKNOWN        10.1.10.201/24 2001::10:1:10:201/112 fe80::1c66:a1ff:fee9:5d3d/64 fe80::9464:c5ff:feff:4d9/64
inside           UNKNOWN        10.1.20.201/24 2001::10:1:20:201/112 fe80::e44c:69ff:fed2:f7d5/64 fe80::c4f2:48ff:fe98:d6a7/64
```

</details>  

<details markdown=1>
<summary>Expand: Not seeing the vlans being populated?</summary>  

This is typically related to licensing but if you are doing this for the first time on the UDF
environment, it will take about 3-4 minutes for this process to complete.

There are a few areas where you can follow logs related to licensing.

```bash
kubectl -n f5-utils logs deployments/f5-spk-cwc
kubectl logs deployments/f5-cne-controller -c f5-lic-helper
```

A license created for this session expires during **July 2025**. So if your vlans are not appearing and we are past this date obtain a renewed license.

Here is an example output where license was successful from the **f5-spk-cwc** pod. This takes
about 3-4 minutes. So if **f5-tmm** configuration isn't showing up past 5 minutes, there might be
an issue with licensing.

An alias is configured on the Jumphost to make an API call to the CWC to check the licence server.

```bash
cwc-status
```

You can use ```alias cwc-status``` to get more details on what this alias is doing.

```bash
ubuntu@jumphost:~$ kubectl -n f5-utils logs -f deployments/f5-spk-cwc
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
ubuntu@jumphost:~$ kubectl -n f5-utils get secrets activationstatus --template={{.data.activationstatus}} | base64 -d
ACK_VERIFICATION_COMPLETE

ubuntu@jumphost:~$ kubectl -n f5-utils get secrets licensestatus --template={{.data.licensestatus}} | base64 -d
{"Name":"","State":12,"ErrCode":0,"ErrString":"","OperatorAction":"","DigitalAssetId":"9967008a-e8c2-4517-a447-bfad36e6c5b8","LicenseExpiryDate":"2025-05-12T00:00:00Z","EntitlementType":"paid","IsActive":true}
```

</details>  

&nbsp;


#
#### Navigation
Next: 5. [L4 Ingress](05-ingress.md)  
Lab Guide [Table of Contents](00-overview.md)# 5. Configure L4 Ingress
[Home page](00-overview.md)
<details>
<summary>Table of Contents</summary>
1. Introduction<br>  
2. Kubernetes Configuration<br>
3. DPU Configuration<br>
4. BNK deployment<br>
5. L4 Ingress<br>
6. HTTP Ingress<br>
7. Egress<br>
8. BGP Routing<br>
9. Analytics<br>
10. Troubleshooting
</details>

#

## 5.1 Ingress overview
We will deploy and apply a **Layer 4 Gateway** to the **red** namespace and expose it to external connections outside the K8s cluster.

We will configure a GatewayClass, Gateway, and L4Route to enable ingress from a client external to the cluster. A tmm listener will be automatically created to listen for connections on the `external` interface based on the Gateway and L4Route configuration.


## 5.2 Deploy app in red namespace
We will deploy an Nginx web application in the **red** namespace and a port 80 service to make it available within the cluster.
This is the app you will access from a client outside the cluster to test.

### 5.2.1 Create namespace "red" to be used by the application
On Jumphost:

```bash
kubectl create ns red
```


### 5.2.2 Instantiate the red application
Use the red-app.yaml to deploy the application into the red ns.

```bash
kubectl create -f red-app.yaml
```

The **red app** Deployment creates pods with an nginx container providing a website.


| Client1 --> | Listener --> | tmm -->     | Pod IP in red NS |
|-------------|--------------|-------------|--------------------|
| 10.1.30.101   | 172.16.201.100:80  | 10.2.201.201 | 10.233.118.185     |

**Note:** Pod IP will vary, you can find yours by running `kubectl -n red get pods -o wide`.


<details markdown=1>
<summary>Expand: Application YAML definition</summary>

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
        kubernetes.io/hostname: node2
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
```

</details>

&nbsp;
&nbsp;

### 5.2.3 Create Gateway to listen for 172.16.201.100:80

Creating a Gateway and L4Route in the red namespace will trigger the creation of a Listener in the tmm configuration.

See TMM showing no Virtual Servers before the Gateway and L4Route are deployed:  
 
```bash
kubectl exec daemonset/f5-tmm -c debug -n f5-bnk -- tmctl -d blade virtual_server_stat -s name
```

Deploy the Gateway:
```bash
kubectl apply -f red-app-gateway.yaml
```

<details markdown=1>
<summary>Expand: red-app-gateway.yaml</summary>

```yaml
apiVersion: gateway.networking.k8s.io/v1
kind: GatewayClass
metadata:
  name: f5-gateway-class
  namespace: red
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

</details>

In this lab, we manually specify specify the external IP used by the Gateway. It is also possible to use the BNK IPAM functionality to perform this allocation dyanmically.

<details markdown=1>
<summary>Expand: Details about the Gateway/L4Route YAML definitions</summary>

#### Components in Gateway YAML

| **Resource**      | **Property**                | **Description**                                                                 |
|--------------------|-----------------------------|---------------------------------------------------------------------------------|
| **GatewayClass**   | `name`                     | `f5-gateway-class`: The name of the GatewayClass resource.                     |
|                    | `namespace`                | `red`: The namespace (optional; GatewayClass is cluster-wide).                 |
|                    | `controllerName`           | `f5.com/default-f5-cne-controller`: Specifies the controller for this GatewayClass.|
|                    | `description`              | "F5 BIG-IP Kubernetes Gateway": Clarifies its role or purpose.                 |
| **Gateway**        | `name`                     | `my-l4route-tcp-gateway`: Name of the Gateway instance.                        |
|                    | `namespace`                | `red`: The namespace for the Gateway.                                          |
|                    | `addresses`                | `10.1.10.101`: IP address used for the gateway traffic endpoint.               |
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
  namespace: red
spec:
  controllerName: "f5.com/default-f5-cne-controller"
  description: "F5 BIG-IP Kubernetes Gateway"
```
- **Purpose**: Defines the **GatewayClass**, which provides a templated abstraction for Gateways, linking them to a specific controller (here, the F5 BIG-IP Gateway Controller).
- **Fields**:
  - `name`: Unique name for the GatewayClass (`f5-gateway-class`).
  - `namespace`: Specified as `red` (though technically optional because GatewayClass is cluster-scoped).
  - `controllerName`: Declares the F5 controller managing this GatewayClass. Here, it must be `f5.com/default-f5-cne-controller`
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
    value: 172.16.201.100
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
  - `namespace`: `red`: Ensures the resource is in the appropriate namespace.
  - `addresses`: Assigns the external IP `10.1.10.101` for client connections.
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


### Summary
This YAML defines a complete configuration for routing external TCP traffic to an internal Kubernetes service (`nginx-app-svc`) using the F5BNK as the gateway. The setup includes a `GatewayClass` for the F5 controller, a specific `Gateway` bound to an external IP and configured for TCP traffic on port 80, and a `L4Route` to match rules for forwarding traffic to the backend service. The resources are all scoped within the `red` namespace.
</details>

</details>

Have a look at the Virtual Server created by running a non-interactive shell in the debut utility to run tmctl:  

```bash
kubectl exec daemonset/f5-tmm -c debug -n f5-bnk -- tmctl -d blade virtual_server_stat -s name
```

<details markdown=1>
<summary>Expand: Example output showing Listener name</summary>  

```bash
ubuntu@jumphost:~/udf$ kubectl exec daemonset/f5-tmm -c debug -n f5-bnk -- tmctl -d blade virtual_server_stat -s name
name
-------------------------------------------------
red-my-l4route-tcp-gateway-172.16.201.100-nginx-vs
```  

</details>  

&nbsp;
&nbsp;

### 5.2.4 Test with traffic from client

| Component | IP   |
| --------- | ---- |
| Client1   | 10.1.30.101 |
| Listener  | 172.16.201.100:80 |
| outside   | 10.2.201.201  (self-IP) |
| inside    | 10.1.20.201  (self-IP) |
| App pod   | 10.233.xxx.xxx  - *This will be unique in your lab* |

To test this setup we can log into **Client** host in UDF and make some requests to the application.

**Note:** the command below allows use to run the command on the Client direct from the Jumphost to avoid running multiple windows.


```bash
ssh client curl -Ls red.demo.net 
```

![CTF challenge](images/ctf.png)

DNS entries have been configured in /etc/hosts on the client. You can verify the IP addesses if required:

```bash
ssh client dig red.demo.net
```


We can use this **tmctl** non-interactive command to exec into the debug utility and run **tmctl** to see tmm Virtual Server stats increment:


```bash
kubectl exec daemonset/f5-tmm -c debug -n f5-bnk -- tmctl -d blade virtual_server_stat -s name,clientside.max_conns,clientside.tot_conns -w 160
```


### Tcpdump TMM pod `debug` container

In the tmm debug container:
- a capture on the `external` will see client side of request
- a capture on `internal` will see server-side
- a capture on 0.0 will see both

##### Generate traffic by making requests from **Client1**:
   

```bash
ssh client curl -Ls red.demo.net
```

![CTF challenge](images/ctf.png)

From the `debug` container in the f5-tmm pod, you can watch packets using tcpdump. You can enter
the debug container from f5-tmm.

```bash
kubectl exec -it daemonset/f5-tmm -c debug  -n f5-bnk -- bash
```

##### See captures on both client and server side  

Once you are in the debug container, you can run the `tcpdump` commands.


```bash
tcpdump -s0 -ni 0.0 port 80
```

#### Client-side capture  


```bash
tcpdump -s0 -ni external port 80
```
#### Server-side capture:


```bash
tcpdump -s0 -ni internal port 80
```

##### Capture with hostname resolsolution

Interested inseeing a capture with hostname resolution enabled in tcpdump? You can see the K8s dns names.
This is the same server-side as above but without the `-n` option.

**Try it:**  

```bash
tcpdump -s0 -i  0.0 port 80
```

### Use `bdt_cli route` to view route changes related to application pods

First, let get the IP address the the application pod:


```bash
kubectl get pods -n red -o jsonpath="{.items[*].status.podIP}"
```  

Then, have a look at the current routes by running `bdt_cli route` on TMM:  


```bash
kubectl exec daemonsets/f5-tmm -c debug -n f5-bnk -- bdt_cli route
```  

If the application is scaled there will be an entry for each new IP resulting from the pods.  

*Scale deployment:*  
Lets scale the deployment ad see the new entries coresponding to the new pod IP addresses:  


```  
kubectl -n red scale deployment nginx-deployment --replicas 12
```

Look at route entries

```bash
kubectl exec daemonsets/f5-tmm -c debug -n f5-bnk -- bdt_cli route
```  
  
Lets scale the deployment back to one pod.  


```  
kubectl -n red scale deployment nginx-deployment --replicas 1
```
---  

### Watch f5-cne-controller logs during application scale
In this section opem two sessions to **Jumphost**. One to follow the *f5-cne-controller** logs and the other to run kubectl commands in.  

In session one, watch the logs for the **f5-cne-controller** pod:


```  
kubectl logs -f deployments/f5-cne-controller -n f5-bnk

```

In session two, get the current pod IP for the red application so you can look for it later in the logs


```  
kubectl -n red get po -o wide
```  

Now scale the delployment by set `--replicas 0` to terminate the one pod in the application


```
kubectl -n red scale deployment nginx-deployment --replicas 0 
```  

Go back to the **Jumphost** session one, and observe what is logged relating to the IP address of the pod that got removed when scaling to zero.

<details markdown=1>
<summary>Example removing 10.233.118.154</summary>  
The first message related to the IP of the removed pod is a error message:

```
"ts"="2025-04-13 18:06:02.108"|"l"="error"|"m"="Error getting vtep IP: Vxlan manager could not get VtepMac for 10.233.118.154's node."|"lt"="A"|"pod"="f5-cne-controller-7d896cff88-btwp2"|"ct"="f5-controller"|"v"="1.0"

```
</details>  

Scale up and see new logs:
On **Jumphost** session Two:

Keep the session one following the logs and in the other session scale the deployment to one:

```
kubectl -n red scale deployment nginx-deployment --replicas 1
```  

Get the IP of the new pod:

```  
kubectl -n red get po -o wide
```  

Look a new related log entries:
On **Jumphost**:

Set variable and grep the f5-cne logs:  

Manually set variable for IP address:

```   
pod_ip=<pod_ip>
```  

Find IP in the logs:  

```  
kubectl logs deployments/f5-cne-controller -n f5-bnk | grep "$pod_ip"

```  

<details markdown=1>
<summary>Example adding 10.233.118.156</summary>  
The first message related to the IP of the removed pod is a error message, same as removing the pod:

```
"ts"="2025-04-13 19:09:16.336"|"l"="error"|"m"="Error getting vtep IP: Vxlan manager could not get VtepMac for 10.233.118.156's node."|"lt"="A"|"pod"="f5-cne-controller-7d896cff88-btwp2"|"ct"="f5-controller"|"v"="1.0"
```
</details>  


### Watching stats using large amount of requests

We can send a large amount of requests using [`ab`](https://httpd.apache.org/docs/2.4/programs/ab.html) on **Client**.

***Send a larger amount of requests:**
```bash
ab -n 99999 -c 300 http://red.demo.net/
```

<details markdown=1>
<summary>Example: tmctl -d blade virtual_server_stat -s name,clientside.tot_conns,serverside.tot_conns -w 100</summary>

```bash
kubectl exec  daemonset/f5-tmm  -c debug -n f5-bnk -- tmctl -d blade virtual_server_stat -s name,clientside.max_conns,clientside.tot_conns,serverside.tot_conns -w 100
```
</details>


---


## Appendix:
### Reference to YAML files used in use-case1

- [network-attachments.yaml](https://gitlab.com/etlawby/udf-cne/-/raw/main/bnk-2.0.0-ga/network-attachments.yaml)
- [bnk-gatewayclass.yaml](https://gitlab.com/etlawby/udf-cne/-/raw/main/bnk-2.0.0-ga/bnk-gatewayclass.yaml)
- [red-vlan.yaml](https://gitlab.com/etlawby/udf-cne/-/raw/main/bnk-2.0.0-ga/red-vlan.yaml)
- [red-app-gateway.yaml](https://gitlab.com/etlawby/udf-cne/-/raw/main/bnk-2.0.0-ga/red-app-gateway.yaml)
- [red-app.yaml](https://gitlab.com/etlawby/udf-cne/-/raw/main/bnk-2.0.0-ga/red-app.yaml)

###  [BNK on Nvidia BlueField-3 DPU Documentation](https://clouddocs.f5.com/bigip-next-for-kubernetes/2.0.0-GA/)  
  - **Great docs!** CloudDocs is the best place to get official details about the BNK flavor of BNK.



#### Site Navigation

<!-- Next: [Use-case1-fixit Lab](../fixit.md)
 If fixit does not get done in time uncoment the Next that points to uc2-overview and remove current nav -->  

Next: [Use-case2-Egress Overview](../../use-case2-egress.md)

Previous: [Ingress Introduction/Overview](00-overview.md)

Top Page: [BIG-IP NEXT for Kubernetes, V2.0.0 UDF Lab Introduction-Overview](../...md)

#
#### Navigation
Next: 6. [HTTP Ingress](06-http-ingress.md)  
Lab Guide [Table of Contents](00-overview.md)# 6. Configure HTTP Ingress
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


## 6.1 HTTP Ingress

### 6.1.1 Configure HTTP Ingress

First, we will create two applications. We will then use BNK to send traffic to the correct app.
```bash
kubectl create ns blue
kubectl apply -f blue-app.yaml 
kubectl apply -f blue-app2.yaml
```

Then create a vlan and a gateway in order to expose the apps externally through BNK:

```bash
kubectl apply -f blue-vlan.yaml
kubectl apply -f blue-app-http-gateway.yaml
```

### 6.1.2 Test HTTP Ingress

Test the HTTP ingress. From the Jumphost, use the following commands to run tests from the Client instance.

```bash
ssh client curl -Lskm1 http://blue.demo.net
ssh client curl -Lskm1 http://blue2.demo.net

ssh client curl -Lskm1 http://blue.demo.net/flag
ssh client curl -Lskm1 http://blue2.demo.net/flag
```

![CTF challenge](images/ctf.png)

DNS entries have been configured in /etc/hosts on the client. You can verify the IP addesses if required:

```bash
ssh client dig blue.demo.net
ssh client dig blue2.demo.net
```


## 6.2 HTTPS Ingress

We can also use the GatewayAPI configuration in BNK to perform SSL off-loading.

### 6.2.1 Configure HTTPS Ingress

Verify the certificate we will use is valid and then store this in a Kubernetes secret:

```bash
openssl x509 -in secure-demo.crt -noout -subject -enddate
kubectl create secret tls tls-secret --cert=secure-demo.crt --key=secure-demo.key -n blue
```

Configure the HTTPS Gateway:
```bash
kubectl apply -f blue-app-https-gateway.yaml
```

### 6.2.2 Test HTTPS Ingress

Test the HTTP ingress. From the Jumphost, use the following commands to run tests from the Client instance.


```bash
ssh client curl -Lskm1 https://blue.secure-demo.net
ssh client curl -Lskm1 https://red.secure-demo.net

ssh client curl -Lskm1 https://blue.secure-demo.net/flag
ssh client curl -Lskm1 https://red.secure-demo.net/flag
```
![CTF challenge](images/ctf.png)

#
#### Navigation
Next: 7. [Egress](07-egress.md)  
Lab Guide [Table of Contents](00-overview.md)# 7. Configure Egress
[Home page](00-overview.md)
<details>
<summary>Table of Contents</summary>
1. Introduction<br>  
2. Kubernetes https://gitlab.com/etlawby/udf-cne/-/raw/main/bnk-2.0.0-ga/uration<br>
3. DPU https://gitlab.com/etlawby/udf-cne/-/raw/main/bnk-2.0.0-ga/uration<br>
4. BNK deployment<br>
5. L4 Ingress<br>
6. HTTP Ingress<br>
7. Egress<br>
8. BGP Routing<br>
9. Analytics<br>
10. Troubleshooting
</details>


## 7.1 Egress Overview

In this lab, we will demonstrate an F5SPKEgress configuration that will allow a host inside the Kubernetes cluster to initiate connections to hosts outside of the cluster with VXLAN.

![BNK Egress High-Level](images/egress_from_red_namespace_demo_overview.png)

This egress service is achieved by setting up a VXLAN tunnel between the Kubernetes worker node on which the application is running and the DPU node on which TMM is running.

When a host internal to the Kubernetes cluster initiates a connection with a destination outside of the cluster, routing rules are configured by the f5-spk-csrc pod on the worker node, that routes traffic to the TMM self-ip on the DPU node. The TCP packet destined for a host outside the cluster is encapsulated in a UDP packet and sent via the VXLAN tunnel to the DPU node. The worker node unwraps the UDP packet to get the TCP packet within and processes the TCP packet.

![Egress UDP VxLAN packet](images/VXLAN-demo-UDF-packet.png)

### 7.1.1 Flow of an Egress packet through TMM

![VXLAN view from TMM](images/egress-DEMO-Egress-VXLAN-view-tmm.png)

Here is an example of the first two parts of a TCP Three-way handshake traversing TMM via the VXLAN tunnel. Notice the TCP SYN packet that originated from a host inside the cluster is encapsulated in a UDP packet by the worker node. The UDP packet is sent to the TMM self-IP 10.1.20.201. TMM strips off the outer UDP and sends the TCP packet contained within to its destination address. Then, we see the reverse as the external web server responds with a SYN, ACK. The TCP packet arrives at the external interface of TMM. TMM encapsulates the TCP SYN/ACK into the payload of a UDP packet and sends the UDP packet to the ens7 interface of the worker node. The worker node unwraps the UDP-encapsulated TCP packet and processes it. 

The following BNK components need to be in place to support the egress demo:  

1. [**NetworkAttachmentDefinition:**](https://clouddocs.f5.com/bigip-next-for-kubernetes/2.0.0-GA/sriov-plugin.html?highlight=multus#multus-network-attachment-definition): Attach external and internal networks to pods.  
2. [**BNKGatewayClass:**](https://clouddocs.f5.com/bigip-next-for-kubernetes/2.0.0-GA/bnk-gatewayclass-parameters.html) Deploys BNK.  
4. [**SPKVlan:**](https://clouddocs.f5.com/bigip-next-for-kubernetes/2.0.0-GA/spk-vlan-crd.html) Configures the Traffic Management Microkernel (TMM) network interface settings: VLAN tags, Self IP, MTU, bonding, and packet hashing algorithms.

Confirm the **external** and **internal** vlans exist on **f5-tmm**.

On Jumphost:

```  
kubectl exec daemonsets/f5-tmm -c debug -n f5-bnk -- ip -br a
```   


<details markdown=1>
<summary>Example: Showing vlan added interfaces on TMM</summary>  

```bash
ubuntu@jumphost:~$ kubectl exec daemonsets/f5-tmm -c debug -n f5-bnk -- ip -br a
. . .
external         UNKNOWN        10.2.10.201/24 2001::192:168:10:201/112 fe80::9007:bcff:fe11:d5b6/64 fe80::aca5:b1ff:fe68:8d15/64 
internal         UNKNOWN        10.1.20.201/24 2001::10:1:20:201/112 fe80::5c4a:9aff:feb1:88da/64 fe80::2410:3dff:fe1b:2068/64 
```

</details>


**NOTE:** If the VLANs do not exist, check logs from the **f5-cne-controller** deployment. It is likely because of a license issue. You will need to get a new one, so contact SDE for
help.

#### Main egress lab configuration Objects

1. [**Application**](https://gitlab.com/etlawby/udf-cne/-/raw/main/bnk-2.0.0-ga/red-app.yaml): Nginx pod in the red namespace acts as a client to test outbound connectivity from within the cluster.
1. [**F5SPKSnatpool**](https://clouddocs.f5.com/bigip-next-for-kubernetes/2.0.0-GA/spk-snatpool-crd.html): Pool of SNAT IPs for translating source IPs of outgoing traffic.
1. [**F5SPKEgress**](https://clouddocs.f5.com/bigip-next-for-kubernetes/2.0.0-GA/spk-egress-crd.html?highlight=f5spkegress#vxlan-with-f5spkegress-cr): Configuration for VXLAN and enabling outbound traffic routing through the VXLAN tunnel and f5-tmm pod.
1. **Test**: Use `curl` from the Nginx pod to verify traffic flow through the VXLAN tunnel and SNAT a host `10.2.30.101:80` outside of the cluster.

---
&nbsp;
&nbsp; 

> NOTE: Egress traffic must be in different /16 to management. Therefore, CURL to Client must be Destination NAT'd from 10.2.30.101 to 10.1.30.101 in VYOS router

### 7.2. Configuration
Note: YAML files for this are located on Jumphost at `/home/ubuntu/udf-cne/bnk-2.0.0-ga`

### 7.2.1 Create snatpool
Here, we will create a snatpool referenced by the **F5SPKEgress** object created in the
next step. We only listed one for IPv4 and IPv6 because we only have one **f5-tmm** pod in the
cluster. If we had multiple DPU nodes running **f5-tmm** pods, we would need at least one, or more
SNAT addresses for each **f5-tmm** pod.

```bash
kubectl apply -f ~/my-bnk/red-snat.yaml -n f5-bnk
```


<details markdown=1>
<summary>Expand: The contents of `red-snat.yaml`:</summary>  

```yaml
---
apiVersion: "k8s.f5net.com/v1"
kind: F5SPKSnatpool
metadata:
  name: "red-snat"
spec:
  name: "red-snat"
  addressList:
    - - 10.1.201.211
      - 10.1.201.222
    - - 10.1.201.223
      - 10.1.201.224
```

Note that in the default deployment, multiple address lists are required to support multiple TMMs.

</details>  

<details markdown=1>
<summary>Expand: Details of the `spec` section from the **F5SPKSnatpool** definition:</summary>  

| **Field**        | **Description**                                                                                       | **Example Value**           |
|-------------------|-------------------------------------------------------------------------------------------------------|-----------------------------|
| `name`           | Defines the name of the SNAT pool within the F5 BIG-IP system.                                        | `red-snat`                  |
| `addressList`    | Lists the SNAT pool addresses (IP addresses) that can be used.                                        |                             |
| `- IPv4 Address` | Specifies an IPv4 address as part of the SNAT pool.                                                   | `10.2.10.221`               |
| `- IPv6 Address` | Specifies an IPv6 address as part of the SNAT pool.                                                   | `2001::10.2.10.221`         |

</details>

**NOTE:** Make note we just changed our **external** subnet. We will reference this again later.


### 7.2.2 Deploy Egress
Now we will create an [F5SPKEgress](https://clouddocs.f5.com/bigip-next-for-kubernetes/2.0.0-GA/spk-egress-crd.html). 
The F5SPKEgress Custom Resource (CR) enables egress connectivity for internal Pods requiring access
to external networks. The VXLAN information is also https://gitlab.com/etlawby/udf-cne/-/raw/main/bnk-2.0.0-ga/ured in this CR. The F5SPKEgress
definition will use Source Network Address Translation (SNAT) referencing the pool, named
`red-snat`, which was https://gitlab.com/etlawby/udf-cne/-/raw/main/bnk-2.0.0-ga/ured in the previous step.

**ACTION:**
Use the `egress.yaml` file to create the **F5SPKEgress** object:
```
kubectl apply -f egress.yaml -n f5-bnk
```


<details>
<summary>Expand: The contents of `egress.yaml`:</summary>    

```yaml
---
apiVersion: k8s.f5net.com/v3
kind: F5SPKEgress
metadata:
  name: red-egress
spec:
  dualStackEnabled: true
  snatType: SRC_TRANS_SNATPOOL
  egressSnatpool: red-snat
  pseudoCNIConfig:
    namespaces:
      - red
    # Routing default pod interface eth0.
    # Assumes pod does not have additional interfaces https://gitlab.com/etlawby/udf-cne/-/raw/main/bnk-2.0.0-ga/ured.
    appPodInterface: eth0
    vxlan:
      create: true
      tmmInterfaceName: "internal"
      key: 100

```
</details>


<details markdown=1>
<summary>Expand: Details of the **spec** section in the egerss.yaml:</summary>  


| **Field**             | **Description**                                                                                     | **Example Value**       |
|------------------------|-----------------------------------------------------------------------------------------------------|-------------------------|
| `dualStackEnabled`     | Indicates whether dual-stack networking (support for both IPv4 and IPv6) is enabled.                | `true`                 |
| `snatType`             | Specifies the SNAT type being used.                                                                | `SRC_TRANS_SNATPOOL`   |
| `egressSnatpool`       | Name of the SNAT pool used for egress traffic.                                                     | `red-snat`             |
| `pseudoCNIConfig`      | Configuration for pseudo-CNI (Container Network Interface).                                         | N/A                    |
| `pseudoCNIConfig.namespaces` | List of namespaces part of this https://gitlab.com/etlawby/udf-cne/-/raw/main/bnk-2.0.0-ga/uration.                                       | `red`                  |
| `pseudoCNIConfig.appPodInterface` | The default pod interface used for routing (assumed to be eth0 unless additional interfaces exist). | `eth0`                 |
| `pseudoCNIConfig.vxlan.create`     | Determines if a VXLAN tunnel be created.                                                 | `true`                  |
| `pseudoCNIConfig.vxlan.tmmInterfaceName`     | Specifies the TMM VLAN interface on which the VXLAN is to be created.          | `internal`              |
| `pseudoCNIConfig.vxlan.key`     | Specifies the Virtual Network Identifier (VNI) to be used for the VXLAN tunnel.             | `100`                   |

</details>

#### **Functionality and Usage:**
This definition is designed to:
1. Enable egress traffic.  
2. Facilitate communication between Kubernetes worker and DPU nodes using an overlay network decided by BNK if not defined.  
3. Associate specific tmm interface (`internal`) with the VXLAN https://gitlab.com/etlawby/udf-cne/-/raw/main/bnk-2.0.0-ga/uration.  
4. Provide overlay connectivity for both IPv4 and IPv6 via self-IPs and peer endpoints.  
5. Maintain segmentation consistency with VNI `100`.


Example of a VXLAN UDP packet encapsulating a TCP packet with an HTTP request in it:

![BNK Egress UDP VxLAN packet](images/VXLAN-demo-UDF-packet.png)

<details markdown=1>
<summary>Expand: TMM network https://gitlab.com/etlawby/udf-cne/-/raw/main/bnk-2.0.0-ga/ before vxlan is configured</summary>  

```bash
ubuntu@jumphost:~$ kubectl exec daemonsets/f5-tmm -c debug -- ip -br a
lo               UNKNOWN        127.0.0.1/8 ::1/128 
xeth0@if14       UP             
net1@if3         UP             
net2@if4         UP             
tmm              UP             169.254.0.253/24 fc00:f5::1/64 fe80::201:23ff:fe45:6700/64 fe80::298:76ff:fe54:3210/64 
eth0             UNKNOWN        10.233.92.147/32 fe80::24e3:ddff:fe3c:af3/64 fe80::3c6d:94ff:fe56:3d15/64 
external         UNKNOWN        10.2.10.201/24 2001::10:1:10:201/112 fe80::6096:d2ff:fe6b:4683/64 fe80::e429:3eff:fef4:6ca9/64 
internal         UNKNOWN        10.1.20.201/24 2001::10:1:20:201/112 fe80::a08d:12ff:fea5:f9b/64 fe80::54ce:fcff:fe03:2067/64 
```  
</details>  

<details markdown=1>
<summary>Expand: TMM network https://gitlab.com/etlawby/udf-cne/-/raw/main/bnk-2.0.0-ga/ after vxlan is configured </summary>

```bash
ubuntu@jumphost:~$ kubectl exec daemonsets/f5-tmm -c debug -- ip -br a
lo               UNKNOWN        127.0.0.1/8 ::1/128 
xeth0@if14       UP             
net1@if3         UP             
net2@if4         UP             
tmm              UP             169.254.0.253/24 fc00:f5::1/64 fe80::201:23ff:fe45:6700/64 fe80::298:76ff:fe54:3210/64 
eth0             UNKNOWN        10.233.92.147/32 fe80::24e3:ddff:fe3c:af3/64 fe80::3c6d:94ff:fe56:3d15/64 
external         UNKNOWN        10.2.10.201/24 2001::10:1:10:201/112 fe80::6096:d2ff:fe6b:4683/64 fe80::e429:3eff:fef4:6ca9/64 
internal         UNKNOWN        10.1.20.201/24 2001::10:1:20:201/112 fe80::a08d:12ff:fea5:f9b/64 fe80::54ce:fcff:fe03:2067/64 
vxlan100         UNKNOWN        10.0.0.1/17 fd00::1/113 fe80::2cf5:aff:fe00:1/64 fe80::8c51:1cff:fe25:1d2/64 
```
</details>


<details markdown=1>
<summary>Expand: The node2 node network before vxlan is https://gitlab.com/etlawby/udf-cne/-/raw/main/bnk-2.0.0-ga/ured</summary>   

```bash
root@node2:/etc/netplan# ip -br a
lo               UNKNOWN        127.0.0.1/8 ::1/128 
ens5             UP             10.1.1.7/24 metric 100 fe80::5054:ff:fedb:1e4d/64 
ens6             UP             10.1.10.7/24 fe80::5054:ff:fe8e:ad45/64 
ens7             UP             10.1.20.7/24 fe80::5054:ff:fe97:eb0b/64 
ens8             DOWN           
nodelocaldns     DOWN           169.254.25.10/32 
vxlan.calico     UNKNOWN        10.233.118.128/32 fe80::6480:85ff:fedf:2b56/64 
calicb858d127a9@if2 UP             fe80::ecee:eeff:feee:eeee/64 
calibdb4810a695@if2 UP             fe80::ecee:eeff:feee:eeee/64 
cali70b814fc8a5@if2 UP             fe80::ecee:eeff:feee:eeee/64 
cali54339c87f7f@if2 UP             fe80::ecee:eeff:feee:eeee/64 
cali46d059639c1@if2 UP             fe80::ecee:eeff:feee:eeee/64 
calibb3aa23c18f@if2 UP             fe80::ecee:eeff:feee:eeee/64 
cali0753d262ba0@if2 UP             fe80::ecee:eeff:feee:eeee/64 
cali4c838afb5a5@if2 UP             fe80::ecee:eeff:feee:eeee/64 
cali172f88fd0be@if2 UP             fe80::ecee:eeff:feee:eeee/64 
calib0d5d063ef0@if2 UP             fe80::ecee:eeff:feee:eeee/64 
cali23b09b96817@if2 UP             fe80::ecee:eeff:feee:eeee/64 
```  

</details>

<details markdown=1>
<summary>Expand: The node2 node network after vxlan</summary>

```bash
root@node2:/etc/netplan# ip -br a
lo               UNKNOWN        127.0.0.1/8 ::1/128 
ens5             UP             10.1.1.7/24 metric 100 fe80::5054:ff:fedb:1e4d/64 
ens6             UP             10.1.10.7/24 fe80::5054:ff:fe8e:ad45/64 
ens7             UP             10.1.20.7/24 fe80::5054:ff:fe97:eb0b/64 
ens8             DOWN           
nodelocaldns     DOWN           169.254.25.10/32 
vxlan.calico     UNKNOWN        10.233.118.128/32 fe80::6480:85ff:fedf:2b56/64 
calicb858d127a9@if2 UP             fe80::ecee:eeff:feee:eeee/64 
calibdb4810a695@if2 UP             fe80::ecee:eeff:feee:eeee/64 
cali70b814fc8a5@if2 UP             fe80::ecee:eeff:feee:eeee/64 
cali54339c87f7f@if2 UP             fe80::ecee:eeff:feee:eeee/64 
cali46d059639c1@if2 UP             fe80::ecee:eeff:feee:eeee/64 
calibb3aa23c18f@if2 UP             fe80::ecee:eeff:feee:eeee/64 
cali0753d262ba0@if2 UP             fe80::ecee:eeff:feee:eeee/64 
cali4c838afb5a5@if2 UP             fe80::ecee:eeff:feee:eeee/64 
cali172f88fd0be@if2 UP             fe80::ecee:eeff:feee:eeee/64 
calib0d5d063ef0@if2 UP             fe80::ecee:eeff:feee:eeee/64 
cali23b09b96817@if2 UP             fe80::ecee:eeff:feee:eeee/64 
vxlan100         UNKNOWN        10.0.64.0/32 fd00::4000/128 fe80::2f5:aff:fe00:4000/64 
```

</details>


<details markdown=1>
<summary>Expand: TMM Virtual Servers after **F5SPKEgress** https://gitlab.com/etlawby/udf-cne/-/raw/main/bnk-2.0.0-ga/ured</summary>  

Now, there are two listeners. One for IPv4 and one for IPv6 (if configured)
```bash
ubuntu@jumphost:$ kubectl exec daemonsets/f5-tmm -c debug -- tmctl -d blade virtual_server_stat -s name
/tmctl -d blade virtual_server_stat -s name
name                          
------------------------------
default-red-egress-egress-ipv4
default-red-egress-egress-ipv6
```

</details>

### 7.2.3 Examine routing for application in the `red` namespace
Now that we have egress configured, `ip rules` will be set on the application node for each application pod in the red namespace to direct egress traffic to be handled by the tmm on the DPU node.

Let's have a look at the `ip rule` on the application worker node (node 2) before we create the application:

```  
ssh node2 ip rule show
```  

Let's now explore the new IP rules and rule table on node **after** the application and
service is deployed:

```bash
root@node2:/# ip rule show
0:      from all lookup local
32254:  from all to 10.233.64.0/18 lookup main
32254:  from all to 10.233.0.0/18 lookup main
32254:  from all to 10.1.0.0/16 lookup main
32254:  from 10.233.64.0/18 to 10.233.64.0/18 lookup main
32276:  from 10.233.118.129 lookup default_default-red-egress_vxlan100_ipv4_278
32766:  from all lookup main
32767:  from all lookup default
```

Let's take a look at the four `32254` rules. The rules defined here are ignored from being
processed by **f5-tmm**. Entries 1 and 2 entries are https://gitlab.com/etlawby/udf-cne/-/raw/main/bnk-2.0.0-ga/ured from **BNKGatewayClass** in
the `pseudoCNI` section via the `EXCLUDE_CIDR` environment variable. The fourth one is for the
default CNI network. So these are okay because we expect them here.

**IMPORTANT:** Notice the third `32254` entry which shows a large /16 network. The CSRC daemonset
tries to also exclude the mgmt node traffic from being processed by **f5-tmm**. It is unable to
find the netmask so it will always use `/16`. Our node mgmt network is `10.1.1.0/24`. And since it
can not find the netmask, it uses `10.1.0.0/16` as an entry. This became a problem if your
**external** SelfIP falls under the 10.1.0.0/16 entry. That was the case for us in this lab and
that is the reason why we had to use a completely different network.
**Notice the new entry `32276:  from 10.233.118.154 lookup defaultredipv4276`.** 

We can look deeper into the new table:
```bash
root@node2:/# cat /etc/iproute2/rt_tables
#
# reserved values
#
255     local
254     main
253     default
0       unspec
#
# local
#
#1      inr.ruhep
276	default_default-red-egress_vxlan100_ipv4_276
277	default_default-red-egress_vxlan100_ipv6_277

root@node2:/# ip rule show table 276
32276:	from 10.233.118.129 lookup default_default-red-egress_vxlan100_ipv4_278

root@node2:/# ip route show table from 10.233.118.129 lookup default_default-red-egress_vxlan100_ipv4_278 # Show route table of new rule
default via 10.0.0.1 dev vxlan100 metric 1234 
10.0.0.1 via 10.0.0.1 dev vxlan100
```

## 7.2.4 Testing egress
Log in to the red application pod, nginx-tcp container:

On Jumphost:
```bash
kubectl -n red exec -it deployments/nginx-deployment -c nginx-tcp -- bash
```

Make an egress request to a web server outside of the cluster which is running on the client instance in the **external** subnet (10.2.30.0/24)
```bash
curl 10.2.30.101
```

To look for this traffic, go into the f5-tmm debug container and run a `tcpdump` on the `0.0`
interface to see captures from all interfaces.

On Jumphost go into the **debug** container:
```bash
kubectl exec -it daemonsets/f5-tmm -c debug -- bash
```
<details markdown=1>
<summary>Example: vxlan100 interface showing</summary>  

```bash
ip -br a
lo               UNKNOWN        127.0.0.1/8 ::1/128 
xeth0@if14       UP             
net1@if3         UP             
net2@if4         UP             
tmm              UP             169.254.0.253/24 fc00:f5::1/64 fe80::201:23ff:fe45:6700/64 fe80::298:76ff:fe54:3210/64 
eth0             UNKNOWN        10.233.92.147/32 fe80::24e3:ddff:fe3c:af3/64 fe80::3c6d:94ff:fe56:3d15/64 
external         UNKNOWN        10.2.10.201/24 2001::10:1:10:201/112 fe80::6096:d2ff:fe6b:4683/64 fe80::e429:3eff:fef4:6ca9/64 
internal         UNKNOWN        10.1.20.201/24 2001::10:1:20:201/112 fe80::a08d:12ff:fea5:f9b/64 fe80::54ce:fcff:fe03:2067/64 
vxlan100         UNKNOWN        10.0.0.1/17 fd00::1/113 fe80::2cf5:aff:fe00:1/64 fe80::d8bd:7fff:fe64:12e2/64 
```

</details>

Now, let's start a capture to see all traffic on port 80.
```bash
tcpdump -s0 -ni 0.0 port 80
```
The above gives a lot of traffic. Here are three VLAN-only captures:
Here are captures on the three tmm VLANs that show traffic flowing through tmm:

Below show the `tcpdump` output on the **vxlan100** interface.
```bash
/tcpdump -s0 -qni vxlan100 port 80 
tcpdump: verbose output suppressed, use -v[v]... for full protocol decode
listening on red, link-type EN10MB (Ethernet), snapshot length 65535 bytes
22:58:27.997902 IP 10.0.64.1.43110 > 10.2.30.101.80: tcp 0 in slot1/tmm0 lis= port=10.1.20.7 trunk=
22:58:27.999936 IP 10.2.30.101.80 > 10.0.64.1.43110: tcp 0 out slot1/tmm0 lis=default-red-egress-egress-ipv4 port=10.1.20.7 trunk=
22:58:28.003067 IP 10.0.64.1.43110 > 10.2.30.101.80: tcp 0 in slot1/tmm0 lis=default-red-egress-egress-ipv4 port=10.1.20.7 trunk=
22:58:28.003108 IP 10.0.64.1.43110 > 10.2.30.101.80: tcp 76 in slot1/tmm0 lis=default-red-egress-egress-ipv4 port=10.1.20.7 trunk=
22:58:28.005193 IP 10.2.30.101.80 > 10.0.64.1.43110: tcp 0 out slot1/tmm0 lis=default-red-egress-egress-ipv4 port=10.1.20.7 trunk=
22:58:28.005234 IP 10.2.30.101.80 > 10.0.64.1.43110: tcp 252 out slot1/tmm0 lis=default-red-egress-egress-ipv4 port=10.1.20.7 trunk=
22:58:28.007316 IP 10.0.64.1.43110 > 10.2.30.101.80: tcp 0 in slot1/tmm0 lis=default-red-egress-egress-ipv4 port=10.1.20.7 trunk=
22:58:28.007359 IP 10.0.64.1.43110 > 10.2.30.101.80: tcp 0 in slot1/tmm0 lis=default-red-egress-egress-ipv4 port=10.1.20.7 trunk=
22:58:28.009375 IP 10.2.30.101.80 > 10.0.64.1.43110: tcp 0 out slot1/tmm0 lis=default-red-egress-egress-ipv4 port=10.1.20.7 trunk=
22:58:28.011540 IP 10.0.64.1.43110 > 10.2.30.101.80: tcp 0 in slot1/tmm0 lis=default-red-egress-egress-ipv4 port=10.1.20.7 trunk=
```

Below show the `tcpdump` output on the **internal** interface.

**Note:** Here, I removed the port 80 filters from the capture:
```bash
/tcpdump -s0 -qni internal
tcpdump: verbose output suppressed, use -v[v]... for full protocol decode
listening on internal, link-type EN10MB (Ethernet), snapshot length 65535 bytes
23:00:39.464667 IP 10.1.20.7.52746 > 10.1.20.201.4789: UDP, length 82 in slot1/tmm0 lis= port=1.2 trunk=
23:00:39.483503 ARP, Request who-has 10.1.20.7 tell 10.1.20.201, length 57
23:00:39.485608 ARP, Reply 10.1.20.7 is-at 52:54:00:97:eb:0b, length 57
23:00:39.485662 IP 10.1.20.201.6542 > 10.1.20.7.4789: UDP, length 82 out slot1/tmm0 lis=_wcard_tunnel_vxlan100 port=1.2 trunk=
23:00:39.487759 IP 10.1.20.7.52746 > 10.1.20.201.4789: UDP, length 74 in slot1/tmm0 lis=_wcard_tunnel_vxlan100 port=1.2 trunk=
23:00:39.487792 IP 10.1.20.7.52746 > 10.1.20.201.4789: UDP, length 150 in slot1/tmm0 lis=_wcard_tunnel_vxlan100 port=1.2 trunk=
23:00:39.489890 IP 10.1.20.201.6542 > 10.1.20.7.4789: UDP, length 74 out slot1/tmm0 lis=_wcard_tunnel_vxlan100 port=1.2 trunk=
23:00:39.489925 IP 10.1.20.201.6542 > 10.1.20.7.4789: UDP, length 326 out slot1/tmm0 lis=_wcard_tunnel_vxlan100 port=1.2 trunk=
23:00:39.492088 IP 10.1.20.7.52746 > 10.1.20.201.4789: UDP, length 74 in slot1/tmm0 lis=_wcard_tunnel_vxlan100 port=1.2 trunk=
23:00:39.492119 IP 10.1.20.7.52746 > 10.1.20.201.4789: UDP, length 74 in slot1/tmm0 lis=_wcard_tunnel_vxlan100 port=1.2 trunk=
23:00:39.494254 IP 10.1.20.201.6542 > 10.1.20.7.4789: UDP, length 74 out slot1/tmm0 lis=_wcard_tunnel_vxlan100 port=1.2 trunk=
23:00:39.496431 IP 10.1.20.7.52746 > 10.1.20.201.4789: UDP, length 74 in slot1/tmm0 lis=_wcard_tunnel_vxlan100 port=1.2 trunk=
```

Below show the `tcpdump` output on the **external** interface.
```bash
/tcpdump -s0 -qni external port 80
tcpdump: verbose output suppressed, use -v[v]... for full protocol decode
listening on external, link-type EN10MB (Ethernet), snapshot length 65535 bytes
23:02:31.000837 IP 10.2.10.221.25897 > 10.2.30.101.80: tcp 0 out slot1/tmm0 lis=default-red-egress-egress-ipv4 port=1.1 trunk=
23:02:31.002844 IP 10.2.30.101.80 > 10.2.10.221.25897: tcp 0 in slot1/tmm0 lis=default-red-egress-egress-ipv4 port=1.1 trunk=
23:02:31.005048 IP 10.2.10.221.25897 > 10.2.30.101.80: tcp 0 out slot1/tmm0 lis=default-red-egress-egress-ipv4 port=1.1 trunk=
23:02:31.005108 IP 10.2.10.221.25897 > 10.2.30.101.80: tcp 76 out slot1/tmm0 lis=default-red-egress-egress-ipv4 port=1.1 trunk=
23:02:31.007180 IP 10.2.30.101.80 > 10.2.10.221.25897: tcp 0 in slot1/tmm0 lis=default-red-egress-egress-ipv4 port=1.1 trunk=
23:02:31.007213 IP 10.2.30.101.80 > 10.2.10.221.25897: tcp 252 in slot1/tmm0 lis=default-red-egress-egress-ipv4 port=1.1 trunk=
23:02:31.009318 IP 10.2.10.221.25897 > 10.2.30.101.80: tcp 0 out slot1/tmm0 lis=default-red-egress-egress-ipv4 port=1.1 trunk=
23:02:31.009358 IP 10.2.10.221.25897 > 10.2.30.101.80: tcp 0 out slot1/tmm0 lis=default-red-egress-egress-ipv4 port=1.1 trunk=
23:02:31.011363 IP 10.2.30.101.80 > 10.2.10.221.25897: tcp 0 in slot1/tmm0 lis=default-red-egress-egress-ipv4 port=1.1 trunk=
23:02:31.013547 IP 10.2.10.221.25897 > 10.2.30.101.80: tcp 0 out slot1/tmm0 lis=default-red-egress-egress-ipv4 port=1.1 trunk=
```

In my app Nginx pod, I also have a [netshoot](https://github.com/nicolaka/netshoot) container with tools unavailable on the Nginx container in the pod.
To exec into the netshoot container of the pod specify it in the -c of the exec command:  

```bash
kubectl -n red exec -it deployments/nginx-deployment -c netshoot -- bash
```

Here is a traceroute showing the egress path:
```bash
nginx-deployment-797bf99b5c-ctmwr:~# traceroute -n 10.2.30.101
traceroute to 10.2.30.101 (10.2.30.101), 30 hops max, 46 byte packets
 1  10.1.1.7  0.007 ms  0.005 ms  0.005 ms
 2  10.0.0.1  4.599 ms  1.986 ms  1.941 ms
 3  10.2.30.101  18.913 ms  3.009 ms  2.752 ms
 ```

 - 10.1.1.7 is **ens5** on the node2 node ip 
 - 10.0.0.1 is **vxlan100** interface on **f5-tmm** container
 - 10.2.30.101 is the web server outside of the cluster

### Appendix:
#### Appendix A: File reference:
- [egress.yaml](https://gitlab.com/etlawby/udf-cne/-/raw/main/bnk-2.0.0-ga/egress.yaml)
- [red-app.yaml](https://gitlab.com/etlawby/udf-cne/-/raw/main/bnk-2.0.0-ga/red-app.yaml)
- [snatpool.yaml](https://gitlab.com/etlawby/udf-cne/-/raw/main/bnk-2.0.0-ga/snatpool.yaml)
- [csrc.yaml](https://gitlab.com/etlawby/udf-cne/-/raw/main/bnk-2.0.0-ga/csrc.yaml)


#
#### Navigation
Next: 8. [BGP Routing](08-routing.md)  
Lab Guide [Table of Contents](00-overview.md)




# 8. Dynamic Routing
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


## 8.1 Configure eBGP

#### <span style="color:red">WORK-IN-PROGRESS</span>
> Peer BGP using both VLAN self-ips and add route-map to filter. The external-vlan can be removed.

```bash
kubectl apply -f external-vlan.yaml -n f5-bnk
```

```bash
kubectl apply -f zebos-conf.yaml 
```

```bash
ssh vyos@access-router
configure
set protocols bgp system-as 64521
set protocols bgp peer-group bnk-peer-group remote-as 64522
set protocols bgp peer-group bnk-peer-group address-family ipv4-unicast 
set protocols bgp peer-group bnk-peer-group update-source 10.1.10.5
set protocols bgp peer-group bnk-peer-group bfd
set protocols bgp neighbor 10.1.201.201 peer-group bnk-peer-group
set protocols bgp neighbor 10.1.201.202 peer-group bnk-peer-group
set protocols bgp neighbor 10.1.202.201 peer-group bnk-peer-group
set protocols bgp neighbor 10.1.202.202 peer-group bnk-peer-group
delete protocols static route 172.16.201.0/24
delete protocols static route 172.16.202.0/24
commit
save
```

**IMPORTANT:** The Access Router is configured with Static Routes for testing. These will priority over Dynamic Routes, so should be removed if you want to verify the correct forwarding via dynamic routing. This is not necessary if you jusy want to verify that BNK is correctly advertising routes. 

## 8.2 Testing

Connect to the Access Router and inspect the routes learned via BGP from BNK.

```bash
ssh vyos@access-router
show interfaces 
show ip bgp summary 
show ip bgp
show bfd peers brief
```


#### Navigation
Next: 9. [Analytics](09-analytics.md)  
Lab Guide [Table of Contents](00-overview.md)# 9. Analytics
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

## 9.1 Deploy Prometheus and Grafana

```bash
kubectl create ns f5-analytics
kubectl apply -f otel-certs.yaml -n f5-bnk
kubectl apply -f prometheus.yaml -n f5-analytics
kubectl apply -f grafana.yaml -n f5-analytics 
```

## 9.2 Explore BIG-IP Next telemetry through Prometheus and Grafana

**The Grafana UI is exposed on Port 32000 on Node1 (Control Plane)**  
**The Prometheus UI is exposed on Port 3000 on Node1 (Control Plane)**

It may be necessary to create Access Methods in UDF:

![Prometheus Access](images/prometheus-access.png)

![Grafana Access](images/grafana-access.png)

Check that Prometheus has a connection to the BNK OTEL pod. This page is helpful when trouble-shooting connection issues:

![Prometheus Target](images/prometheus-target.png)

We will access the deployed Grafana web user interface through the link provided as part of the lab. Open a browser to your lab Grafana URL.

![Grafana Login](images/grafana-login.png)

The default credentials are:

- username: admin  
- password: admin

You will be prompted to change the password. Go ahead and do that or Skip it.

Create a new dashboard and view the BNK metrics that can be added.

You’ve already seen the commands to generate traffic which ingresses and egress Red and Blue tenants.

Generate traffic from the client ingressing the cluster to your red (http://red.demo.net) or blue (http://blue.demo.net) virtual servers. Observe their traffic visualizations.

See if you can use kubectl exec to generate traffic from the ‘red’ and ‘blue’ pods to your egressing towards the client (http://10.2.30.101) web services. Observe their traffic visualizations.

In our lab we demonstrated a few things:

Kubernetes cluster concepts and details which make BIG-IP Next for Kubernetes valuable

How BIG-IP Next for Kubernetes is installed and works with the infrastructure and services

How Kubernetes workloads deployed in Kubernetes namespace tenants get BIG-IP Next for Kubernetes application delivery and security for both ingress and egress traffic.

#
#### Navigation
Next: 10. [Troubleshooting](10-troubleshooting.md)  
Lab Guide [Table of Contents](00-overview.md)# 10.1 Logs and Configuration

In this lab we are going to cover system logs and kubernetes logs.  We will also review some of the kubernetes managed configurations.  Finally we will cover how to enable QKView functionality, generate a QKview request, collect the output and delete the QKView tarball from the kubernetes storage when done.

## 10.1.1 Logs

There are system log and kubernetes logs available.  When looking at system logs you might consider checking the host for possible systemd units of interest. You may review kubernetes logs when you are looking for more detailed object issues or runtime problems.  However, these can also show up in the system logs.

### Systemd logs

In this example we are looking for any systemd units for a wide range of services but we will likely only find, containerd, rdma-nndd and kubelet on our GSlab hardware.  Keep in mind that you may need to pull these logs from a number of systems.  The Blue Field 3 card is an independent server so you should log in there and discover which systemd units are available there too.

```bash
systemctl list-units --type=service |grep -Ei 'kube|container|blue|rdma|docker|cri|runc|flannel|cni|calico|weave|etcd'
```

When searching the logs you list the unit using **-u** to identify the service, **--no-pager** to stream all the content at once and avoid truncating content.  Then pass it to less for navigation and searching.

```bash
sudo journalctl -u kubelet --no-pager | less
```

You can also view the last hour of logs, all logs since yesterday or set a number of lines to view.

```bash
sudo journalctl -u  kubelet  --since "1 hour ago" | less
sudo journalctl -u  kubelet  --since yesterday --no-pager | less
```

Limit to a set number of lines.

```bash
sudo journalctl -u  kubelet --no-pager -n 200 | less
```

#### Kubernetes Logs

You can also find a lot of BNK related kubernetes logs.  Most pods have just one container but some have multiple logs.  In this case you can request logs from a specific container or request all the logs at once. You can request the logs by referencing the deployed POD name or using the daemon set or deployment name.  To simplify the examples we are using the daemonset and deployment names. However at times you may want to check the logs on a particular POD deployed as part of that deployment or daemonset and in that case you will need to use the dynamically generated POD name to find the logs.

The CSRC (Calico Static Route Configuration) pod manages the VXLAN configurations.  If you notice that your IP rules are missing or not cleaned up sometimes this can be resolved by restarting the CSRC pod on the node in question.

```bash
kubectl -n f5-utils logs daemonsets/f5-spk-csrc
```

Now scale your nginx deployment up and monitor the csrc logs to see the updates.  Notice the new IP rules added.

```bash
ip rule show
kubectl scale deployment -n red nginx-deployment --replicas=3
kubectl -n red get pods -owide
kubectl -n f5-utils logs daemonsets/f5-spk-csrc
ip rule show
```

If you are looking for logs related to the Kubernetes API you might review the logs found in the **f5-cne-controller** POD.

```bash
kubectl logs deployments/f5-cne-controller | less
```

You can get a list of container names within a deployment or pod by using one of the lines below.

```bash
# For container names within a pod
kubectl get f5-tmm-xxxx -o jsonpath='{.spec.containers[*].name}{"\n"}'

# For container names within a deployment
kubectl get daemonsets.apps/<name> -o jsonpath='{.spec.template.spec.containers[*].name}{"\n"}' 
```

If you felt unsure of which of the 6 PODs to query you might all the logs from all containers, you can do this using **--all-containers**.

```bash
kubectl logs deployments/f5-cne-controller --all-containers | less
```

When there are license issues one of the impacts is the inability to create VLANS.  You may want to review the f5-lic-helper in the f5-cne-controller POD for indications of any licensing issues.

```bash
kubectl logs deployments/f5-cne-controller -c f5-lic-helper | less
```

It is common to have issues with the networking and the **multus-shim**.  This is often manifest in
errors about problems with a sandbox creation and network connections.
If you encounter issues where a multus pod isn't coming up, you'll need to delete the **multus-shim** located
at `/opt/cni/bin/multus-shim` on the host then restart the problematic pod. We've noticed this
specific behavior happening in our environment especially when we restart the host.

```bash
kubectl -n kube-system logs daemonsets/kube-multus-ds | less
```

The fix for these issues is often restarting multus, or deleting the multus shim on the node in question (/opt/bin/cni/multus-shim) and restart multus.

If there are issues creating virtual interfaces, scalable functions, or other SRVIOV related tasks you may want to review the logs in the sriov-device-plugin POD. You can also see the value for the **network-attachment-definition** the POD located in these logs too.  Problems with the syntax in this object can cause problems with the POD and related network interfaces.

```bash
kubectl -n kube-system logs daemonsets/kube-sriov-device-plugin | less
```

### 10.1.2 Kubernetes Events

Events are system-generated records of state changes or significant occurrences in the cluster.  The events come mostly from Kubernetes controllers like the Scheduler, Kubelet, Deployment controller, etc.  The purpose of the events is to give a high-level view of what is happening with the objects.  However, these events are often not sorted by the time and rather by when they were inserted into the etcd database.  We are able to change the output of the events when printed to screen.  In an earlier lab we showed how to create a variable for sort by time.  We can also sort by lastTimeStamp which at times be a better reflection of when an event actually occurred.

```bash
export sbat='--sort-by.lastTimestamp'
```

Kubernetes Logs are the output generated by applications and system components Pods, containers, Kubelet, Controller Manager, etc.  This come from the stdout/stderr streams of containers or components and these are typically more helpful when debug application behavior and looking for detailed runtime information.

Here are some tips on gathering events.

You can use the describe directive to see events related to a object such as a node or pod. The events are listed at the bottom of the output.

```bash
kubectl describe node $HOSTNAME
kubectl -n red describe deployments.apps nginx-deployment
```

You can also review all the events in the cluster and sort is by Creation Time or Last Time stamp.

```bash
kubectl get events -A --sort-by=.metadata.creationTimestamp
kubectl get events -A --sort-by=.lastTimestamp
```

### 10.1.3 Configuration files

You may at times want to review or even edit the running configuration for the SPK instance. In this lab environment we have called the instance **bnkgatewayclass-sample**. This can be accomplished using kubectl edit or get.

You can edit the configuration using **kubectl edit**.

```bash
 kubectl edit bnkgatewayclasses.k8s.f5.com bnkgatewayclass-sample
```

Confirming the nvidia interfaces defined in the network attachment definitions can be helpful.

```bash
kubectl get network-attachment-definitions.k8s.cni.cncf.io sf-external -o yaml
```

The order of the networks configured for TMM matters, it should be **external** and then **internal**.  You can view this configuration file directly using kubectl edit.

**NOTE:** You can only edit this if your **BNKGatewayClass** has `maintenanceMode` enabled.

```bash
kubectl edit daemonset/f5-tmm
```  

#### Navigation
Up: 10. [Troubleshooting](../09-troubleshooting.md)  
Lab Guide [Table of Contents](00-overview.md)

# 10.2 QKview

We will cover how to enable QKView functionality, generate a QKview request, collect the output and
delete the QKView tarball from the kubernetes storage when done.

**qkview** is a diagnostic API developed by F5 Networks. It is primarily used in conjunction with
BIG-IP systems but it has been ported over to the Kubernetes based solutions that F5 is creating.
The implementation is different and the feature set is not always lined up with the traditional
implementation but it is still used to collect a snapshot of the target in question.

The QKView API is on the **f4-spk-cwc** pod so we will be making API calls to this service when
we are working with QKView.

![QKView API](images/qkview.png)

* The API is exposed via a **NodePort**
* The endpoint **f5-spk-cwc.f5-utils** is used.
  - An entry is added to `/etc/hosts` so that endpoint resolves to one of the k8s nodes.

## 10.2.1 Request a QKView

We can collect QKView by using the API. We will be using `curl` in the example here.

We will be referencing the [QKView](https://clouddocs.f5.com/products/bigip-next/mgmt-api/latest/ApiReferences/bigip_public_api_ref/r_spk_qkview.html)
API for the steps below.

We are also able to collect logs from BNK container or pods. In order to do this, you must be sure
to enable telemetry located in BNKGatewayClass. A snippet of the config is shown below.

```yaml
apiVersion: k8s.f5.com/v1
kind: BNKGatewayClass
spec:
  telemetry:
    loggingSubsystem:
      enabled: true
    metricSubsystem:
      enabled: true
```

This wil result in two things:
1. A **fluentbit** container running in each BNK pod
1. A **toda-fluentd** pod running in the **f5-utils** namespace.

Now, let's go ahead and bring up this BNK environment from the **Jumphost**. The remaining
portions of this lab is completed on the the **Jumphost**.

```bash
cd /home/ubuntu/udf/uc-files/uc3-qkview/lab
bash pre-setup.sh
```

**NOTE:** If an error with VLANs, Egress, or SNATPool occurs when running the script, wait about
a minute and try again.

Wait until BNK Pods are up and *Running*. And we can start the QKView process.

1. We will be using certificates generated during the CWC steps where you ran the `gen_cert.sh` script.
This was already completed in your UDF environment so we do not need to redo this.
In this lab, we've moved the certificates of interest to `/home/ubuntu/udf/cwc_api/`. If you need
to get them for your own system, navigate to the directory where you ran that script.
The certificates required are:
    * Client Certificate: api-server-secrets/ssl/client/certs/client_certificate.pem
    * Client Key: api-server-secrets/ssl/client/secrets/client_key.pem
    * CA Certificate: api-server-secrets/ssl/ca/certs/ca_certificate.pem

1. Get your **Admin Token** by running the following command.

    ```bash
    kubectl get secret cwc-auth-token -n f5-utils -o jsonpath="{.data.token}" | base64 --decode; echo ""
    export ADMIN_TOKEN=$(kubectl get secret cwc-auth-token -n f5-utils -o jsonpath="{.data.token}" | base64 --decode)
    ```

1. Now lets do a sanity check by running the following API call to CWC, On **Jumphost**.

    ```bash
    curl \
      --cert /home/ubuntu/udf/cwc_api/client_certificate.pem \
      --key /home/ubuntu/udf/cwc_api/client_key.pem \
      --cacert /home/ubuntu/udf/cwc_api/ca_certificate.pem \
      -H "Authorization: Bearer $ADMIN_TOKEN" \
      https://f5-spk-cwc.f5-utils:30881/status | jq
    ```

    **NOTE:** If you encounter an error, wait about a minute and try again. The API might not be
    ready yet.

    <details markdown=1><summary>Example output</summary>

    ```bash
    ubuntu@jumphost:~/udf/cwc_api$ curl --cert /home/ubuntu/udf/cwc_api/client_certificate.pem \
      --key /home/ubuntu/udf/cwc_api/client_key.pem  --cacert /home/ubuntu/udf/cwc_api/ca_certificate.pem \
      -H "Authorization: Bearer $ADMIN_TOKEN"  https://f5-spk-cwc.f5-utils:30881/status | jq
    {
      "Status": {
        "ClusterDetails": {
          "Name": "My Cluster"
        },
        "LicenseDetails": {
          "DigitalAssetID": "9967008a-e8c2-4517-a447-bfad36e6c5b8",
          "EntitlementType": "paid",
          "LicenseExpiryDate": "2025-05-12T00:00:00Z",
          "LicenseExpiryInDays": "21"
        },
        "LicenseStatus": {
          "State": "Verification Complete"
        }
      },
      "TelemetryStatus": {
        "NextReport": {
          "StartDate": "2025-04-17 16:16:29 +0000 UTC",
          "EndDate": "2025-04-30 16:16:29 +0000 UTC",
          "State": "Telemetry In Progress"
        }
      }
    }
    ```

    </details>

1. Now lets go ahead and create a QKView via the API.
    ```bash
    curl \
      --cert /home/ubuntu/udf/cwc_api/client_certificate.pem \
      --key /home/ubuntu/udf/cwc_api/client_key.pem \
      --cacert /home/ubuntu/udf/cwc_api/ca_certificate.pem \
      -H "Authorization: Bearer $ADMIN_TOKEN" \
      -X POST \
      https://f5-spk-cwc.f5-utils:30881/v1/qkview
    ```

    Your output should look like the following:
    ```bash
    ubuntu@jumphost:~/udf/cwc_api$ curl --cert  /home/ubuntu/udf/cwc_api/client_certificate.pem --key /home/ubuntu/udf/cwc_api/client_key.pem  --cacert /home/ubuntu/udf/cwc_api/ca_certificate.pem -H "Authorization: Bearer $ADMIN_TOKEN" -X POST https://f5-spk-cwc.f5-utils:30881/v1/qkview
    {"id":"b011c5e2-c911-4d90-b487-63cb98e69b38", "filename":"b011c5e2-c911-4d90-b487-63cb98e69b38"}
    ```

1. Manually save the *id* to a variable for later use.

    ```bash
    export qkview_id=<ID_VALUE>
    ```

1. You can get status details by using the **id** from the response. If there are any failures when
collecting the **qkview**, you will see those messages in the response. 

    ```bash
    curl \
      --cert /home/ubuntu/udf/cwc_api/client_certificate.pem \
      --key /home/ubuntu/udf/cwc_api/client_key.pem \
      --cacert /home/ubuntu/udf/cwc_api/ca_certificate.pem \
      -H "Authorization: Bearer $ADMIN_TOKEN" \
      https://f5-spk-cwc.f5-utils:30881/v1/qkview/${qkview_id}/status | jq
    ```

    <details markdown=1><summary>Example output</summary>

    ```bash
    {
      "status": "Completed",
      "nested": {
        "/var/qkview/b011c5e2-c911-4d90-b487-63cb98e69b38/cluster-info.tar.gz": {
          "status": "Completed"
        },
        "b011c5e2-c911-4d90-b487-63cb98e69b38": {
          "status": "Completed"
        },
        "hostname": {
          "status": "Completed"
        },
        "kube-info": {
          "status": "Completed",
          "nested": {
            "kube: /v1, Resource=events": {
              "status": "Completed"
            },
            "kube: /v1, Resource=nodes": {
              "status": "Completed"
            },
            "kube: /v1, Resource=pods": {
              "status": "Completed"
            },
            "kube: apiextensions.k8s.io/v1, Resource=customresourcedefinitions": {
              "status": "Completed"
            },
            "kube: k8s.f5.com/v1, Resource=bnkgatewayclasses": {
              "status": "Completed"
            },
            "kube: metrics.k8s.io/v1beta1, Resource=pods": {
              "status": "Completed"
            }
          }
        },
        "pods": {
          "status": "Completed",
          "nested": {
            "f5-cne-controller-6cb9d99dd6-5f6kp-f5-cne-controller-bnkgatewayclass-sample-default.default": {
              "status": "Completed"
            },
            "f5-cne-controller-6cb9d99dd6-5f6kp-f5-lic-helper.default": {
              "status": "Completed"
            },
            "f5-cne-controller-6cb9d99dd6-5f6kp-f5-tmm-pod-manager.default": {
              "status": "Completed"
            },
            "f5-observer-0-f5-observer.default": {
              "status": "Completed"
            },
            "f5-observer-operator-58749f8d4f-ndvv8-f5-observer-operator.default": {
              "status": "Completed"
            },
            "f5-observer-receiver-0-f5-observer-receiver.default": {
              "status": "Completed"
            },
            "f5-tmm-2g7s5-debug.default": {
              "status": "Completed"
            },
            "f5-tmm-2g7s5-f5-tmm.default": {
              "status": "Completed"
            },
            "f5-tmm-2g7s5-f5-toda-tmstats.default": {
              "status": "Completed"
            }
          }
        },
        "tarball: /var/qkview/b011c5e2-c911-4d90-b487-63cb98e69b38/b011c5e2-c911-4d90-b487-63cb98e69b38.tar.gz": {
          "status": "Completed"
        },
        "validations": {
          "status": "Completed",
          "nested": {
            "logql/validator: {app=\"qkview\"} | logfmt | vlan=\"vla ...": {
              "status": "Completed"
            },
            "logql/validator: {app=\"qkview\"} |~ \"info\"": {
              "status": "Completed"
            },
            "validation/filename: \"b011c5e2-c911-4d90-b487-63cb98e69b38\"": {
              "status": "Completed"
            },
            "validation/namespace": {
              "status": "Completed"
            },
            "validation/pattern: \"*\"": {
              "status": "Completed"
            },
            "validation/pattern: \"f5-cne-*\"": {
              "status": "Completed"
            },
            "validation/pattern: \"f5-tmm*\"": {
              "status": "Completed"
            },
            "validation/pattern: \"f5-tmm*/*\"": {
              "status": "Completed"
            },
            "validation/uniquefile: \"b011c5e2-c911-4d90-b487-63cb98e69b38\"": {
              "status": "Completed"
            }
          }
        }
      }
    }
    ```
    </details>

1. We can now download this qkview.

    ```bash
    curl \
      --cert /home/ubuntu/udf/cwc_api/client_certificate.pem \
      --key /home/ubuntu/udf/cwc_api/client_key.pem \
      --cacert /home/ubuntu/udf/cwc_api/ca_certificate.pem \
      -H "Authorization: Bearer $ADMIN_TOKEN" \
      https://f5-spk-cwc.f5-utils:30881/v1/qkview/${qkview_id}/download \
      --output qkview.tgz
    ```

1. Once it is downloaded, you can go ahead and untar the file.
    ```bash
    tar -xvf qkview.tgz
    ```

    From here, you will see yaml information of all the pod.

    ```bash
    ls qkview/filesystem/kube/v1/Event/<K8S_NAMESPACE>/ # Contains yaml configuration at all k8s Events
    ls qkview/filesystem/kube/v1/Pod/<K8S_NAMESPACE>    # Contains yaml configuration
    ls qkview/subpackages/                              # Contains yaml configurations component's package as a tarball
    ls qkview/manifest.json                             # The BNK manifest used for deployment
    ```

### 10.1.3 Getting BNK Logs

Logs from BNK Pods will be located in the toda-fluentd subpackage. We will now untar this subpackage
to find those logs.

1. Let's start by navigating to qkview/subpackages

    ```bash
    cd qkview/subpackages
    ```

1. You will notice the **f5-toda-fluentd-xxxxxxxxxx-xxxxx-f5-fluentd.f5-utils.tar.gz** package. We
will untar this file.

    ```bash
    tar -xvf f5-toda-fluentd-799ff854c4-bggrn-f5-fluentd.f5-utils.tar.gz
    ```

1. The location where you will see logs from the BNK pods are located at `qkview/filesystem/var/log/f5`.

    ```bash
    ls -la qkview/filesystem/var/log/f5/
    ```

    <details markdown=1>
    <summary>Example output</summary>  

    ```bash
    ubuntu@jumphost:~/udf/uc-files/uc3-qkview/lab/qkview/subpackages$ ls -la qkview/filesystem/var/log/f5/
    total 76
    drwxrwxr-x 19 ubuntu ubuntu 4096 Apr 22 07:28 .
    drwxrwxr-x  3 ubuntu ubuntu 4096 Apr 22 07:28 ..
    drwxrwxr-x  3 ubuntu ubuntu 4096 Apr 22 07:28 f5-cne-controller
    drwxrwxr-x  4 ubuntu ubuntu 4096 Apr 22 07:28 f5-coremond
    drwxrwxr-x  3 ubuntu ubuntu 4096 Apr 22 07:28 f5-crdconversion
    drwxrwxr-x  2 ubuntu ubuntu 4096 Apr 22 07:28 f5-dssm-db-0
    drwxrwxr-x  2 ubuntu ubuntu 4096 Apr 22 07:28 f5-dssm-db-1
    drwxrwxr-x  2 ubuntu ubuntu 4096 Apr 22 07:28 f5-dssm-db-2
    drwxrwxr-x  2 ubuntu ubuntu 4096 Apr 22 07:28 f5-dssm-sentinel-0
    drwxrwxr-x  2 ubuntu ubuntu 4096 Apr 22 07:28 f5-dssm-sentinel-1
    drwxrwxr-x  2 ubuntu ubuntu 4096 Apr 22 07:28 f5-dssm-sentinel-2
    drwxrwxr-x  2 ubuntu ubuntu 4096 Apr 22 07:28 f5-ipam-ctlr-798f96448-4ccj4
    drwxrwxr-x  2 ubuntu ubuntu 4096 Apr 22 07:28 f5-observer-0
    drwxrwxr-x  3 ubuntu ubuntu 4096 Apr 22 07:28 f5-observer-operator
    drwxrwxr-x  2 ubuntu ubuntu 4096 Apr 22 07:28 f5-observer-receiver-0
    drwxrwxr-x  3 ubuntu ubuntu 4096 Apr 22 07:28 f5-rabbit
    drwxrwxr-x  3 ubuntu ubuntu 4096 Apr 22 07:28 f5-spk-cwc
    drwxrwxr-x  3 ubuntu ubuntu 4096 Apr 22 07:28 f5-tmm
    drwxrwxr-x  3 ubuntu ubuntu 4096 Apr 22 07:28 flo-f5-lifecycle-operator
    ```
    </details>

1. Within each of the folders are log files. You can use your tool of choice, such as `less`, to
view the logs.

## Resources

[Clouddocs: BNK QKView](https://clouddocs.f5.com/bigip-next-for-kubernetes/2.0.0-GA/spk-qkview-ihealth.html)  
[QKView API](https://clouddocs.f5.com/products/bigip-next/mgmt-api/latest/ApiReferences/bigip_public_api_ref/r_spk_qkview.html)  

#### Navigation
Up: 10. [Troubleshooting](../09-troubleshooting.md)  
Lab Guide [Table of Contents](00-overview.md)

# Qkview and Logs

![F5 Red Ball](images/f5-ball.jpg)


Section 1: [Qkview](./qkview.md)  
Section 2: [Logs](./logs.md)  



Next: [Qkview](qkview.md)     
Top Page: [BIG-IP NEXT for Kubernetes, V2.0.0 UDF Lab Introduction-Overview](00-overview.md)  

#### Navigation
Next: 10. [Analytics](10-analytics.md)  
Lab Guide [Table of Contents](00-overview.md)# BIG-IP Next for Kubernetes (BNK)
## EMEA UDF Lab Guide
 
1. [Lab Introduction](01-intro.md)  
1. [Kubernetes configuration](02-kubernetes.md)
1. [DPU configuration](03-dpu.md)
1. [BNK deployment](04-bnk.md)
1. [L4 Ingress](05-ingress.md)
1. [HTTP Ingress](06-http-ingress.md)
1. [Egress](07-egress.md)
1. [BGP Routing](08-routing.md)
1. [Troubleshooting](09-troubleshooting.md)
1. [Analytics](10-analytics.md)

## Reference
* BNK in CloudDocs(*Recommended*): [BNK on Nvidia BlueField-3 DPU Documentation](https://clouddocs.f5.com/bigip-next-for-kubernetes/2.0.0-GA/)  
    - **Great docs!** This is the best place to get official details about BNK.

## BIG-IP Next for Kubernetes, v2.0.0 GA 

BIG-IP Next for Kubernetes (BNK) runs TMM in a containerized environment. The predecessors to BNK are CNF and SPK. Currently, we have 3 code-bases: SPK, CNF, and BNK. They plan to merge into one common code-base known as BIG-IP Next for Kubernetes (BNK). The internal F5 code-name 'Titan' refers explicitly to the ARM flavor of BNK, intended to run on Nvidia BlueField-3 DPU systems.

Offloading networking tasks to the DPU, conserves CPU resources in the cluster for applications and GPU-related workloads. Only the data-plane (TMM) runs on the DPU cards - the Control Plane functions still run on other CPU/x86 nodes.

### What makes up the System we call BNK?
*Note this section: Links and quotes are from F5 BNK official documentation on CloudDocs: [BNK on Nvidia BlueField-3 DPU Documentation](https://clouddocs.f5.com/bigip-next-for-kubernetes/2.0.0-GA/)  

#### [BIG-IP Next for Kubernetes Software Images](https://clouddocs.f5.com/bigip-next-for-kubernetes/2.0.0-GA/software-images.html#)

The Big-IP Next for Kubernetes manifest file, Helm charts, Docker images, and other utilities are available via the [Artifacts via F5 Artifact Registry (FAR)](https://clouddocs.f5.com/bigip-next-for-kubernetes/2.0.0-GA/far.html). For more information, see Artifacts via F5 Artifact Registry (FAR). The following table provides a description of the software images included in this software release.

---

#### [Labels and taints](https://clouddocs.f5.com/bigip-next-for-kubernetes/2.0.0-GA/node-label.html)  
> During the installation of BIG-IP Next for Kubernetes, the data plane components will be installed on cluster nodes that carry the ‘f5-tmm’ label. To ensure the successful installation of data plane components on one or more NVIDIA BlueField-3 DPU cluster nodes, we need to identify the desired nodes and ensure that they have the ‘f5-tmm’ label applied.

---

#### [Cert Manager](https://clouddocs.f5.com/bigip-next-for-kubernetes/2.0.0-GA/cert-manager.html)  
>Cert Manager generates certificates and keys to enable Zero-trust encrypted communication between pod workloads in Kubernetes. For this setup, we recommend an open-source version of Cert Manager optimized for the ARM architecture.  

---

#### [Cluster Wide Controller](https://clouddocs.f5.com/bigip-next-for-kubernetes/2.0.0-GA/cwc-certificate.html)
>The BIG-IP Next for Kubernetes Cluster Wide Controller (CWC) enables BIG-IP Next for Kubernetes software licensing and billing capabilities. Once the BIG-IP Next for Kubernetes software is installed and licensed, the CWC collects and reports software usage telemetry statistics based on the number of BIG-IP Next for Kubernetes CRs used by the licensed BIG-IP Next for Kubernetes Controller instances in the cluster. BIG-IP Next for Kubernetes uses F5’s flexible consumption software licensing model, billing only for the BIG-IP Next for Kubernetes features used. Users can now install all F5 Use Case Custom Resource Definitions (CRDs) by following the instructions in the Install F5 Use Case Custom Resource Definitions section.  

---

#### [Storage Class](https://clouddocs.f5.com/bigip-next-for-kubernetes/2.0.0-GA/bnk-storage-class.html)
>F5 recommends creating a [Kubernetes Storage Class](https://kubernetes.io/docs/concepts/storage/storage-classes/) using Network File System (NFS) with ReadWriteMany (RWX) access mode. This recommendation exists because TMMs and Observer pods, which collect and aggregate metrics across all TMM pods, always run on separate nodes. Due to this distributed architecture, using local storage is not practical.
>
>The [F5 Lifecycle Operator (FLO)](https://clouddocs.f5.com/bigip-next-for-kubernetes/2.0.0-GA/bnk-f5-lifecycle-operator.html) automatically defines the Persistent Volume Claim (PVC) with RWX access and its associated naming, after which Kubernetes dynamically creates the Persistent Volume (PV) using the available storage classes. These persistent volumes ensure important data such as core dumps, stats, and other essential files are consistently available—even across pod reboots or node restarts.

---

#### [BIG-IP Next for Kubernetes License](https://clouddocs.f5.com/bigip-next-for-kubernetes/2.0.0-GA/spk-cluster-license.html)  
>The BIG-IP Next for Kubernetes software requires a valid license to process the application traffic using [BIG-IP Next for Kubernetes CRs](https://clouddocs.f5.com/bigip-next-for-kubernetes/2.0.0-GA/spk-custom-resources.html). Once the [BIG-IP Next for Kubernetes CWC](https://clouddocs.f5.com/bigip-next-for-kubernetes/2.0.0-GA/spk-cluster-license.html#spk-cwc-deploy.md) obtains a valid license, it begins collecting and reporting monthly usage summary of the BIG-IP Next for Kubernetes CRDs and telemetry statistics for the cluster. BIG-IP Next for Kubernetes uses F5’s flexible consumption software licensing model, billing only for the BIG-IP Next for Kubernetes features used.
>
> Note: BIG-IP Next for Kubernetes Licensing applies to the cluster level, and is performed after installing BIG-IP Next for Kubernetes.

---

#### [F5 Lifecycle Operator (FLO)](https://clouddocs.f5.com/bigip-next-for-kubernetes/2.0.0-GA/bnk-f5-lifecycle-operator.html)  
>F5 Lifecycle Operator (FLO) is a life cycle management operator that manages BNK pods and deployments as Kubernetes resources. By leveraging the [BnkGatewayClass custom resource (CR)](https://clouddocs.f5.com/bigip-next-for-kubernetes/2.0.0-GA/bnk-gatewayclass-parameters.html), FLO seamlessly deploys these resources to the desired state, including component versions and configurations such as TMM, TODA, BGP, and the OpenTelemetry collector.
>
>FLO streamlines the installation, upgrading, and uninstallation processes for BNK, requiring minimal user input. Upon application of the BnkGatewayClass CR, FLO effectively deploys all necessary BNK pods by instantiating a CR for each component, such as CWC, F5 Ingress, DSSM, and TMM. Furthermore, FLO continuously monitors the BnkGatewayClass CR, automatically redeploying any modified configurations to ensure optimal performance.
>
> Before applying the BnkGatewayClass CR, ensure that you deploy the Gateway API CRDs and BNK CRDs. This guarantees the readiness of BNK to monitor any customer-deployed use case CRs post-installation. It should be noted that CRDs are cluster-scoped resources and can be deployed either before or after the installation of FLO.

---  

#### [Custom Resource Definitions](https://clouddocs.f5.com/bigip-next-for-kubernetes/2.0.0-GA/bnk-install-f5crds.html)  
>The F5 BIG-IP Next for Kubernetes Custom Resource Definitions (CRDs) extend the Kubernetes API, enabling the Traffic Management Microkernel (TMM) to be set up using Custom Resources (CRs). F5 BNK CRDs are cluster-scoped and available to all namespaces. [List of F5 BNK use-case CRD helm charts and supported versions](https://clouddocs.f5.com/bigip-next-for-kubernetes/2.0.0-GA/bnk-install-f5crds.html)  

---  

#### [Gateway API CRD](https://clouddocs.f5.com/bigip-next-for-kubernetes/2.0.0-GA/bnk-install-gatewayapi-crds.html)  
>The BNK supports the [Kubernetes GateWay API](https://gateway-api.sigs.k8s.io/) open source standards and utilize its route resources such as HTTPRoute and GRPCRoute to configure BNK to route Ingress traffic. GatewayClass users must set up BNK controller (f5-cne-controller) in GatewayClass. This will make BNK controller recognize the GatewayClass and set up the TMM accordingly, see [Gateway](https://clouddocs.f5.com/bigip-next-for-kubernetes/2.0.0-GA/bnk-install-gatewayapi-crds.html#).    

---  

#### [BIG-IP Next for Kubernetes](https://clouddocs.f5.com/bigip-next-for-kubernetes/2.0.0-GA/bnk-install-bnk.html)  

>The BIG-IP Next for Kubernetes is deployed through the application of the BnkGatewayClass CR, which allows users to specify the desired state of the BIG-IP Next for Kubernetes cluster. The F5 Lifecycle Operator (FLO) utilizes this BnkGatewayClass CR as an input file to instantiate the BIG-IP Next for Kubernetes component CRs, which deploy the necessary BIG-IP Next for Kubernetes pods with predefined configurations. At the same time, the IPAM Operator utilizes the IPAM Controller CR, created by FLO, as an input file to deploy the IPAM Controller. For information on the bnkgatewayclass spec parameters featured in this example, or for a comprehensive list of available parameters that a user can use to define the desired state of BIG-IP Next for Kubernetes, see [bnkgatewayclass CRD parameters](https://clouddocs.f5.com/bigip-next-for-kubernetes/2.0.0-GA/bnk-gatewayclass-parameters.html).   

---

### How does this do what it does?  

A simplified version of how BNK works is that when you instantiate the BnkGatewayClass custom resource (CR), among other objects, it will spin up F5-TMM pods that are part of a daemon set, and an F5-CNE-Controller pod. In the example of an Ingress setup, the f5-cne-controller (pod) will recognize the GatewayClass.  Creating a new Gateway object will prompt the f5-cne-controller to update the TMM configuration to process the traffic the configured gateway accepts, routing it to the application pod. In other words, you create a gateway in a namespace. The f5-cne-controller will register the change and configure TMM to handle the connection.   

We will cover both ingress and egress in the labs.

---  

&nbsp;
&nbsp;



#### Navigation
Next: 1. [Introduction](01-intro.md)  
Lab Guide [Table of Contents](00-overview.md)

# 1. Lab Introduction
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

<details>
<summary>SECTION SUMMARY</summary>
1. Introduction<br>
    - start lab<br><br>  
    - lab-script.sh - client, router config<br>
    - bash 010-deploy-jumphost-conf.sh
    - bash 020-deploy-client-conf.sh
    - NFS
2. Kubernetes configuration<br>
    - label nodes
    - deploy Cert Manager<br><br> 
3. DPU configuration<br>
    030 --> bash ~/udf-cne/bnk-2.0.0-ga/create-internal-links.sh
    - set up DPU networking<br><br>
4. BNK deployment<br>
    - Deploy FLO<br>
    - Deploy BNKgateway class<br><br>
5. L4 Ingress<br>
    - Deploy Red Gateway, App<br><br>
6. HTTP Ingress<br>
    - Deploy Blue gateway, App<br><br>
7. Egress<br>
    - Deploy egress, SNAT<br><br>
8. BGP Routing<br>
    - Deploy Zebos<br><br>
9. Analytics<br>
    - Deploy Prometheus, Grafana<br><br>
10. Troubleshooting<br>
    - QKView<br>
    - Logs<br><br>

</details>

## 1.1 Overview

In these labs, we will demonstrate how to configure **Big-IP for Kubernetes 2.0.0** to handle ingress and egress traffic. BNK will be configured to behave as a full proxy, load-balancing traffic from external clients to services within the Kubernetes cluster.

![BNK Ingress Lab High-Level](images/ingress-interactive-hi-level.png)  

## 1.2 Prerequisites for labs

### 1.2.1 Start the UDF
BNK K8s lab blueprint :
[EMEA UDF BNK lab](https://udf.f5.com/b/3f0450b2-509d-4844-820b-72222208ea35)

Follow the link above, deploy, and then start this Blueprint. Starting the lab can take approximately 10 minutes.

### 1.2.2 UDF Environment
![lab diagram](images/lab-diagram.png)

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

#### 1.2.2.1 Preinstalled/Pre-configured

<details markdown="1">
<summary>Expand: Expand to see the pre-configuration of UDF lab</summary>

- Container Network Interface [CNI](https://www.cni.dev/) plugins
    - [Calico](https://docs.tigera.io/calico/latest/about) to handle the default k8s networking
- Container Network Interface (CNI)) - [Multus](https://github.com/k8snetworkplumbingwg/multus-cni/blob/master.md) installed to allow multiple interfaces to pods



1. Patch `felixconfiguration` to configure Calico CNI to allow VXLAN from **f5-tmm** exposed self-ips:  

    ```bash
    kubectl patch felixconfiguration default --type='merge' -p='{"spec": {"externalNodesList": ["10.1.20.201"]}}'
    ```

    - [Calico](https://docs.tigera.io/calico/latest/about) and [Multus](https://github.com/k8snetworkplumbingwg/multus-cni) are installed
</details>


## 1.3 Lab Environment Configuration

### 1.3.1 Log into UDF Host Jumphost

#### Setup Instructions
1. Access the UDF Lab:
   [EMEA UDF BNK lab](https://udf.f5.com/b/3f0450b2-509d-4844-820b-72222208ea35)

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

2. SSH into the **Jumphost** using the UDF interface.


**Important:**  If using WebShell, make sure you are logged in as "ubuntu" and not "root". If necessary `su` into the "ubuntu" user:
```bash
su -l ubuntu
```



### 1.3.2 Configure the Environment

Run the following scripts to get the latest configuration files. This pulls updates to files in the udf-cne directory from a public repo in GitLab.

```bash
bash ~/udf-cne/reclone.sh
```

These labs includes details on configuring the Kubernetes environment to enable BNK to be deployed. If you just want to jump straight to deploying BNK, run the following script to configure the environment. This performs the configurations detailed in Sections 1, 2 and 3 of this lab guide.

```bash
bash ~/udf-cne/bnk-2.0.0-ga/scripts/deploy-environment.sh
```

**When this script has completed, jump directly to [BNK deployment](04-bnk.md) (section 4)**

The above script calls multiple bash scripts, shown below. See the links below if more details are required for each script. View the scripts in ~/my-bnk/scripts/deploy if required.

<details markdown=1><summary>021-deploy-jumphost-conf.sh</summary>
- pulls secrets (f5 repo key, JWT token, TLS certs) from a private GitLab repo, using the JumpHost SSH key for Authentication. These secrets must be created if using these configurations outside of UDF.
- adds some aliases to the Jumphost. These are not required for the lab but may be useful when using this UDF deployment for additional testing.

</details>

<details markdown=1><summary>022-deploy-client-conf.sh</summary>
- Configures Networking on Client instance

</details>

<details markdown=1><summary>023-deploy-router-conf.sh</summary>
* Configures static routes on the Access Router<br>
* Traffic foe the "red" namespace (i.e. 172.16.201.0/24) will use self-ip 10.2.201.201 as the next-hop. Typically, this is the TMM in "DPU 1" (i.e. Node 4)<br>
* Traffic foe the "blue" namespace (i.e. 172.16.202.0/24) will use self-ip 10.2.202.202 as the next-hop. Typically, this is the TMM in "DPU 5" (i.e. Node 5)<br>
* Configures BGP and BFD. This uses ECMP to load-balance traffic across all TMMs.<br>
* BGP will not be used until dynamic routing is configured on the BNK instance<br>
* **Note:** static routes have priority over routes learned from BGP and need to be deleted when testing dynamic routing.

</details>

<details markdown=1><summary>024-deploy-host-conf.sh</summary>
- Configures NFS (Network File System) on Node 1 to be used for storage by BNK.

</details>


#### Navigate to the lab YAML Files
The YAML configuration files for the lab are located on Jumphost in the path below:
```bash
cd ~/my-bnk
```

#
#### Navigation
Next: 2. [Kubernetes configuration](02-kubernetes.md)  
Lab Guide [Table of Contents](00-overview.md)


# 2.Kubernetes Configuration 
[Main page](00-overview.md)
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

## 2.1 Configure Kubernetes

The Kubernetes cluster has been created using using Kubespray. A default configuration has been deployed, including the default Calico CNI installational.

Additionally, Multus has been enabled

If necessary, you can remove and recreate the Kubernetes cluster. Note that this will take 20-30 minutes.

```bash
# only run these scripts if you want to re-install K8s!
bash ~/udf-cne/uninstall/70-
bash ~/udf-cne/install/70-
``` 


### 2.1.1 Verify Kubernetes infrastructure

Check all the Kubernetes nodes are running once the UDF Blueprint has deployed.

```bash
kubectl get nodes
``` 

Note: if any nodes are not ready, restart kubelet and containerd on that node. You can do this from the Jumphost using ssh. For example, for Node 1:

```bash
ssh node1 sudo systemctl restart kubelet
ssh node1 sudo systemctl restart containerd
``` 

Check that all nodes are now ready.


![CTF challenge](images/ctf.png)

### 2.1.2 Verify Multus configuration

Kubespray does not deploy Multus by default. It has been added to the Kubespray inventory. Verify that Multus is running.

```bash
kubectl get daemonset kube-multus-ds-amd64 -n kube-system
``` 

### Node Labels and Taints
### NFS
### Certicate Manager

#
#### Navigation
Next: 3. [DPU configuration](03-dpu.md)  
Lab Guide [Table of Contents](00-overview.md)# 3. Configure DPU Networking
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

## 3.1 DPU Deployment
In production deployments, the BNK dataplane (TMM pods) run on ARM cores on the Nvidia Bluefield-3 DPU cards. Each DPU card is configured as an separate Kubernetes Node and attached to the cluster. The DPU interfaces to the CPUs within the server over the PCIe bus

### 3.1.1 Configure DPU connectivity

In this lab, we will simulate the DPU cards by deploying additional Ubuntu instances. A GRE tunnel is configured to represent the PCIe bus.

Run the following Bash script configures the required networking from the Jumphost. 
```bash
bash ~/udf-cne/bnk-2.0.0-ga/deploy/030-deploy-dpu.sh
``` 


### 3.1.2 Create network-attachments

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

#### Instantiate the network-attachments
In our definition file we define both a **external** and **internal** interface.

Use the file `network-attachments.yaml` to create networks to be used by pods. (note the DPU script above also creates these network-attachments - do not worry if the resources already exist)
```
kubectl apply -f network-attachments.yaml
```


**Note:** The **External** interface is attached to interface **ens6** on the "DPU" nodes; the **Internal** interface is attached to interface **br0** on the "DPU"nodes.




#
#### Navigation
Next: 4. [BNK deployment](04-bnk.md)  
Lab Guide [Table of Contents](00-overview.md)# 4. Deploy BNK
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


## 4.1 Deployment

### 4.1.1 Deploy FLO

BNK deployments are orchestrated by the F5 Lifecycle Operator (FLO). FLO is deployed using HELM. Prior to deploying FLO, we need to configure a secret to allow HELM to access the F5 Repo (FAR). Also, the CRDs must be separately deployed in the current BNK release.

From the Jumphost, run the following commands:
```bash
kubectl apply -f far-secret.yaml
kubectl apply -f far-secret.yaml -n f5-utils

helm upgrade --install f5-spk-crds-common oci://devrepo.f5.com/charts/f5-spk-crds-common --version 8.7.4 -f crd-values.yaml

helm upgrade --install f5-spk-crds-service-proxy oci://devrepo.f5.com/charts/f5-spk-crds-service-proxy --version 8.7.4 -f crd-values.yaml

helm upgrade --install flo oci://devrepo.f5.com/charts/f5-lifecycle-operator --version v1.7.8-0.3.37 -f flo-values.yaml
```

### 4.1.2 Deploy BNK

BNK follows the GatewayAPI specification to reduce the dependency of vendor-proprietary CRDs. These are complemented with F5-specific CRDs which add additional functionality.

Apply the following configuration to install the GatewayAPI features.

```bash
kubectl apply -f https://github.com/kubernetes-sigs/gateway-api/releases/download/v1.2.0/standard-install.yaml
```

Deployment of Gateways is performed at two levels:

GatewayClass - a Cluster-wide configuration. In BNK, this comprises the following objects:

**GatewayClass**
- BNKGatewayClass (F5 CRD)
- GatewayClass (GatewayAPI CRD)<br>

**Gateways**
- Gateway (GatewayAPI CRD)

In this section, we will configure the GatewayClass CRDs. This will cause FLO to instantiate all the required BNK components, ready for Services to be deployed.

The YAML configuration below describes a Custom Resource (CR) for a Kubernetes cluster with the `BNKGatewayClass`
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
ubuntu@jumphost:~/my-bnk$ kubectl get pods
NAME                                         READY   STATUS     RESTARTS        AGE
f5-ipam-operator-78d9c9d664-zsmgg            1/1     Running    1 (3h48m ago)   8h
flo-f5-lifecycle-operator-5db565fc76-pnwsr   2/2     Running    0               8h

ubuntu@jumphost:~/my-bnk$ kubectl -n f5-utils get pods
No resources found in f5-utils namespace.
```

</details>  

### Follow flo-f5-lifecycle-operator logs before BNKGatewayClass instantiation 
*Optional:* Open a new session on *Jumphost* and follow the FLO logs
```
kubectl logs deployments/flo-f5-lifecycle-operator -f
```  

&nbsp;

### Instantiate the BNKGatewayClass CRD  

Use the `bnk-gatewayclass.yaml` file:  

```bash
kubectl apply -f bnk-gatewayclass.yaml
```

After waiting a few minutes you should see BNK is now installed.

```bash
ubuntu@jumphost:~/my-bnk$ kubectl get pods
NAME                                         READY   STATUS     RESTARTS        AGE
f5-cne-controller-7d896cff88-tfqtm           3/3     Running    0               8h
f5-ipam-operator-78d9c9d664-zsmgg            1/1     Running    1 (3h48m ago)   8h
f5-node-labeler-w4ntg                        0/1     Init:0/1   0               8h
f5-tmm-5kw2g                                 2/2     Running    2 (3h48m ago)   8h
flo-f5-lifecycle-operator-5db565fc76-pnwsr   2/2     Running    0               8h

ubuntu@jumphost:~/my-bnk$ kubectl -n f5-utils get pods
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

**NOTE:** You may notice the **csrc** pod is missing. This is required for Egress features. CSRC will automatically be deployed in future versions of BNK but in this lab it is necessary to deploy manually.

The CSRC pods (known as the
**pseudoCNI**) are responsible for creating the proper VXLAN routes on the node of our application deployment. Create a **CSRC** CR, which then will deploy the **f5-spk-csrc** Daemonset.

```bash
kubectl create -f csrc.yaml
```

**NOTE:** The **f5-node-labeler** DaemonSet is stuck in the `Init` state. This is expected because BNK is running on a VM environment rather than on actual DPU hardware. BNK will remain functional throughout this lab.

**NOTE:** You may also notice some pods in the **f5-utils** namespace that are in the `Pending`
state. BNK is pushing our CPU resources on our cluster so some can not start. This one here is
related to **dssm** so it is okay for now in this lab.

```bash
kubectl apply -f gatewayclass.yaml 
```

**Wait for all containers to reach the running state before attempting to configure networking. This may take a few minutes.**

### 4.5 Create vlan
The F5SPKVLAN Custom Resource (CR) configures the Traffic Management Microkernel (TMM) network interface settings: VLAN tags, Self IP addresses, Maximum Transmission Size (MTU), bonding, and packet hashing algorithms. For the full list of CRs, refer to the [BIG-IP Next for Kubernetes CRs](https://clouddocs.f5.com/bigip-next-for-kubernetes/2.0.0-LA/spk-custom-resources.html).

Let's first look at the tmm network interface configuration before the SPKVLAN is instantiated.
You can run the following command below to view interface details.  

```bash
kubectl exec daemonsets/f5-tmm -c debug -- ip -br a
```
<details markdown=1>
<summary>Example: TMM interfaces **before** **outside** and **inside** exist:</summary>

```bash
ubuntu@jumphost:~/udf$ kubectl exec daemonsets/f5-tmm -c debug -- ip -br a
lo               UNKNOWN        127.0.0.1/8 ::1/128
xeth0@if12       UP
net1@if3         UP
net2@if4         UP
tmm              UP             169.254.0.253/24 fc00:f5::1/64 fe80::201:23ff:fe45:6700/64 fe80::298:76ff:fe54:3210/64
eth0             UNKNOWN        10.233.92.167/32 fe80::cca4:f7ff:fe94:79fb/64 fe80::70c8:50ff:fef6:d6c1/64
```  
</details>  

#### 3.5.1 Instantiate VLANs

Create the VLAN using the provided `internal-vlan.yaml` file:

```bash
kubectl apply -f internal-vlan.yaml
```
The yaml file contains definitions for a VLAN named "internal". This is used to connect to the internal CNI. Note that this vlan (and only this vlan) is configured with the `internal: true` setting.

We will create additional vlans on the external interface as we add services to BNK.

It is helpful to name the VLANs xxxx-vlan to avoid confusing them with interfaces and network-attachments.

**Note:** This will fail if the f5-tmm pod is not ready. Try again after f5-tmm is fully ready

<details markdown=1>
<summary>Example error when f5-tmm pod not ready</summary>

```bash
ubuntu@jumphost:~/udf/uc-files/uc1-ingress$ kubectl create -f vlan.yaml

Error from server (InternalError): error when creating "vlan.yaml":
Internal error occurred: failed calling webhook "f5validate.f5net.com":
failed to call webhook: Post "https://f5-validation-svc.default.svc:5000/f5-validator?timeout=10s":
tls: failed to verify certificate: x509: certificate has expired or is not yet valid:
current time 2025-03-24T21:28:44Z is after 2025-02-25T22:49:36Z

Error from server (InternalError): error when creating "vlan.yaml":
Internal error occurred: failed calling webhook "f5validate.f5net.com":
failed to call webhook: Post "https://f5-validation-svc.default.svc:5000/f5-validator?timeout=10s":
tls: failed to verify certificate: x509: certificate has expired or is not yet valid:
current time 2025-03-24T21:28:44Z is after 2025-02-25T22:49:36Z
```
</details>

<details markdown=1>
<summary>internal-vlan.yaml file contents</summary>

```yaml
apiVersion: "k8s.f5net.com/v1"
kind: F5SPKVlan
metadata:
  name: internal-vlan
  namespace: default
spec:
  name:  internal-vlan
  interfaces:
    - "1.2"
  tag: 0
  selfip_v4s:
    - 10.1.20.201
    - 10.1.20.202
    - 10.1.20.203
  prefixlen_v4: 24
  selfip_v6s:
    - 2001::10:1:20:201
    - 2001::10:1:20:202
    - 2001::10:1:20:203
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
This YAML file configures a VLAN named `internal-vlan`, associating it with interfaces `1.2`, respectively. It also configures the IPv4 and IPv6 self-IP addresses with their respective subnet prefixes. The `tag: 0` configuration allows traffic to remain untagged.
</details>


At this point, you should see the "external" and "internal" interfaces on the tmm  

```bash
kubectl exec daemonsets/f5-tmm -c debug -- ip -br a
```  

<details markdown=1>
<summary>Example: tmm interfaces after SPKVlan</summary>  

```bash
ubuntu@jumphost:~/udf$ kubectl exec daemonsets/f5-tmm -c debug -- ip -br a
. . .
outside          UNKNOWN        10.1.10.201/24 2001::10:1:10:201/112 fe80::1c66:a1ff:fee9:5d3d/64 fe80::9464:c5ff:feff:4d9/64
inside           UNKNOWN        10.1.20.201/24 2001::10:1:20:201/112 fe80::e44c:69ff:fed2:f7d5/64 fe80::c4f2:48ff:fe98:d6a7/64
```

</details>  

<details markdown=1>
<summary>Expand: Not seeing the vlans being populated?</summary>  

This is typically related to licensing but if you are doing this for the first time on the UDF
environment, it will take about 3-4 minutes for this process to complete.

There are a few areas where you can follow logs related to licensing.

```bash
kubectl -n f5-utils logs deployments/f5-spk-cwc
kubectl logs deployments/f5-cne-controller -c f5-lic-helper
```

A license created for this session expires **2025**. So if your vlans are not appearing and we are past this date obtain a renewed license.

Here is an example output where license was successful from the **f5-spk-cwc** pod. This takes
about 3-4 minutes. So if **f5-tmm** configuration isn't showing up past 5 minutes, there might be
an issue with licensing.


```bash
ubuntu@jumphost:~$ kubectl -n f5-utils logs -f deployments/f5-spk-cwc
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
ubuntu@jumphost:~$ kubectl -n f5-utils get secrets activationstatus --template={{.data.activationstatus}} | base64 -d
ACK_VERIFICATION_COMPLETE

ubuntu@jumphost:~$ kubectl -n f5-utils get secrets licensestatus --template={{.data.licensestatus}} | base64 -d
{"Name":"","State":12,"ErrCode":0,"ErrString":"","OperatorAction":"","DigitalAssetId":"9967008a-e8c2-4517-a447-bfad36e6c5b8","LicenseExpiryDate":"2025-05-12T00:00:00Z","EntitlementType":"paid","IsActive":true}
```

</details>  

&nbsp;


#
#### Navigation
Next: 5. [L4 Ingress](05-ingress.md)  
Lab Guide [Table of Contents](00-overview.md)# 5. Configure L4 Ingress
[Home page](00-overview.md)
<details>
<summary>Table of Contents</summary>
1. Introduction<br>  
2. Kubernetes Configuration<br>
3. DPU Configuration<br>
4. BNK deployment<br>
5. L4 Ingress<br>
6. HTTP Ingress<br>
7. Egress<br>
8. BGP Routing<br>
9. Analytics<br>
10. Troubleshooting
</details>

#

## 5.1 Ingress overview
We will deploy and apply a **Layer 4 Gateway** to the **red** namespace and expose it to external connections outside the K8s cluster.

We will configure a GatewayClass, Gateway, and L4Route to enable ingress from a client external to the cluster. A tmm listener will be automatically created to listen for connections on the `external` interface based on the Gateway and L4Route configuration.


## 5.2 Deploy app in red namespace
We will deploy an Nginx web application in the **red** namespace and a port 80 service to make it available within the cluster.
This is the app you will access from a client outside the cluster to test.

### 5.2.1 Create namespace "red" to be used by the application
On Jumphost:

```bash
kubectl create ns red
```


### 5.2.2 Instantiate the red application
Use the red-app.yaml to deploy the application into the red ns.

```bash
kubectl create -f red-app.yaml
```

The **red app** Deployment creates pods with an nginx container providing a website.


| Client1 --> | Listener --> | tmm -->     | Pod IP in red NS |
|-------------|--------------|-------------|--------------------|
| 10.1.30.101   | 172.16.201.100:80  | 10.2.201.201 | 10.233.118.185     |

**Note:** Pod IP will vary, you can find yours by running `kubectl -n red get pods -o wide`.


<details markdown=1>
<summary>Expand: Application YAML definition</summary>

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
        kubernetes.io/hostname: node2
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
```

</details>

&nbsp;
&nbsp;

### 5.2.3 Create Gateway to listen for 172.16.201.100:80

Creating a Gateway and L4Route in the red namespace will trigger the creation of a Listener in the tmm configuration.

See TMM showing no Virtual Servers before the Gateway and L4Route are deployed:  
 
```bash
kubectl exec daemonset/f5-tmm -c debug -- tmctl -d blade virtual_server_stat -s name
```

Deploy the Gateway:
```bash
kubectl create -f red-app-gateway.yaml
```

<details markdown=1>
<summary>Expand: red-app-gateway.yaml</summary>

```yaml
apiVersion: gateway.networking.k8s.io/v1
kind: GatewayClass
metadata:
  name: f5-gateway-class
  namespace: red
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

</details>

In this lab, we manually specify specify the external IP used by the Gateway. It is also possible to use the BNK IPAM functionality to perform this allocation dyanmically.

<details markdown=1>
<summary>Expand: Details about the Gateway/L4Route YAML definitions</summary>

#### Components in Gateway YAML

| **Resource**      | **Property**                | **Description**                                                                 |
|--------------------|-----------------------------|---------------------------------------------------------------------------------|
| **GatewayClass**   | `name`                     | `f5-gateway-class`: The name of the GatewayClass resource.                     |
|                    | `namespace`                | `red`: The namespace (optional; GatewayClass is cluster-wide).                 |
|                    | `controllerName`           | `f5.com/default-f5-cne-controller`: Specifies the controller for this GatewayClass.|
|                    | `description`              | "F5 BIG-IP Kubernetes Gateway": Clarifies its role or purpose.                 |
| **Gateway**        | `name`                     | `my-l4route-tcp-gateway`: Name of the Gateway instance.                        |
|                    | `namespace`                | `red`: The namespace for the Gateway.                                          |
|                    | `addresses`                | `10.1.10.101`: IP address used for the gateway traffic endpoint.               |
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
  namespace: red
spec:
  controllerName: "f5.com/default-f5-cne-controller"
  description: "F5 BIG-IP Kubernetes Gateway"
```
- **Purpose**: Defines the **GatewayClass**, which provides a templated abstraction for Gateways, linking them to a specific controller (here, the F5 BIG-IP Gateway Controller).
- **Fields**:
  - `name`: Unique name for the GatewayClass (`f5-gateway-class`).
  - `namespace`: Specified as `red` (though technically optional because GatewayClass is cluster-scoped).
  - `controllerName`: Declares the F5 controller managing this GatewayClass. Here, it must be `f5.com/default-f5-cne-controller`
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
    value: 172.16.201.100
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
  - `namespace`: `red`: Ensures the resource is in the appropriate namespace.
  - `addresses`: Assigns the external IP `10.1.10.101` for client connections.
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


### Summary
This YAML defines a complete configuration for routing external TCP traffic to an internal Kubernetes service (`nginx-app-svc`) using the F5BNK as the gateway. The setup includes a `GatewayClass` for the F5 controller, a specific `Gateway` bound to an external IP and configured for TCP traffic on port 80, and a `L4Route` to match rules for forwarding traffic to the backend service. The resources are all scoped within the `red` namespace.
</details>

</details>

Have a look at the Virtual Server created by running a non-interactive shell in the debut utility to run tmctl:  

```bash
kubectl exec daemonset/f5-tmm -c debug -- tmctl -d blade virtual_server_stat -s name
```

<details markdown=1>
<summary>Expand: Example output showing Listener name</summary>  

```bash
ubuntu@jumphost:~/udf$ kubectl exec daemonset/f5-tmm -c debug -- tmctl -d blade virtual_server_stat -s name
name
-------------------------------------------------
red-my-l4route-tcp-gateway-172.16.201.100-nginx-vs
```  

</details>  

&nbsp;
&nbsp;

### 5.2.4 Test with traffic from client

| Component | IP   |
| --------- | ---- |
| Client1   | 10.1.30.101 |
| Listener  | 172.16.201.100:80 |
| outside   | 10.2.201.201  (self-IP) |
| inside    | 10.1.20.201  (self-IP) |
| App pod   | 10.233.118.xxx  - *This will be unique in your lab* |

To test this setup we can log into **Client1** host in UDF and make some requests to the application.

**Note:** the command below allows use to run the command on the Client direct from the Jumphost to avoid running multiple windows.


```bash
ssh client curl red.demo.net 
```


DNS entries have been configured in /etc/hosts on the client. You can verify the IP addesses if required:

```bash
ssh client dig red.demo.net
ssh client dig red2.demo.net
```


We can use this **tmctl** non-interactive command to exec into the debug utility and run **tmctl** to see tmm Virtual Server stats increment:


```bash
kubectl exec daemonset/f5-tmm -c debug  -- tmctl -d blade virtual_server_stat -s name,clientside.max_conns,clientside.tot_conns -w 160
```

![CTF challenge](images/ctf.png)

### Tcpdump TMM pod `debug` container

In the tmm debug container:
- a capture on the `outside` will see client side of request
- a capture on `inside` will see server-side
- a capture on 0.0 will see both

##### Generate traffic by making requests from **Client1**:
   

```bash
ssh client curl red.demo.net
```

![CTF challenge](images/ctf.png)

From the `debug` container in the f5-tmm pod, you can watch packets using tcpdump. You can enter
the debug container from f5-tmm.

```bash
kubectl exec -it daemonset/f5-tmm -c debug  -- bash
```

##### See captures on both client and server side  

Once you are in the debug container, you can run the `tcpdump` commands.


```bash
tcpdump -s0 -ni 0.0 port 80
```

#### Client-side capture  


```bash
tcpdump -s0 -ni outside port 80
```
#### Server-side capture:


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

### Use `bdt_cli route` to view route changes related to application pods

First, let get the IP address the the application pod:


```bash
kubectl -n red get po -o jsonpath="{.items[*].status.podIP}"
```  

Then, have a look at the current routes by running `bdt_cli route` on TMM:  


```bash
kubectl exec daemonsets/f5-tmm -c debug -- bdt_cli route
```  

If the application is scaled there will be an entry for each new IP resulting from the pods.  

*Scale deployment:*  
Lets scale the deployment ad see the new entries coresponding to the new pod IP addresses:  


```  
kubectl -n red scale deployment nginx-deployment --replicas 12
```

Look at route entries

```bash
kubectl exec daemonsets/f5-tmm -c debug -- bdt_cli route
```  
  
Lets scale the deployment back to one pod.  


```  
kubectl -n red scale deployment nginx-deployment --replicas 1
```
---  

### Watch f5-cne-controller logs during application scale
In this section opem two sessions to **Jumphost**. One to follow the *f5-cne-controller** logs and the other to run kubectl commands in.  

In session one, watch the logs for the **f5-cne-controller** pod:


```  
kubectl logs -f deployments/f5-cne-controller

```

In session two, get the current pod IP for the red application so you can look for it later in the logs


```  
kubectl -n red get po -o wide
```  

Now scale the delployment by set `--replicas 0` to terminate the one pod in the application


```
kubectl -n red scale deployment nginx-deployment --replicas 0 
```  

Go back to the **Jumphost** session one, and observe what is logged relating to the IP address of the pod that got removed when scaling to zero.

<details markdown=1>
<summary>Example removing 10.233.118.154</summary>  
The first message related to the IP of the removed pod is a error message:

```
"ts"="2025-04-13 18:06:02.108"|"l"="error"|"m"="Error getting vtep IP: Vxlan manager could not get VtepMac for 10.233.118.154's node."|"lt"="A"|"pod"="f5-cne-controller-7d896cff88-btwp2"|"ct"="f5-controller"|"v"="1.0"

```
</details>  

Scale up and see new logs:
On **Jumphost** session Two:

Keep the session one following the logs and in the other session scale the deployment to one:

```
kubectl -n red scale deployment nginx-deployment --replicas 1
```  

Get the IP of the new pod:

```  
kubectl -n red get po -o wide
```  

Look a new related log entries:
On **Jumphost**:

Set variable and grep the f5-cne logs:  

Manually set variable for IP address:

```   
pod_ip=<pod_ip>
```  

Find IP in the logs:  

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


### Watching stats using large amount of requests

We can send a large amount of requests using [`ab`](https://httpd.apache.org/docs/2.4/programs/ab.html) on **Client1**.

***Send a larger amount of requests:**
```bash
ab -n 99999 -c 300 http://red.demo.net/
```

<details markdown=1>
<summary>Example: tmctl -d blade virtual_server_stat -s name,clientside.tot_conns,serverside.tot_conns -w 100</summary>

```bash
kubectl exec  daemonset/f5-tmm  -c debug  --  tmctl -d blade virtual_server_stat -s name,clientside.max_conns,clientside.tot_conns,serverside.tot_conns -w 100
```
</details>


---


## Appendix:
### Reference to YAML files used in use-case1

- [network-attachments.yaml](https://gitlab.com/etlawby/udf-cne/-/raw/main/bnk-2.0.0-ga/network-attachments.yaml)
- [bnk-gatewayclass.yaml](https://gitlab.com/etlawby/udf-cne/-/raw/main/bnk-2.0.0-ga/bnk-gatewayclass.yaml)
- [red-vlan.yaml](https://gitlab.com/etlawby/udf-cne/-/raw/main/bnk-2.0.0-ga/red-vlan.yaml)
- [red-app-gateway.yaml](https://gitlab.com/etlawby/udf-cne/-/raw/main/bnk-2.0.0-ga/red-app-gateway.yaml)
- [red-app.yaml](https://gitlab.com/etlawby/udf-cne/-/raw/main/bnk-2.0.0-ga/red-app.yaml)

###  [BNK on Nvidia BlueField-3 DPU Documentation](https://clouddocs.f5.com/bigip-next-for-kubernetes/2.0.0-GA/)  
  - **Great docs!** CloudDocs is the best place to get official details about the BNK flavor of BNK.



#### Site Navigation

<!-- Next: [Use-case1-fixit Lab](../fixit.md)
 If fixit does not get done in time uncoment the Next that points to uc2-overview and remove current nav -->  

Next: [Use-case2-Egress Overview](../../use-case2-egress.md)

Previous: [Ingress Introduction/Overview](00-overview.md)

Top Page: [BIG-IP NEXT for Kubernetes, V2.0.0 UDF Lab Introduction-Overview](../...md)

#
#### Navigation
Next: 6. [HTTP Ingress](06-http-ingress.md)  
Lab Guide [Table of Contents](00-overview.md)# 6. Configure HTTP Ingress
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


## 6.1 HTTP Ingress

### 6.1.1 Configure HTTP Ingress

First, we will create two applications. We will then use BNK to send traffic to the correct app.
```bash
kubectl create ns blue
kubectl apply -f blue-app.yaml 
kubectl apply -f blue-app2.yaml
```

Then create a vlan and a gateway in order to expose the apps externally through BNK:

```bash
kubectl apply -f blue-vlan.yaml
kubectl apply -f blue-app-http-gateway.yaml
```

### 6.1.2 Test HTTP Ingress

Test the HTTP ingress. From the Jumphost, use the following commands to run tests from the Client instance.

```bash
ssh client curl http://blue.demo.net
ssh client curl http://blue2.demo.net

ssh client curl http://blue.demo.net/flag
ssh client curl http://blue2.demo.net/flag
```

![CTF challenge](images/ctf.png)

DNS entries have been configured in /etc/hosts on the client. You can verify the IP addesses if required:

```bash
ssh client dig blue.demo.net
ssh client dig blue2.demo.net
```


## 6.2 HTTPS Ingress

We can also use the GatewayAPI configuration in BNK to perform SSL off-loading.

### 6.2.1 Configure HTTPS Ingress

Verify the certificate we will use is valid and then store this in a Kubernetes secret:

```bash
openssl x509 -in secure-demo.crt -noout -subject -enddate
kubectl create secret tls tls-secret --cert=secure-demo.crt --key=secure-demo.key -n blue
```

Configure the HTTPS Gateway:
```bash
kubectl apply -f blue-app-https-gateway.yaml
```

### 6.2.2 Test HTTPS Ingress

Test the HTTP ingress. From the Jumphost, use the following commands to run tests from the Client instance.


```bash
ssh client curl https://blue.secure-demo.net
ssh client curl https://red.secure-demo.net

ssh client curl https://blue.secure-demo.net/flag
ssh client curl https://red.secure-demo.net/flag
```
![CTF challenge](images/ctf.png)

#
#### Navigation
Next: 7. [Egress](07-egress.md)  
Lab Guide [Table of Contents](00-overview.md)# 7. Configure Egress
[Home page](00-overview.md)
<details>
<summary>Table of Contents</summary>
1. Introduction<br>  
2. Kubernetes https://gitlab.com/etlawby/udf-cne/-/raw/main/bnk-2.0.0-ga/uration<br>
3. DPU https://gitlab.com/etlawby/udf-cne/-/raw/main/bnk-2.0.0-ga/uration<br>
4. BNK deployment<br>
5. L4 Ingress<br>
6. HTTP Ingress<br>
7. Egress<br>
8. BGP Routing<br>
9. Analytics<br>
10. Troubleshooting
</details>


## 7.1 Egress Overview

In this lab, we will demonstrate an F5SPKEgress configuration that will allow a host inside the Kubernetes cluster to initiate connections to hosts outside of the cluster with VXLAN.

![BNK Egress High-Level](images/egress_from_red_namespace_demo_overview.png)

This egress service is achieved by setting up a VXLAN tunnel between the Kubernetes worker node on which the application is running and the DPU node on which TMM is running.

When a host internal to the Kubernetes cluster initiates a connection with a destination outside of the cluster, routing rules are configured by the f5-spk-csrc pod on the worker node, that routes traffic to the TMM self-ip on the DPU node. The TCP packet destined for a host outside the cluster is encapsulated in a UDP packet and sent via the VXLAN tunnel to the DPU node. The worker node unwraps the UDP packet to get the TCP packet within and processes the TCP packet.

![Egress UDP VxLAN packet](images/VXLAN-demo-UDF-packet.png)

### 7.1.1 Flow of an Egress packet through TMM

![VXLAN view from TMM](images/egress-DEMO-Egress-VXLAN-view-tmm.png)

Here is an example of the first two parts of a TCP Three-way handshake traversing TMM via the VXLAN tunnel. Notice the TCP SYN packet that originated from a host inside the cluster is encapsulated in a UDP packet by the worker node. The UDP packet is sent to the TMM self-IP 10.1.20.201. TMM strips off the outer UDP and sends the TCP packet contained within to its destination address. Then, we see the reverse as the external web server responds with a SYN, ACK. The TCP packet arrives at the external interface of TMM. TMM encapsulates the TCP SYN/ACK into the payload of a UDP packet and sends the UDP packet to the ens7 interface of the worker node. The worker node unwraps the UDP-encapsulated TCP packet and processes it. 

The following BNK components need to be in place to support the egress demo:  

1. [**NetworkAttachmentDefinition:**](https://clouddocs.f5.com/bigip-next-for-kubernetes/2.0.0-GA/sriov-plugin.html?highlight=multus#multus-network-attachment-definition): Attach external and internal networks to pods.  
2. [**BNKGatewayClass:**](https://clouddocs.f5.com/bigip-next-for-kubernetes/2.0.0-GA/bnk-gatewayclass-parameters.html) Deploys BNK.  
4. [**SPKVlan:**](https://clouddocs.f5.com/bigip-next-for-kubernetes/2.0.0-GA/spk-vlan-crd.html) Configures the Traffic Management Microkernel (TMM) network interface settings: VLAN tags, Self IP, MTU, bonding, and packet hashing algorithms.

Confirm the **external** and **internal** vlans exist on **f5-tmm**.

On Jumphost:

```  
kubectl exec daemonsets/f5-tmm -c debug -- ip -br a
```   


<details markdown=1>
<summary>Example: Showing vlan added interfaces on TMM</summary>  

```bash
ubuntu@jumphost:~$ kubectl exec daemonsets/f5-tmm -c debug -- ip -br a
. . .
external         UNKNOWN        10.2.10.201/24 2001::192:168:10:201/112 fe80::9007:bcff:fe11:d5b6/64 fe80::aca5:b1ff:fe68:8d15/64 
internal         UNKNOWN        10.1.20.201/24 2001::10:1:20:201/112 fe80::5c4a:9aff:feb1:88da/64 fe80::2410:3dff:fe1b:2068/64 
```

</details>


**NOTE:** If the VLANs do not exist, check logs from the **f5-cne-controller** deployment. It is likely because of a license issue. You will need to get a new one, so contact SDE for
help.

#### Main egress lab configuration Objects

1. [**Application**](https://gitlab.com/etlawby/udf-cne/-/raw/main/bnk-2.0.0-ga/red-app.yaml): Nginx pod in the red namespace acts as a client to test outbound connectivity from within the cluster.
1. [**F5SPKSnatpool**](https://clouddocs.f5.com/bigip-next-for-kubernetes/2.0.0-GA/spk-snatpool-crd.html): Pool of SNAT IPs for translating source IPs of outgoing traffic.
1. [**F5SPKEgress**](https://clouddocs.f5.com/bigip-next-for-kubernetes/2.0.0-GA/spk-egress-crd.html?highlight=f5spkegress#vxlan-with-f5spkegress-cr): Configuration for VXLAN and enabling outbound traffic routing through the VXLAN tunnel and f5-tmm pod.
1. **Test**: Use `curl` from the Nginx pod to verify traffic flow through the VXLAN tunnel and SNAT a host `10.1.10.8:80` outside of the cluster.

---
&nbsp;
&nbsp; 

#### <span style="color:red">WORK-IN-PROGRESS</span>
> Egress VXLAN does not appear to be configured on TMM - traffic is routed via mangement network (10.1.1.x) to Client

> Egress traffic must be in different /16 to management. Therefore, CURL to Client must be Destination NAT'd from 10.2.30.101 to 10.1.30.101 in VYOS router

### 7.2. Configuration
Note: YAML files for this are located on Jumphost at `/home/ubuntu/my-bnk`


### 7.2.1 Create snatpool
Here, we will create a snatpool referenced by the **F5SPKEgress** object created in the
next step. We only listed one for IPv4 and IPv6 because we only have one **f5-tmm** pod in the
cluster. If we had multiple DPU nodes running **f5-tmm** pods, we would need at least one, or more
SNAT addresses for each **f5-tmm** pod.

```bash
kubectl create -f ~/my-bnk/red-snat.yaml
```


<details markdown=1>
<summary>Expand: The contents of `red-snat.yaml`:</summary>  

```yaml
---
apiVersion: "k8s.f5net.com/v1"
kind: F5SPKSnatpool
metadata:
  name: "red-snat"
spec:
  name: "red-snat"
  addressList:
    - - 10.1.201.211
      - 10.1.201.222
    - - 10.1.201.223
      - 10.1.201.224
```

Note that in the default deployment, multiple address lists are required to support multiple TMMs.

</details>  

<details markdown=1>
<summary>Expand: Details of the `spec` section from the **F5SPKSnatpool** definition:</summary>  

| **Field**        | **Description**                                                                                       | **Example Value**           |
|-------------------|-------------------------------------------------------------------------------------------------------|-----------------------------|
| `name`           | Defines the name of the SNAT pool within the F5 BIG-IP system.                                        | `red-snat`                  |
| `addressList`    | Lists the SNAT pool addresses (IP addresses) that can be used.                                        |                             |
| `- IPv4 Address` | Specifies an IPv4 address as part of the SNAT pool.                                                   | `10.2.10.221`               |
| `- IPv6 Address` | Specifies an IPv6 address as part of the SNAT pool.                                                   | `2001::10.2.10.221`         |

</details>

**NOTE:** Make note we just changed our **external** subnet. We will reference this again later.


### 7.2.2 Deploy Egress
Now we will create an [F5SPKEgress](https://clouddocs.f5.com/bigip-next-for-kubernetes/2.0.0-GA/spk-egress-crd.html). 
The F5SPKEgress Custom Resource (CR) enables egress connectivity for internal Pods requiring access
to external networks. The VXLAN information is also https://gitlab.com/etlawby/udf-cne/-/raw/main/bnk-2.0.0-ga/ured in this CR. The F5SPKEgress
definition will use Source Network Address Translation (SNAT) referencing the pool, named
`red-snat`, which was https://gitlab.com/etlawby/udf-cne/-/raw/main/bnk-2.0.0-ga/ured in the previous step.

**ACTION:**
Use the `egress.yaml` file to create the **F5SPKEgress** object:
```
kubectl create -f egress.yaml
```


<details>
<summary>Expand: The contents of `egress.yaml`:</summary>    

```yaml
---
apiVersion: k8s.f5net.com/v3
kind: F5SPKEgress
metadata:
  name: red-egress
spec:
  dualStackEnabled: true
  snatType: SRC_TRANS_SNATPOOL
  egressSnatpool: red-snat
  pseudoCNIConfig:
    namespaces:
      - red
    # Routing default pod interface eth0.
    # Assumes pod does not have additional interfaces https://gitlab.com/etlawby/udf-cne/-/raw/main/bnk-2.0.0-ga/ured.
    appPodInterface: eth0
    vxlan:
      create: true
      tmmInterfaceName: "internal"
      key: 100

```
</details>


<details markdown=1>
<summary>Expand: Details of the **spec** section in the egerss.yaml:</summary>  


| **Field**             | **Description**                                                                                     | **Example Value**       |
|------------------------|-----------------------------------------------------------------------------------------------------|-------------------------|
| `dualStackEnabled`     | Indicates whether dual-stack networking (support for both IPv4 and IPv6) is enabled.                | `true`                 |
| `snatType`             | Specifies the SNAT type being used.                                                                | `SRC_TRANS_SNATPOOL`   |
| `egressSnatpool`       | Name of the SNAT pool used for egress traffic.                                                     | `red-snat`             |
| `pseudoCNIConfig`      | Configuration for pseudo-CNI (Container Network Interface).                                         | N/A                    |
| `pseudoCNIConfig.namespaces` | List of namespaces part of this https://gitlab.com/etlawby/udf-cne/-/raw/main/bnk-2.0.0-ga/uration.                                       | `red`                  |
| `pseudoCNIConfig.appPodInterface` | The default pod interface used for routing (assumed to be eth0 unless additional interfaces exist). | `eth0`                 |
| `pseudoCNIConfig.vxlan.create`     | Determines if a VXLAN tunnel be created.                                                 | `true`                  |
| `pseudoCNIConfig.vxlan.tmmInterfaceName`     | Specifies the TMM VLAN interface on which the VXLAN is to be created.          | `internal`              |
| `pseudoCNIConfig.vxlan.key`     | Specifies the Virtual Network Identifier (VNI) to be used for the VXLAN tunnel.             | `100`                   |

</details>

#### **Functionality and Usage:**
This definition is designed to:
1. Enable egress traffic.  
2. Facilitate communication between Kubernetes worker and DPU nodes using an overlay network decided by BNK if not defined.  
3. Associate specific tmm interface (`internal`) with the VXLAN https://gitlab.com/etlawby/udf-cne/-/raw/main/bnk-2.0.0-ga/uration.  
4. Provide overlay connectivity for both IPv4 and IPv6 via self-IPs and peer endpoints.  
5. Maintain segmentation consistency with VNI `100`.


Example of a VXLAN UDP packet encapsulating a TCP packet with an HTTP request in it:

![BNK Egress UDP VxLAN packet](images/VXLAN-demo-UDF-packet.png)

<details markdown=1>
<summary>Expand: TMM network https://gitlab.com/etlawby/udf-cne/-/raw/main/bnk-2.0.0-ga/ before vxlan is configured</summary>  

```bash
ubuntu@jumphost:~$ kubectl exec daemonsets/f5-tmm -c debug -- ip -br a
lo               UNKNOWN        127.0.0.1/8 ::1/128 
xeth0@if14       UP             
net1@if3         UP             
net2@if4         UP             
tmm              UP             169.254.0.253/24 fc00:f5::1/64 fe80::201:23ff:fe45:6700/64 fe80::298:76ff:fe54:3210/64 
eth0             UNKNOWN        10.233.92.147/32 fe80::24e3:ddff:fe3c:af3/64 fe80::3c6d:94ff:fe56:3d15/64 
external         UNKNOWN        10.2.10.201/24 2001::10:1:10:201/112 fe80::6096:d2ff:fe6b:4683/64 fe80::e429:3eff:fef4:6ca9/64 
internal         UNKNOWN        10.1.20.201/24 2001::10:1:20:201/112 fe80::a08d:12ff:fea5:f9b/64 fe80::54ce:fcff:fe03:2067/64 
```  
</details>  

<details markdown=1>
<summary>Expand: TMM network https://gitlab.com/etlawby/udf-cne/-/raw/main/bnk-2.0.0-ga/ after vxlan is configured </summary>

```bash
ubuntu@jumphost:~$ kubectl exec daemonsets/f5-tmm -c debug -- ip -br a
lo               UNKNOWN        127.0.0.1/8 ::1/128 
xeth0@if14       UP             
net1@if3         UP             
net2@if4         UP             
tmm              UP             169.254.0.253/24 fc00:f5::1/64 fe80::201:23ff:fe45:6700/64 fe80::298:76ff:fe54:3210/64 
eth0             UNKNOWN        10.233.92.147/32 fe80::24e3:ddff:fe3c:af3/64 fe80::3c6d:94ff:fe56:3d15/64 
external         UNKNOWN        10.2.10.201/24 2001::10:1:10:201/112 fe80::6096:d2ff:fe6b:4683/64 fe80::e429:3eff:fef4:6ca9/64 
internal         UNKNOWN        10.1.20.201/24 2001::10:1:20:201/112 fe80::a08d:12ff:fea5:f9b/64 fe80::54ce:fcff:fe03:2067/64 
vxlan100         UNKNOWN        10.0.0.1/17 fd00::1/113 fe80::2cf5:aff:fe00:1/64 fe80::8c51:1cff:fe25:1d2/64 
```
</details>


<details markdown=1>
<summary>Expand: The node2 node network before vxlan is https://gitlab.com/etlawby/udf-cne/-/raw/main/bnk-2.0.0-ga/ured</summary>   

```bash
root@node2:/etc/netplan# ip -br a
lo               UNKNOWN        127.0.0.1/8 ::1/128 
ens5             UP             10.1.1.7/24 metric 100 fe80::5054:ff:fedb:1e4d/64 
ens6             UP             10.1.10.7/24 fe80::5054:ff:fe8e:ad45/64 
ens7             UP             10.1.20.7/24 fe80::5054:ff:fe97:eb0b/64 
ens8             DOWN           
nodelocaldns     DOWN           169.254.25.10/32 
vxlan.calico     UNKNOWN        10.233.118.128/32 fe80::6480:85ff:fedf:2b56/64 
calicb858d127a9@if2 UP             fe80::ecee:eeff:feee:eeee/64 
calibdb4810a695@if2 UP             fe80::ecee:eeff:feee:eeee/64 
cali70b814fc8a5@if2 UP             fe80::ecee:eeff:feee:eeee/64 
cali54339c87f7f@if2 UP             fe80::ecee:eeff:feee:eeee/64 
cali46d059639c1@if2 UP             fe80::ecee:eeff:feee:eeee/64 
calibb3aa23c18f@if2 UP             fe80::ecee:eeff:feee:eeee/64 
cali0753d262ba0@if2 UP             fe80::ecee:eeff:feee:eeee/64 
cali4c838afb5a5@if2 UP             fe80::ecee:eeff:feee:eeee/64 
cali172f88fd0be@if2 UP             fe80::ecee:eeff:feee:eeee/64 
calib0d5d063ef0@if2 UP             fe80::ecee:eeff:feee:eeee/64 
cali23b09b96817@if2 UP             fe80::ecee:eeff:feee:eeee/64 
```  

</details>

<details markdown=1>
<summary>Expand: The node2 node network after vxlan</summary>

```bash
root@node2:/etc/netplan# ip -br a
lo               UNKNOWN        127.0.0.1/8 ::1/128 
ens5             UP             10.1.1.7/24 metric 100 fe80::5054:ff:fedb:1e4d/64 
ens6             UP             10.1.10.7/24 fe80::5054:ff:fe8e:ad45/64 
ens7             UP             10.1.20.7/24 fe80::5054:ff:fe97:eb0b/64 
ens8             DOWN           
nodelocaldns     DOWN           169.254.25.10/32 
vxlan.calico     UNKNOWN        10.233.118.128/32 fe80::6480:85ff:fedf:2b56/64 
calicb858d127a9@if2 UP             fe80::ecee:eeff:feee:eeee/64 
calibdb4810a695@if2 UP             fe80::ecee:eeff:feee:eeee/64 
cali70b814fc8a5@if2 UP             fe80::ecee:eeff:feee:eeee/64 
cali54339c87f7f@if2 UP             fe80::ecee:eeff:feee:eeee/64 
cali46d059639c1@if2 UP             fe80::ecee:eeff:feee:eeee/64 
calibb3aa23c18f@if2 UP             fe80::ecee:eeff:feee:eeee/64 
cali0753d262ba0@if2 UP             fe80::ecee:eeff:feee:eeee/64 
cali4c838afb5a5@if2 UP             fe80::ecee:eeff:feee:eeee/64 
cali172f88fd0be@if2 UP             fe80::ecee:eeff:feee:eeee/64 
calib0d5d063ef0@if2 UP             fe80::ecee:eeff:feee:eeee/64 
cali23b09b96817@if2 UP             fe80::ecee:eeff:feee:eeee/64 
vxlan100         UNKNOWN        10.0.64.0/32 fd00::4000/128 fe80::2f5:aff:fe00:4000/64 
```

</details>


<details markdown=1>
<summary>Expand: TMM Virtual Servers after **F5SPKEgress** https://gitlab.com/etlawby/udf-cne/-/raw/main/bnk-2.0.0-ga/ured</summary>  

Now, there are two listeners. One for IPv4 and one for IPv6
```bash
ubuntu@jumphost:$ kubectl exec daemonsets/f5-tmm -c debug -- tmctl -d blade virtual_server_stat -s name
/tmctl -d blade virtual_server_stat -s name
name                          
------------------------------
default-red-egress-egress-ipv4
default-red-egress-egress-ipv6
```

</details>

### 7.2.3 Examine routing for application in the `red` namespace
Now that we have egress configured, `ip rules` will be set on the application node for each application pod in the red namespace to direct egress traffic to be handled by the tmm on the DPU node.

Let's have a look at the `ip rule` on the application worker node (node 2) before we create the application:

```  
ssh node2 ip rule show
```  

Let's now explore the new IP rules and rule table on node **after** the application and
service is deployed:

```bash
root@node2:/# ip rule show
0:      from all lookup local
32254:  from all to 10.233.64.0/18 lookup main
32254:  from all to 10.233.0.0/18 lookup main
32254:  from all to 10.1.0.0/16 lookup main
32254:  from 10.233.64.0/18 to 10.233.64.0/18 lookup main
32276:  from 10.233.118.129 lookup default_default-red-egress_vxlan100_ipv4_278
32766:  from all lookup main
32767:  from all lookup default
```

Let's take a look at the four `32254` rules. The rules defined here are ignored from being
processed by **f5-tmm**. Entries 1 and 2 entries are https://gitlab.com/etlawby/udf-cne/-/raw/main/bnk-2.0.0-ga/ured from **BNKGatewayClass** in
the `pseudoCNI` section via the `EXCLUDE_CIDR` environment variable. The fourth one is for the
default CNI network. So these are okay because we expect them here.

**IMPORTANT:** Notice the third `32254` entry which shows a large /16 network. The CSRC daemonset
tries to also exclude the mgmt node traffic from being processed by **f5-tmm**. It is unable to
find the netmask so it will always use `/16`. Our node mgmt network is `10.1.1.0/24`. And since it
can not find the netmask, it uses `10.1.0.0/16` as an entry. This became a problem if your
**external** SelfIP falls under the 10.1.0.0/16 entry. That was the case for us in this lab and
that is the reason why we had to use a completely different network.
**Notice the new entry `32276:  from 10.233.118.154 lookup defaultredipv4276`.** 

We can look deeper into the new table:
```bash
root@node2:/# cat /etc/iproute2/rt_tables
#
# reserved values
#
255     local
254     main
253     default
0       unspec
#
# local
#
#1      inr.ruhep
276	default_default-red-egress_vxlan100_ipv4_276
277	default_default-red-egress_vxlan100_ipv6_277

root@node2:/# ip rule show table 276
32276:	from 10.233.118.129 lookup default_default-red-egress_vxlan100_ipv4_278

root@node2:/# ip route show table from 10.233.118.129 lookup default_default-red-egress_vxlan100_ipv4_278 # Show route table of new rule
default via 10.0.0.1 dev vxlan100 metric 1234 
10.0.0.1 via 10.0.0.1 dev vxlan100
```

## 7.2.4 Testing egress
Log in to the red application pod, nginx-tcp container:

On Jumphost:
```bash
kubectl -n red exec -it deployments/nginx-deployment -c nginx-tcp -- bash
```

Make an egress request to a web server outside of the cluster which is running on the client instance in the **external** subnet (10.2.30.0/24)
```bash
curl 10.2.30.101
```

To look for this traffic, go into the f5-tmm debug container and run a `tcpdump` on the `0.0`
interface to see captures from all interfaces.

On Jumphost go into the **debug** container:
```bash
kubectl exec -it daemonsets/f5-tmm -c debug -- bash
```
<details markdown=1>
<summary>Example: vxlan100 interface showing</summary>  

```bash
ip -br a
lo               UNKNOWN        127.0.0.1/8 ::1/128 
xeth0@if14       UP             
net1@if3         UP             
net2@if4         UP             
tmm              UP             169.254.0.253/24 fc00:f5::1/64 fe80::201:23ff:fe45:6700/64 fe80::298:76ff:fe54:3210/64 
eth0             UNKNOWN        10.233.92.147/32 fe80::24e3:ddff:fe3c:af3/64 fe80::3c6d:94ff:fe56:3d15/64 
external         UNKNOWN        10.2.10.201/24 2001::10:1:10:201/112 fe80::6096:d2ff:fe6b:4683/64 fe80::e429:3eff:fef4:6ca9/64 
internal         UNKNOWN        10.1.20.201/24 2001::10:1:20:201/112 fe80::a08d:12ff:fea5:f9b/64 fe80::54ce:fcff:fe03:2067/64 
vxlan100         UNKNOWN        10.0.0.1/17 fd00::1/113 fe80::2cf5:aff:fe00:1/64 fe80::d8bd:7fff:fe64:12e2/64 
```

</details>

Now, let's start a capture to see all traffic on port 80.
```bash
tcpdump -s0 -ni 0.0 port 80
```
The above gives a lot of traffic. Here are three VLAN-only captures:
Here are captures on the three tmm VLANs that show traffic flowing through tmm:

Below show the `tcpdump` output on the **vxlan100** interface.
```bash
/tcpdump -s0 -qni vxlan100 port 80 
tcpdump: verbose output suppressed, use -v[v]... for full protocol decode
listening on red, link-type EN10MB (Ethernet), snapshot length 65535 bytes
22:58:27.997902 IP 10.0.64.1.43110 > 10.2.30.101.80: tcp 0 in slot1/tmm0 lis= port=10.1.20.7 trunk=
22:58:27.999936 IP 10.2.30.101.80 > 10.0.64.1.43110: tcp 0 out slot1/tmm0 lis=default-red-egress-egress-ipv4 port=10.1.20.7 trunk=
22:58:28.003067 IP 10.0.64.1.43110 > 10.2.30.101.80: tcp 0 in slot1/tmm0 lis=default-red-egress-egress-ipv4 port=10.1.20.7 trunk=
22:58:28.003108 IP 10.0.64.1.43110 > 10.2.30.101.80: tcp 76 in slot1/tmm0 lis=default-red-egress-egress-ipv4 port=10.1.20.7 trunk=
22:58:28.005193 IP 10.2.30.101.80 > 10.0.64.1.43110: tcp 0 out slot1/tmm0 lis=default-red-egress-egress-ipv4 port=10.1.20.7 trunk=
22:58:28.005234 IP 10.2.30.101.80 > 10.0.64.1.43110: tcp 252 out slot1/tmm0 lis=default-red-egress-egress-ipv4 port=10.1.20.7 trunk=
22:58:28.007316 IP 10.0.64.1.43110 > 10.2.30.101.80: tcp 0 in slot1/tmm0 lis=default-red-egress-egress-ipv4 port=10.1.20.7 trunk=
22:58:28.007359 IP 10.0.64.1.43110 > 10.2.30.101.80: tcp 0 in slot1/tmm0 lis=default-red-egress-egress-ipv4 port=10.1.20.7 trunk=
22:58:28.009375 IP 10.2.30.101.80 > 10.0.64.1.43110: tcp 0 out slot1/tmm0 lis=default-red-egress-egress-ipv4 port=10.1.20.7 trunk=
22:58:28.011540 IP 10.0.64.1.43110 > 10.2.30.101.80: tcp 0 in slot1/tmm0 lis=default-red-egress-egress-ipv4 port=10.1.20.7 trunk=
```

Below show the `tcpdump` output on the **internal** interface.

**Note:** Here, I removed the port 80 filters from the capture:
```bash
/tcpdump -s0 -qni internal
tcpdump: verbose output suppressed, use -v[v]... for full protocol decode
listening on internal, link-type EN10MB (Ethernet), snapshot length 65535 bytes
23:00:39.464667 IP 10.1.20.7.52746 > 10.1.20.201.4789: UDP, length 82 in slot1/tmm0 lis= port=1.2 trunk=
23:00:39.483503 ARP, Request who-has 10.1.20.7 tell 10.1.20.201, length 57
23:00:39.485608 ARP, Reply 10.1.20.7 is-at 52:54:00:97:eb:0b, length 57
23:00:39.485662 IP 10.1.20.201.6542 > 10.1.20.7.4789: UDP, length 82 out slot1/tmm0 lis=_wcard_tunnel_vxlan100 port=1.2 trunk=
23:00:39.487759 IP 10.1.20.7.52746 > 10.1.20.201.4789: UDP, length 74 in slot1/tmm0 lis=_wcard_tunnel_vxlan100 port=1.2 trunk=
23:00:39.487792 IP 10.1.20.7.52746 > 10.1.20.201.4789: UDP, length 150 in slot1/tmm0 lis=_wcard_tunnel_vxlan100 port=1.2 trunk=
23:00:39.489890 IP 10.1.20.201.6542 > 10.1.20.7.4789: UDP, length 74 out slot1/tmm0 lis=_wcard_tunnel_vxlan100 port=1.2 trunk=
23:00:39.489925 IP 10.1.20.201.6542 > 10.1.20.7.4789: UDP, length 326 out slot1/tmm0 lis=_wcard_tunnel_vxlan100 port=1.2 trunk=
23:00:39.492088 IP 10.1.20.7.52746 > 10.1.20.201.4789: UDP, length 74 in slot1/tmm0 lis=_wcard_tunnel_vxlan100 port=1.2 trunk=
23:00:39.492119 IP 10.1.20.7.52746 > 10.1.20.201.4789: UDP, length 74 in slot1/tmm0 lis=_wcard_tunnel_vxlan100 port=1.2 trunk=
23:00:39.494254 IP 10.1.20.201.6542 > 10.1.20.7.4789: UDP, length 74 out slot1/tmm0 lis=_wcard_tunnel_vxlan100 port=1.2 trunk=
23:00:39.496431 IP 10.1.20.7.52746 > 10.1.20.201.4789: UDP, length 74 in slot1/tmm0 lis=_wcard_tunnel_vxlan100 port=1.2 trunk=
```

Below show the `tcpdump` output on the **external** interface.
```bash
/tcpdump -s0 -qni external port 80
tcpdump: verbose output suppressed, use -v[v]... for full protocol decode
listening on external, link-type EN10MB (Ethernet), snapshot length 65535 bytes
23:02:31.000837 IP 10.2.10.221.25897 > 10.2.30.101.80: tcp 0 out slot1/tmm0 lis=default-red-egress-egress-ipv4 port=1.1 trunk=
23:02:31.002844 IP 10.2.30.101.80 > 10.2.10.221.25897: tcp 0 in slot1/tmm0 lis=default-red-egress-egress-ipv4 port=1.1 trunk=
23:02:31.005048 IP 10.2.10.221.25897 > 10.2.30.101.80: tcp 0 out slot1/tmm0 lis=default-red-egress-egress-ipv4 port=1.1 trunk=
23:02:31.005108 IP 10.2.10.221.25897 > 10.2.30.101.80: tcp 76 out slot1/tmm0 lis=default-red-egress-egress-ipv4 port=1.1 trunk=
23:02:31.007180 IP 10.2.30.101.80 > 10.2.10.221.25897: tcp 0 in slot1/tmm0 lis=default-red-egress-egress-ipv4 port=1.1 trunk=
23:02:31.007213 IP 10.2.30.101.80 > 10.2.10.221.25897: tcp 252 in slot1/tmm0 lis=default-red-egress-egress-ipv4 port=1.1 trunk=
23:02:31.009318 IP 10.2.10.221.25897 > 10.2.30.101.80: tcp 0 out slot1/tmm0 lis=default-red-egress-egress-ipv4 port=1.1 trunk=
23:02:31.009358 IP 10.2.10.221.25897 > 10.2.30.101.80: tcp 0 out slot1/tmm0 lis=default-red-egress-egress-ipv4 port=1.1 trunk=
23:02:31.011363 IP 10.2.30.101.80 > 10.2.10.221.25897: tcp 0 in slot1/tmm0 lis=default-red-egress-egress-ipv4 port=1.1 trunk=
23:02:31.013547 IP 10.2.10.221.25897 > 10.2.30.101.80: tcp 0 out slot1/tmm0 lis=default-red-egress-egress-ipv4 port=1.1 trunk=
```

In my app Nginx pod, I also have a [netshoot](https://github.com/nicolaka/netshoot) container with tools unavailable on the Nginx container in the pod.
To exec into the netshoot container of the pod specify it in the -c of the exec command:  

```bash
kubectl -n red exec -it deployments/nginx-deployment -c netshoot -- bash
```

Here is a traceroute showing the egress path:
```bash
nginx-deployment-797bf99b5c-ctmwr:~# traceroute -n 10.2.30.101
traceroute to 10.2.30.101 (10.2.30.101), 30 hops max, 46 byte packets
 1  10.1.1.7  0.007 ms  0.005 ms  0.005 ms
 2  10.0.0.1  4.599 ms  1.986 ms  1.941 ms
 3  10.2.30.101  18.913 ms  3.009 ms  2.752 ms
 ```

 - 10.1.1.7 is **ens5** on the node2 node ip 
 - 10.0.0.1 is **vxlan100** interface on **f5-tmm** container
 - 10.2.30.101 is the web server outside of the cluster

### Appendix:
#### Appendix A: File reference:
- [egress.yaml](https://gitlab.com/etlawby/udf-cne/-/raw/main/bnk-2.0.0-ga/egress.yaml)
- [red-app.yaml](https://gitlab.com/etlawby/udf-cne/-/raw/main/bnk-2.0.0-ga/red-app.yaml)
- [snatpool.yaml](https://gitlab.com/etlawby/udf-cne/-/raw/main/bnk-2.0.0-ga/snatpool.yaml)
- [csrc.yaml](https://gitlab.com/etlawby/udf-cne/-/raw/main/bnk-2.0.0-ga/csrc.yaml)


#
#### Navigation
Next: 8. [BGP Routing](08-routing.md)  
Lab Guide [Table of Contents](00-overview.md)




# 8. Dynamic Routing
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


## 8.1 Configure eBGP

#### <span style="color:red">WORK-IN-PROGRESS</span>
> Peer BGP using both VLAN self-ips and add route-map to filter. The external-vlan can be removed.

```bash
kubectl apply -f external-vlan.yaml 
```

```bash
kubectl apply -f zebos-conf.yaml 
```

```bash
ssh vyos@access-router
configure
set protocols bgp system-as 64521
set protocols bgp peer-group bnk-peer-group remote-as 64522
set protocols bgp peer-group bnk-peer-group address-family ipv4-unicast 
set protocols bgp peer-group bnk-peer-group update-source 10.1.10.5
set protocols bgp peer-group bnk-peer-group bfd
set protocols bgp neighbor 10.1.201.201 peer-group bnk-peer-group
set protocols bgp neighbor 10.1.201.202 peer-group bnk-peer-group
set protocols bgp neighbor 10.1.202.201 peer-group bnk-peer-group
set protocols bgp neighbor 10.1.202.202 peer-group bnk-peer-group
delete protocols static route 172.16.201.0/24
delete protocols static route 172.16.202.0/24
commit
save
```

**IMPORTANT:** The Access Router is configured with Static Routes. These take priority over Dynamic Routes, so should be removed once BGP is configured. 

## 8.2 Testing

Connect to the Access Router and inspect the routes learned via BGP from BNK.

```bash
ssh vyos@access-router
show interfaces 
show ip bgp summary 
show ip bgp
show bfd peers brief
```


#### Navigation
Next: 9. [Analytics](09-analytics.md)  
Lab Guide [Table of Contents](00-overview.md)# 9. Analytics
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

## 9.1 Deploy Prometheus and Grafana

```bash
kubectl create ns f5-analytics
kubectl apply -f otel-certs.yaml -n default
kubectl apply -f prometheus.yaml -n f5-analytics
kubectl apply -f grafana.yaml -n f5-analytics 
```

## 9.2 Explore BIG-IP Next telemetry through Grafana

We will access the deployed Grafana web user interface through the link provided as part of the lab. Open a browser to your lab Grafana URL.

![Grafana Login](images/grafana-login.png)

The default credentials are:

- username: admin  
- password: admin

You will be prompted to change the password. Go ahead and do that or Skip it.

Navigate to Dashboard and then load the F5 BNK Dashboard. You will see there are some example Visualization defined for TMM (data path), ACLs, and then per Red and Blue tenants.

You’ve already seen the commands to generate traffic which ingresses and egress Red and Blue tenants.

Generate traffic from the client ingressing the cluster to your red (http://red.demo.net) or blue (http://blue.demo.net) virtual servers. Observe their traffic visualizations.

See if you can use kubectl exec to generate traffic from the ‘red’ and ‘blue’ pods to your egressing towards the client (http://10.2.30.101) web services. Observe their traffic visualizations.

In our lab we demonstrated a few things:

Kubernetes cluster concepts and details which make BIG-IP Next for Kubernetes valuable

How BIG-IP Next for Kubernetes is installed and works with the infrastructure and services

How Kubernetes workloads deployed in Kubernetes namespace tenants get BIG-IP Next for Kubernetes application delivery and security for both ingress and egress traffic.

#
#### Navigation
Next: 10. [Troubleshooting](10-troubleshooting.md)  
Lab Guide [Table of Contents](00-overview.md)# 10.1 Logs and Configuration

In this lab we are going to cover system logs and kubernetes logs.  We will also review some of the kubernetes managed configurations.  Finally we will cover how to enable QKView functionality, generate a QKview request, collect the output and delete the QKView tarball from the kubernetes storage when done.

## 10.1.1 Logs

There are system log and kubernetes logs available.  When looking at system logs you might consider checking the host for possible systemd units of interest. You may review kubernetes logs when you are looking for more detailed object issues or runtime problems.  However, these can also show up in the system logs.

### Systemd logs

In this example we are looking for any systemd units for a wide range of services but we will likely only find, containerd, rdma-nndd and kubelet on our GSlab hardware.  Keep in mind that you may need to pull these logs from a number of systems.  The Blue Field 3 card is an independent server so you should log in there and discover which systemd units are available there too.

```bash
systemctl list-units --type=service |grep -Ei 'kube|container|blue|rdma|docker|cri|runc|flannel|cni|calico|weave|etcd'
```

When searching the logs you list the unit using **-u** to identify the service, **--no-pager** to stream all the content at once and avoid truncating content.  Then pass it to less for navigation and searching.

```bash
sudo journalctl -u kubelet --no-pager | less
```

You can also view the last hour of logs, all logs since yesterday or set a number of lines to view.

```bash
sudo journalctl -u  kubelet  --since "1 hour ago" | less
sudo journalctl -u  kubelet  --since yesterday --no-pager | less
```

Limit to a set number of lines.

```bash
sudo journalctl -u  kubelet --no-pager -n 200 | less
```

#### Kubernetes Logs

You can also find a lot of BNK related kubernetes logs.  Most pods have just one container but some have multiple logs.  In this case you can request logs from a specific container or request all the logs at once. You can request the logs by referencing the deployed POD name or using the daemon set or deployment name.  To simplify the examples we are using the daemonset and deployment names. However at times you may want to check the logs on a particular POD deployed as part of that deployment or daemonset and in that case you will need to use the dynamically generated POD name to find the logs.

The CSRC (Calico Static Route Configuration) pod manages the VXLAN configurations.  If you notice that your IP rules are missing or not cleaned up sometimes this can be resolved by restarting the CSRC pod on the node in question.

```bash
kubectl -n f5-utils logs daemonsets/f5-spk-csrc
```

Now scale your nginx deployment up and monitor the csrc logs to see the updates.  Notice the new IP rules added.

```bash
ip rule show
kubectl scale deployment -n red nginx-deployment --replicas=3
kubectl -n red get pods -owide
kubectl -n f5-utils logs daemonsets/f5-spk-csrc
ip rule show
```

If you are looking for logs related to the Kubernetes API you might review the logs found in the **f5-cne-controller** POD.

```bash
kubectl logs deployments/f5-cne-controller | less
```

You can get a list of container names within a deployment or pod by using one of the lines below.

```bash
# For container names within a pod
kubectl get f5-tmm-xxxx -o jsonpath='{.spec.containers[*].name}{"\n"}'

# For container names within a deployment
kubectl get daemonsets.apps/<name> -o jsonpath='{.spec.template.spec.containers[*].name}{"\n"}' 
```

If you felt unsure of which of the 6 PODs to query you might all the logs from all containers, you can do this using **--all-containers**.

```bash
kubectl logs deployments/f5-cne-controller --all-containers | less
```

When there are license issues one of the impacts is the inability to create VLANS.  You may want to review the f5-lic-helper in the f5-cne-controller POD for indications of any licensing issues.

```bash
kubectl logs deployments/f5-cne-controller -c f5-lic-helper | less
```

It is common to have issues with the networking and the **multus-shim**.  This is often manifest in
errors about problems with a sandbox creation and network connections.
If you encounter issues where a multus pod isn't coming up, you'll need to delete the **multus-shim** located
at `/opt/cni/bin/multus-shim` on the host then restart the problematic pod. We've noticed this
specific behavior happening in our environment especially when we restart the host.

```bash
kubectl -n kube-system logs daemonsets/kube-multus-ds | less
```

The fix for these issues is often restarting multus, or deleting the multus shim on the node in question (/opt/bin/cni/multus-shim) and restart multus.

If there are issues creating virtual interfaces, scalable functions, or other SRVIOV related tasks you may want to review the logs in the sriov-device-plugin POD. You can also see the value for the **network-attachment-definition** the POD located in these logs too.  Problems with the syntax in this object can cause problems with the POD and related network interfaces.

```bash
kubectl -n kube-system logs daemonsets/kube-sriov-device-plugin | less
```

### 10.1.2 Kubernetes Events

Events are system-generated records of state changes or significant occurrences in the cluster.  The events come mostly from Kubernetes controllers like the Scheduler, Kubelet, Deployment controller, etc.  The purpose of the events is to give a high-level view of what is happening with the objects.  However, these events are often not sorted by the time and rather by when they were inserted into the etcd database.  We are able to change the output of the events when printed to screen.  In an earlier lab we showed how to create a variable for sort by time.  We can also sort by lastTimeStamp which at times be a better reflection of when an event actually occurred.

```bash
export sbat='--sort-by.lastTimestamp'
```

Kubernetes Logs are the output generated by applications and system components Pods, containers, Kubelet, Controller Manager, etc.  This come from the stdout/stderr streams of containers or components and these are typically more helpful when debug application behavior and looking for detailed runtime information.

Here are some tips on gathering events.

You can use the describe directive to see events related to a object such as a node or pod. The events are listed at the bottom of the output.

```bash
kubectl describe node $HOSTNAME
kubectl -n red describe deployments.apps nginx-deployment
```

You can also review all the events in the cluster and sort is by Creation Time or Last Time stamp.

```bash
kubectl get events -A --sort-by=.metadata.creationTimestamp
kubectl get events -A --sort-by=.lastTimestamp
```

### 10.1.3 Configuration files

You may at times want to review or even edit the running configuration for the SPK instance. In this lab environment we have called the instance **bnkgatewayclass-sample**. This can be accomplished using kubectl edit or get.

You can edit the configuration using **kubectl edit**.

```bash
 kubectl edit bnkgatewayclasses.k8s.f5.com bnkgatewayclass-sample
```

Confirming the nvidia interfaces defined in the network attachment definitions can be helpful.

```bash
kubectl get network-attachment-definitions.k8s.cni.cncf.io sf-external -o yaml
```

The order of the networks configured for TMM matters, it should be **external** and then **internal**.  You can view this configuration file directly using kubectl edit.

**NOTE:** You can only edit this if your **BNKGatewayClass** has `maintenanceMode` enabled.

```bash
kubectl edit daemonset/f5-tmm
```  

#### Navigation
Up: 10. [Troubleshooting](../09-troubleshooting.md)  
Lab Guide [Table of Contents](00-overview.md)

# 10.2 QKview

We will cover how to enable QKView functionality, generate a QKview request, collect the output and
delete the QKView tarball from the kubernetes storage when done.

**qkview** is a diagnostic API developed by F5 Networks. It is primarily used in conjunction with
BIG-IP systems but it has been ported over to the Kubernetes based solutions that F5 is creating.
The implementation is different and the feature set is not always lined up with the traditional
implementation but it is still used to collect a snapshot of the target in question.

The QKView API is on the **f4-spk-cwc** pod so we will be making API calls to this service when
we are working with QKView.

![QKView API](images/qkview.png)

* The API is exposed via a **NodePort**
* The endpoint **f5-spk-cwc.f5-utils** is used.
  - An entry is added to `/etc/hosts` so that endpoint resolves to one of the k8s nodes.

## 10.2.1 Request a QKView

We can collect QKView by using the API. We will be using `curl` in the example here.

We will be referencing the [QKView](https://clouddocs.f5.com/products/bigip-next/mgmt-api/latest/ApiReferences/bigip_public_api_ref/r_spk_qkview.html)
API for the steps below.

We are also able to collect logs from BNK container or pods. In order to do this, you must be sure
to enable telemetry located in BNKGatewayClass. A snippet of the config is shown below.

```yaml
apiVersion: k8s.f5.com/v1
kind: BNKGatewayClass
spec:
  telemetry:
    loggingSubsystem:
      enabled: true
    metricSubsystem:
      enabled: true
```

This wil result in two things:
1. A **fluentbit** container running in each BNK pod
1. A **toda-fluentd** pod running in the **f5-utils** namespace.

Now, let's go ahead and bring up this BNK environment from the **Jumphost**. The remaining
portions of this lab is completed on the the **Jumphost**.

```bash
cd /home/ubuntu/udf/uc-files/uc3-qkview/lab
bash pre-setup.sh
```

**NOTE:** If an error with VLANs, Egress, or SNATPool occurs when running the script, wait about
a minute and try again.

Wait until BNK Pods are up and *Running*. And we can start the QKView process.

1. We will be using certificates generated during the CWC steps where you ran the `gen_cert.sh` script.
This was already completed in your UDF environment so we do not need to redo this.
In this lab, we've moved the certificates of interest to `/home/ubuntu/udf/cwc_api/`. If you need
to get them for your own system, navigate to the directory where you ran that script.
The certificates required are:
    * Client Certificate: api-server-secrets/ssl/client/certs/client_certificate.pem
    * Client Key: api-server-secrets/ssl/client/secrets/client_key.pem
    * CA Certificate: api-server-secrets/ssl/ca/certs/ca_certificate.pem

1. Get your **Admin Token** by running the following command.

    ```bash
    kubectl get secret cwc-auth-token -n f5-utils -o jsonpath="{.data.token}" | base64 --decode; echo ""
    export ADMIN_TOKEN=$(kubectl get secret cwc-auth-token -n f5-utils -o jsonpath="{.data.token}" | base64 --decode)
    ```

1. Now lets do a sanity check by running the following API call to CWC, On **Jumphost**.

    ```bash
    curl \
      --cert /home/ubuntu/udf/cwc_api/client_certificate.pem \
      --key /home/ubuntu/udf/cwc_api/client_key.pem \
      --cacert /home/ubuntu/udf/cwc_api/ca_certificate.pem \
      -H "Authorization: Bearer $ADMIN_TOKEN" \
      https://f5-spk-cwc.f5-utils:30881/status | jq
    ```

    **NOTE:** If you encounter an error, wait about a minute and try again. The API might not be
    ready yet.

    <details markdown=1><summary>Example output</summary>

    ```bash
    ubuntu@jumphost:~/udf/cwc_api$ curl --cert /home/ubuntu/udf/cwc_api/client_certificate.pem \
      --key /home/ubuntu/udf/cwc_api/client_key.pem  --cacert /home/ubuntu/udf/cwc_api/ca_certificate.pem \
      -H "Authorization: Bearer $ADMIN_TOKEN"  https://f5-spk-cwc.f5-utils:30881/status | jq
    {
      "Status": {
        "ClusterDetails": {
          "Name": "My Cluster"
        },
        "LicenseDetails": {
          "DigitalAssetID": "9967008a-e8c2-4517-a447-bfad36e6c5b8",
          "EntitlementType": "paid",
          "LicenseExpiryDate": "2025-05-12T00:00:00Z",
          "LicenseExpiryInDays": "21"
        },
        "LicenseStatus": {
          "State": "Verification Complete"
        }
      },
      "TelemetryStatus": {
        "NextReport": {
          "StartDate": "2025-04-17 16:16:29 +0000 UTC",
          "EndDate": "2025-04-30 16:16:29 +0000 UTC",
          "State": "Telemetry In Progress"
        }
      }
    }
    ```

    </details>

1. Now lets go ahead and create a QKView via the API.
    ```bash
    curl \
      --cert /home/ubuntu/udf/cwc_api/client_certificate.pem \
      --key /home/ubuntu/udf/cwc_api/client_key.pem \
      --cacert /home/ubuntu/udf/cwc_api/ca_certificate.pem \
      -H "Authorization: Bearer $ADMIN_TOKEN" \
      -X POST \
      https://f5-spk-cwc.f5-utils:30881/v1/qkview
    ```

    Your output should look like the following:
    ```bash
    ubuntu@jumphost:~/udf/cwc_api$ curl --cert  /home/ubuntu/udf/cwc_api/client_certificate.pem --key /home/ubuntu/udf/cwc_api/client_key.pem  --cacert /home/ubuntu/udf/cwc_api/ca_certificate.pem -H "Authorization: Bearer $ADMIN_TOKEN" -X POST https://f5-spk-cwc.f5-utils:30881/v1/qkview
    {"id":"b011c5e2-c911-4d90-b487-63cb98e69b38", "filename":"b011c5e2-c911-4d90-b487-63cb98e69b38"}
    ```

1. Manually save the *id* to a variable for later use.

    ```bash
    export qkview_id=<ID_VALUE>
    ```

1. You can get status details by using the **id** from the response. If there are any failures when
collecting the **qkview**, you will see those messages in the response. 

    ```bash
    curl \
      --cert /home/ubuntu/udf/cwc_api/client_certificate.pem \
      --key /home/ubuntu/udf/cwc_api/client_key.pem \
      --cacert /home/ubuntu/udf/cwc_api/ca_certificate.pem \
      -H "Authorization: Bearer $ADMIN_TOKEN" \
      https://f5-spk-cwc.f5-utils:30881/v1/qkview/${qkview_id}/status | jq
    ```

    <details markdown=1><summary>Example output</summary>

    ```bash
    {
      "status": "Completed",
      "nested": {
        "/var/qkview/b011c5e2-c911-4d90-b487-63cb98e69b38/cluster-info.tar.gz": {
          "status": "Completed"
        },
        "b011c5e2-c911-4d90-b487-63cb98e69b38": {
          "status": "Completed"
        },
        "hostname": {
          "status": "Completed"
        },
        "kube-info": {
          "status": "Completed",
          "nested": {
            "kube: /v1, Resource=events": {
              "status": "Completed"
            },
            "kube: /v1, Resource=nodes": {
              "status": "Completed"
            },
            "kube: /v1, Resource=pods": {
              "status": "Completed"
            },
            "kube: apiextensions.k8s.io/v1, Resource=customresourcedefinitions": {
              "status": "Completed"
            },
            "kube: k8s.f5.com/v1, Resource=bnkgatewayclasses": {
              "status": "Completed"
            },
            "kube: metrics.k8s.io/v1beta1, Resource=pods": {
              "status": "Completed"
            }
          }
        },
        "pods": {
          "status": "Completed",
          "nested": {
            "f5-cne-controller-6cb9d99dd6-5f6kp-f5-cne-controller-bnkgatewayclass-sample-default.default": {
              "status": "Completed"
            },
            "f5-cne-controller-6cb9d99dd6-5f6kp-f5-lic-helper.default": {
              "status": "Completed"
            },
            "f5-cne-controller-6cb9d99dd6-5f6kp-f5-tmm-pod-manager.default": {
              "status": "Completed"
            },
            "f5-observer-0-f5-observer.default": {
              "status": "Completed"
            },
            "f5-observer-operator-58749f8d4f-ndvv8-f5-observer-operator.default": {
              "status": "Completed"
            },
            "f5-observer-receiver-0-f5-observer-receiver.default": {
              "status": "Completed"
            },
            "f5-tmm-2g7s5-debug.default": {
              "status": "Completed"
            },
            "f5-tmm-2g7s5-f5-tmm.default": {
              "status": "Completed"
            },
            "f5-tmm-2g7s5-f5-toda-tmstats.default": {
              "status": "Completed"
            }
          }
        },
        "tarball: /var/qkview/b011c5e2-c911-4d90-b487-63cb98e69b38/b011c5e2-c911-4d90-b487-63cb98e69b38.tar.gz": {
          "status": "Completed"
        },
        "validations": {
          "status": "Completed",
          "nested": {
            "logql/validator: {app=\"qkview\"} | logfmt | vlan=\"vla ...": {
              "status": "Completed"
            },
            "logql/validator: {app=\"qkview\"} |~ \"info\"": {
              "status": "Completed"
            },
            "validation/filename: \"b011c5e2-c911-4d90-b487-63cb98e69b38\"": {
              "status": "Completed"
            },
            "validation/namespace": {
              "status": "Completed"
            },
            "validation/pattern: \"*\"": {
              "status": "Completed"
            },
            "validation/pattern: \"f5-cne-*\"": {
              "status": "Completed"
            },
            "validation/pattern: \"f5-tmm*\"": {
              "status": "Completed"
            },
            "validation/pattern: \"f5-tmm*/*\"": {
              "status": "Completed"
            },
            "validation/uniquefile: \"b011c5e2-c911-4d90-b487-63cb98e69b38\"": {
              "status": "Completed"
            }
          }
        }
      }
    }
    ```
    </details>

1. We can now download this qkview.

    ```bash
    curl \
      --cert /home/ubuntu/udf/cwc_api/client_certificate.pem \
      --key /home/ubuntu/udf/cwc_api/client_key.pem \
      --cacert /home/ubuntu/udf/cwc_api/ca_certificate.pem \
      -H "Authorization: Bearer $ADMIN_TOKEN" \
      https://f5-spk-cwc.f5-utils:30881/v1/qkview/${qkview_id}/download \
      --output qkview.tgz
    ```

1. Once it is downloaded, you can go ahead and untar the file.
    ```bash
    tar -xvf qkview.tgz
    ```

    From here, you will see yaml information of all the pod.

    ```bash
    ls qkview/filesystem/kube/v1/Event/<K8S_NAMESPACE>/ # Contains yaml configuration at all k8s Events
    ls qkview/filesystem/kube/v1/Pod/<K8S_NAMESPACE>    # Contains yaml configuration
    ls qkview/subpackages/                              # Contains yaml configurations component's package as a tarball
    ls qkview/manifest.json                             # The BNK manifest used for deployment
    ```

### 10.1.3 Getting BNK Logs

Logs from BNK Pods will be located in the toda-fluentd subpackage. We will now untar this subpackage
to find those logs.

1. Let's start by navigating to qkview/subpackages

    ```bash
    cd qkview/subpackages
    ```

1. You will notice the **f5-toda-fluentd-xxxxxxxxxx-xxxxx-f5-fluentd.f5-utils.tar.gz** package. We
will untar this file.

    ```bash
    tar -xvf f5-toda-fluentd-799ff854c4-bggrn-f5-fluentd.f5-utils.tar.gz
    ```

1. The location where you will see logs from the BNK pods are located at `qkview/filesystem/var/log/f5`.

    ```bash
    ls -la qkview/filesystem/var/log/f5/
    ```

    <details markdown=1>
    <summary>Example output</summary>  

    ```bash
    ubuntu@jumphost:~/udf/uc-files/uc3-qkview/lab/qkview/subpackages$ ls -la qkview/filesystem/var/log/f5/
    total 76
    drwxrwxr-x 19 ubuntu ubuntu 4096 Apr 22 07:28 .
    drwxrwxr-x  3 ubuntu ubuntu 4096 Apr 22 07:28 ..
    drwxrwxr-x  3 ubuntu ubuntu 4096 Apr 22 07:28 f5-cne-controller
    drwxrwxr-x  4 ubuntu ubuntu 4096 Apr 22 07:28 f5-coremond
    drwxrwxr-x  3 ubuntu ubuntu 4096 Apr 22 07:28 f5-crdconversion
    drwxrwxr-x  2 ubuntu ubuntu 4096 Apr 22 07:28 f5-dssm-db-0
    drwxrwxr-x  2 ubuntu ubuntu 4096 Apr 22 07:28 f5-dssm-db-1
    drwxrwxr-x  2 ubuntu ubuntu 4096 Apr 22 07:28 f5-dssm-db-2
    drwxrwxr-x  2 ubuntu ubuntu 4096 Apr 22 07:28 f5-dssm-sentinel-0
    drwxrwxr-x  2 ubuntu ubuntu 4096 Apr 22 07:28 f5-dssm-sentinel-1
    drwxrwxr-x  2 ubuntu ubuntu 4096 Apr 22 07:28 f5-dssm-sentinel-2
    drwxrwxr-x  2 ubuntu ubuntu 4096 Apr 22 07:28 f5-ipam-ctlr-798f96448-4ccj4
    drwxrwxr-x  2 ubuntu ubuntu 4096 Apr 22 07:28 f5-observer-0
    drwxrwxr-x  3 ubuntu ubuntu 4096 Apr 22 07:28 f5-observer-operator
    drwxrwxr-x  2 ubuntu ubuntu 4096 Apr 22 07:28 f5-observer-receiver-0
    drwxrwxr-x  3 ubuntu ubuntu 4096 Apr 22 07:28 f5-rabbit
    drwxrwxr-x  3 ubuntu ubuntu 4096 Apr 22 07:28 f5-spk-cwc
    drwxrwxr-x  3 ubuntu ubuntu 4096 Apr 22 07:28 f5-tmm
    drwxrwxr-x  3 ubuntu ubuntu 4096 Apr 22 07:28 flo-f5-lifecycle-operator
    ```
    </details>

1. Within each of the folders are log files. You can use your tool of choice, such as `less`, to
view the logs.

## Resources

[Clouddocs: BNK QKView](https://clouddocs.f5.com/bigip-next-for-kubernetes/2.0.0-GA/spk-qkview-ihealth.html)  
[QKView API](https://clouddocs.f5.com/products/bigip-next/mgmt-api/latest/ApiReferences/bigip_public_api_ref/r_spk_qkview.html)  

#### Navigation
Up: 10. [Troubleshooting](../09-troubleshooting.md)  
Lab Guide [Table of Contents](00-overview.md)

# Qkview and Logs

![F5 Red Ball](images/f5-ball.jpg)


Section 1: [Qkview](./qkview.md)  
Section 2: [Logs](./logs.md)  



Next: [Qkview](qkview.md)     
Top Page: [BIG-IP NEXT for Kubernetes, V2.0.0 UDF Lab Introduction-Overview](00-overview.md)  

#### Navigation
Next: 10. [Analytics](10-analytics.md)  
Lab Guide [Table of Contents](00-overview.md)[Lab Guide](00-overview.md)

[Lab Guide](00-overview.md)

