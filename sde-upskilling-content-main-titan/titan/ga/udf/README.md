# Titan UDF Lab landing page

1. [Introduction / Overview](README.md)  
   [Prerequisites](#prerequisites-for-labs)  
   [UDF Lab Details](#udf-environment)  

2. [Use Case 1: Ingress](use-case1-ingress/README.md)  
   [Demo](use-case1-ingress/demo/README.md)  
   [Lab](use-case1-ingress/lab/README.md)  

3. [Use Case 2: Egress](use-case2-egress/README.md)  
   [Demo](use-case2-egress/demo/README.md)  
   [Lab](use-case2-egress/lab/README.md)  

4. [Use Case 3: Qkview & Logs](use-case3-qkview/README.md)  
   [qkview](./use-case3-qkview/qkview/README.md)      
   [Logs](use-case3-qkview/./logs/README.md)    


* To get here: **https://go/sde-titan-udf**  

* Slide Deck on SharePoint: [Titan UDF Lab Deck](https://f5.sharepoint.com/:p:/r/sites/gscoesde/Shared%20Documents/00%20-%20SDE%20Engineering%20Delivery%20Documents/SDE-NPI%20NPI%20Delivery/Titan%20-%20SPK%20BNK/General%20Availability%20(GA)/udf/sde-titan-udf-lab-upskilling.pptx?d=we3cdb4f3a22e42b9bcfdc7ab319640b1&csf=1&web=1&e=Zgl21C)  

* BNK in CloudDocs(*Recommended*): [BNK on Nvidia BlueField-3 DPU Documentation](https://clouddocs.f5.com/bigip-next-for-kubernetes/2.0.0-GA/)  
    - **Great docs!** This is the best place to get official details about the Titan flavor of BNK.


## BIG-IP Next for Kubernetes, v2.0 

BIG-IP Next for Kubernetes (BNK) runs TMM in a containerized environment. The predecessors to BNK are CNF and SPK. Currently, we have 3 code bases: SPK, CNF, and Titan. They plan to merge into one common codebase called BIG-IP Next for Kubernetes, v2.0, or BNK. Titan refers explicitly to the ARM flavor of BNK, intended to run on Nvidia BlueField-3 DPU systems.

The Control Plane function runs on other nodes, not the DPU node. This arrangement, offloading networking tasks to the DPU, conserves CPU resources in the cluster for applications and GPU-related workloads.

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


All of the above is pre-set up in the UDF lab.

At this point, the system is prepared to launch a pod that runs TMM.

#### [BIG-IP Next for Kubernetes](https://clouddocs.f5.com/bigip-next-for-kubernetes/2.0.0-GA/bnk-install-bnk.html)  

>The BIG-IP Next for Kubernetes is deployed through the application of the BnkGatewayClass CR, which allows users to specify the desired state of the BIG-IP Next for Kubernetes cluster. The F5 Lifecycle Operator (FLO) utilizes this BnkGatewayClass CR as an input file to instantiate the BIG-IP Next for Kubernetes component CRs, which deploy the necessary BIG-IP Next for Kubernetes pods with predefined configurations. At the same time, the IPAM Operator utilizes the IPAM Controller CR, created by FLO, as an input file to deploy the IPAM Controller. For information on the bnkgatewayclass spec parameters featured in this example, or for a comprehensive list of available parameters that a user can use to define the desired state of BIG-IP Next for Kubernetes, see [bnkgatewayclass CRD parameters](https://clouddocs.f5.com/bigip-next-for-kubernetes/2.0.0-GA/bnk-gatewayclass-parameters.html).   

---


### How does this <s>doos</s> does what it does?  

A simplified version of how BNK works is that when you instantiate the BnkGatewayClass custom resource (CR), among other objects, it will spin up F5-TMM pods that are part of a daemon set, and an F5-CNE-Controller pod. In the example of an Ingress setup, the f5-cne-controller (pod) will recognize the GatewayClass.  Creating a new Gateway object will prompt the f5-cne-controller to update the TMM configuration to process the traffic the configured gateway accepts, routing it to the application pod. In other words, you create a gateway in a namespace. The f5-cne-controller will register the change and configure TMM to handle the connection.   

We will cover both ingress and egress in the labs.

---  

&nbsp;
&nbsp;

## Prerequisites for labs

### Start the UDF
UDF SDE Titan base-lab BP:
[SDE UDF Titan lab-base](https://udf.f5.com/b/a3b09330-04c3-4799-9fb4-5dd7d6ee65a5)

Follow the link above, deploy, and then start this Blueprint. Starting the lab can take approximately 10 minutes.


## UDF Environment
![green nodes](images/intro-overview/nodes_green.png)

<details markdown="1">
<summary>Expand: How to access VMs in UDF via SSH from your local computer</summary>

In your deployment enter **Components**(tab) > **Access**(dropdown) > **SSH**.
>***Note:*** You have to add your public key to your UDF profile to SSH into UDF
>For instructions on SSH from localhost to host in UDF, see:  [UDF Accessing a component via SSH](https://help.udf.f5.com/en/articles/3347769-accessing-a-component-via-ssh)

##### Note on UDF Group Limits:
If you encounter an error saying, **"You don't have deployment resources available to you in this group. Contact a group manager or UDF administrator if you need to create a deployment in this group,"** Follow these steps:

###### Finding if Your Group Has a Manager:
**Note: that not all groups have managers.**

1. Click on the "People" tab in the left sidebar.
1. Type your name in the search bar.
1. Click "Details" on your record to see which groups you belong to.
1. Click "Details" on a group to view its information page.
1. On the group's information page, check the "Managers" tab to see the managers.
1. If there is a manager, ask them to adjust your limits.
1. If your group does not have a manager, proceed to the next section.

##### Requesting Resources for Groups Without Managers:
*Note: The chat service is monitored from 8:00 AM to 5:00 PM Pacific Time.*
- Contact us via this chat for the fastest way to get resources.
- Provide a list of user emails.
- It helps if these users have signed in at least once at [https://udf.f5.com](https://udf.f5.com) using the "F5 Employees / Contractors" button.
- If users haven't signed in ahead of time and need more resources, they can click on this chat bubble to request them.

</details>



### Lab environment
We have configured a Unified Development Framework (UDF) lab environment to simulate Titan running in a cluster containing Nvidia DPUs. We will use these to get hands-on experience creating and testing Big-IP Next for Kubernetes 2.0 data-plane configuration.

The UDF has most of the pre-configured environment ready to start deploying configurations.

#### Preinstalled/Pre-configured
- Container Network Interface [CNI](https://www.cni.dev/) plugins
    - [Calico](https://docs.tigera.io/calico/latest/about) to handle the default k8s networking
- Container Network Interface (CNI)) - [Multus](https://github.com/k8snetworkplumbingwg/multus-cni/blob/master/README.md) installed to allow multiple interfaces to pods

- [Cert Manager](https://cert-manager.io/) - Enables zero-trust between services
- [BIG-IP Next for Kubernetes CRDs](https://clouddocs.f5.com/bigip-next-for-kubernetes/2.0.0-LA/spk-custom-resources.html) have been installed
- An **f5-utils** namespace created
- Our [OLM](https://olm.operatorframework.io/) compliant operator, which orchestrates the lifecycle of the Titan Kubernetes components
    - Notice a Deployment named **flo-f5-lifecycle-operator** in the **default** namespace
    - Also notice a Deployment named **f5-ipam-operator**, meaning BNK 2.0 supports IPAM
- Cluster access to F5 Artifact Registry [FAR](https://clouddocs.f5.com/bigip-next-for-kubernetes/2.0.0-LA/far.html#download-the-service-account-key) - container images, orchestration files, manifest files for component versioning, utility files
- The DPU node (k8s-worker1) has been labeled and tainted to allow **f5-mm** to run on it and prevent other workloads from running on the DPU node.
- The k8s-control node is modified so normal pods can be scheduled here to alleviate workflow pressure from k8s-worker2.
- A [NFS CSI](https://github.com/kubernetes-csi/csi-driver-nfs) installed on k8s so it takes can use an NFS server.
    - A default StorageClass using an NFS server.
    - The NFS server must be configured using the `no_root_squash` option for BNK to function fully.

<details markdown="1">
<summary>Expand: Expand to see the pre-configuration steps mentioned above</summary>

**Note:** The steps below have already been completed in the UDF

1. DPU Node Configuration:
    - In the UDF, there is a control node and two workers.
    - k8s-worker1 will act as the DPU node that runs **f5-tmm**
    - Only taint and label one of the two nodes as a DPU node, so you will have a node for cert-manager and other stuff without giving tolerations. I am not labeling `k8s-worker2,` so it will run applications and anything else that can't tolerate the control and DPU node taints.

    - Switch application nodes from `linux-image-kvm` to `linux-image-generic`: _only on k8s-worker2_
      ```bash
      sudo apt install linux-image-generic linux-headers-generic
      ```

    - Annotate the Worker node (k8s-worker2) that will host applications
      ```bash
      kubectl annotate node k8s-worker2 'k8s.ovn.org/node-primary-ifaddr={"ipv4":"10.1.20.7/24"}'
      ```
    - Labeled node k8s-worker1 as the DPU node for **f5-tmm** with the following command:
      ```bash
      kubectl label node k8s-worker1 app=f5-tmm
      ```
    - Taint the DPU node:
      ```bash
      kubectl taint nodes k8s-worker1 dpu=true:NoSchedule
      ```
    - Allow pods to be scheduled on the k8s-control node.
      ```bash
      kubectl taint node k8s-control node-role.kubernetes.io/control-plane:NoSchedule-
      ```

1. Patch `felixconfiguration` to configure Calico CNI to allow VXLAN from **f5-tmm** exposed self-ips:  

    ```bash
    kubectl patch felixconfiguration default --type='merge' -p='{"spec": {"externalNodesList": ["10.1.20.201"]}}'
    ```
    - To see `felixconfiguaration` configuration:
    ```bash
    kubectl get felixconfigurations.crd.projectcalico.org default -o yaml
    ```
    - [Calico](https://docs.tigera.io/calico/latest/about) and [Multus](https://github.com/k8snetworkplumbingwg/multus-cni) are installed
</details>

<img src="images/intro-overview/udf-landing.png" alt="Alt text" width="1000" height="800">


## On to the demo:

Next: [Use-case1-Ingress](use-case1-ingress/README.md)

SDE Titan GA home (Hardware and UDF): [SDE Upskilling Titan GA](../README.md)
