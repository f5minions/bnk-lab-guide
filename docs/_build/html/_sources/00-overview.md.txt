# BIG-IP for Kubernetes (BNK)
## Configuration Guide
 
1. [Lab Introduction](01-intro.md)  
1. [Kubernetes configuration](02-kubernetes.md)
1. [DPU configuration](03-dpu.md)
1. [BNK deployment](04-bnk.md)
1. [L4 Ingress](05-ingress.md)
1. [HTTP Ingress](06-http-ingress.md)
1. [Egress](07-egress.md)
1. [BGP Routing](08-routing.md)
1. [Firewall](09-firewall.md)
1. [Analytics](10-analytics.md)
1. [Trouble-shooting](11-troubleshooting.md)
1. [Additional Tools](12-tools.md)<br>
[ANNEX: Specific configurations](ANNEX-00-index.md)<br>


## Reference
* BNK in CloudDocs(*Recommended*): [BNK on Nvidia BlueField-3 DPU Documentation](https://clouddocs.f5.com/bigip-next-for-kubernetes/2.0.0-GA/)  
    - **Great docs!** This is the best place to get official details about BNK.

## BIG-IP Next for Kubernetes

BIG-IP Next for Kubernetes (BNK) runs TMM in a containerized environment. The predecessors to BNK are CNF and SPK. Currently, we have 3 code-bases: SPK, CNF, and BNK. They plan to merge into one common code-base known as BIG-IP Next for Kubernetes (BNK).

Through DPU installation Offloading networking tasks to the DPU conserves CPU resources in the cluster for applications and GPU-related workloads. Only the data-plane (TMM) runs on the DPU cards - the Control Plane functions still run on other CPU/x86 nodes.

*Note this section: Links and quotes are from F5 BNK official documentation on CloudDocs: [BNK on Nvidia BlueField-3 DPU Documentation](https://clouddocs.f5.com/bigip-next-for-kubernetes/latest/)  

#### [BIG-IP Next for Kubernetes Software Images](https://clouddocs.f5.com/bigip-next-for-kubernetes/latest/installing-bnk-dpu-using-f5-lifecycle-operator/preparing-to-install/software-images.html)

The Big-IP Next for Kubernetes manifest file, Helm charts, Docker images, and other utilities are available via the [Artifacts via F5 Artifact Registry (FAR)](https://clouddocs.f5.com/bigip-next-for-kubernetes/2.2.0-GA/far.html). For more information, see Artifacts via F5 Artifact Registry (FAR). The following table provides a description of the software images included in this software release.

---

#### [Labels and taints](https://clouddocs.f5.com/bigip-next-for-kubernetes/latest/installing-bnk-dpu-using-f5-lifecycle-operator/preparing-to-install/node-label.html?highlight=configure%20node%20label%20tmm)  
> During the installation of BIG-IP Next for Kubernetes, the data plane components will be installed on cluster nodes that carry the ‘f5-tmm’ label. To ensure the successful installation of data plane components on one or more NVIDIA BlueField-3 DPU cluster nodes, we need to identify the desired nodes and ensure that they have the ‘f5-tmm’ label applied.

---

#### [Cert Manager](https://clouddocs.f5.com/bigip-next-for-kubernetes/latest/installing-bnk-dpu-using-f5-lifecycle-operator/preparing-to-install/cert-manager.html?highlight=cert%20manager)  
>Cert Manager generates certificates and keys to enable Zero-trust encrypted communication between pod workloads in Kubernetes. For this setup, we recommend an open-source version of Cert Manager optimized for the ARM architecture.  

---

#### [Cluster Wide Controller](https://clouddocs.f5.com/bigip-next-for-kubernetes/latest/installing-bnk-dpu-using-f5-lifecycle-operator/preparing-to-install/cwc-certificate.html?highlight=cluster%20wide%20controller)
>The BIG-IP Next for Kubernetes Cluster Wide Controller (CWC) enables BIG-IP Next for Kubernetes software licensing and billing capabilities. Once the BIG-IP Next for Kubernetes software is installed and licensed, the CWC collects and reports software usage telemetry statistics based on the number of BIG-IP Next for Kubernetes CRs used by the licensed BIG-IP Next for Kubernetes Controller instances in the cluster. BIG-IP Next for Kubernetes uses F5’s flexible consumption software licensing model, billing only for the BIG-IP Next for Kubernetes features used. Users can now install all F5 Use Case Custom Resource Definitions (CRDs) by following the instructions in the Install F5 Use Case Custom Resource Definitions section.  

---

#### [Storage Class](https://clouddocs.f5.com/bigip-next-for-kubernetes/latest/installing-bnk-dpu-using-f5-lifecycle-operator/preparing-to-install/bnk-storage-class.html?highlight=storage%20class)
>F5 recommends creating a [Kubernetes Storage Class](https://kubernetes.io/docs/concepts/storage/storage-classes/) using Network File System (NFS) with ReadWriteMany (RWX) access mode. This recommendation exists because TMMs and Observer pods, which collect and aggregate metrics across all TMM pods, always run on separate nodes. Due to this distributed architecture, using local storage is not practical.
>
>The [F5 Lifecycle Operator (FLO)](https://clouddocs.f5.com/bigip-next-for-kubernetes/2.0.0-GA/bnk-f5-lifecycle-operator.html) automatically defines the Persistent Volume Claim (PVC) with RWX access and its associated naming, after which Kubernetes dynamically creates the Persistent Volume (PV) using the available storage classes. These persistent volumes ensure important data such as core dumps, stats, and other essential files are consistently available—even across pod reboots or node restarts.

---

#### [BIG-IP Next for Kubernetes License](https://clouddocs.f5.com/bigip-next-for-kubernetes/latest/bnk-activate-license.html?highlight=license)  
>The BIG-IP Next for Kubernetes software requires a valid license to process the application traffic using [BIG-IP Next for Kubernetes CRs](https://clouddocs.f5.com/bigip-next-for-kubernetes/2.0.0-GA/spk-custom-resources.html). Once the [BIG-IP Next for Kubernetes CWC](https://clouddocs.f5.com/bigip-next-for-kubernetes/2.0.0-GA/spk-cluster-license.html#spk-cwc-deploy.md) obtains a valid license, it begins collecting and reporting monthly usage summary of the BIG-IP Next for Kubernetes CRDs and telemetry statistics for the cluster. BIG-IP Next for Kubernetes uses F5’s flexible consumption software licensing model, billing only for the BIG-IP Next for Kubernetes features used.
>
> Note: BIG-IP Next for Kubernetes Licensing applies to the cluster level, and is performed after installing BIG-IP Next for Kubernetes.

---

#### [F5 Lifecycle Operator (FLO)](https://clouddocs.f5.com/bigip-next-for-kubernetes/latest/installing-bnk-dpu-using-f5-lifecycle-operator/installing/bnk-f5-lifecycle-operator.html?highlight=flo)  
>F5 Lifecycle Operator (FLO) is a life cycle management operator that manages BNK pods and deployments as Kubernetes resources. By leveraging the [BnkGatewayClass custom resource (CR)](https://clouddocs.f5.com/bigip-next-for-kubernetes/2.0.0-GA/bnk-gatewayclass-parameters.html), FLO seamlessly deploys these resources to the desired state, including component versions and configurations such as TMM, TODA, BGP, and the OpenTelemetry collector.
>
>FLO streamlines the installation, upgrading, and uninstallation processes for BNK, requiring minimal user input. Upon application of the BnkGatewayClass CR, FLO effectively deploys all necessary BNK pods by instantiating a CR for each component, such as CWC, F5 Ingress, DSSM, and TMM. Furthermore, FLO continuously monitors the BnkGatewayClass CR, automatically redeploying any modified configurations to ensure optimal performance.
>
> Before applying the BnkGatewayClass CR, ensure that you deploy the Gateway API CRDs and BNK CRDs. This guarantees the readiness of BNK to monitor any customer-deployed use case CRs post-installation. It should be noted that CRDs are cluster-scoped resources and can be deployed either before or after the installation of FLO.

---  

#### [Custom Resource Definitions](https://clouddocs.f5.com/bigip-next-for-kubernetes/latest/installing-bnk-dpu-using-f5-lifecycle-operator/installing/spk-custom-resources.html?highlight=custom%20resource%20definitions)  
>The F5 BIG-IP Next for Kubernetes Custom Resource Definitions (CRDs) extend the Kubernetes API, enabling the Traffic Management Microkernel (TMM) to be set up using Custom Resources (CRs). F5 BNK CRDs are cluster-scoped and available to all namespaces. [List of F5 BNK use-case CRD helm charts and supported versions](https://clouddocs.f5.com/bigip-next-for-kubernetes/2.0.0-GA/bnk-install-f5crds.html)  

---  

#### [Gateway API CRD](https://clouddocs.f5.com/bigip-next-for-kubernetes/latest/installing-bnk-dpu-using-f5-lifecycle-operator/installing/bnk-gateway-api.html?highlight=gateway%20api)  
>The BNK supports the [Kubernetes GateWay API](https://gateway-api.sigs.k8s.io/) open source standards and utilize its route resources such as HTTPRoute and GRPCRoute to configure BNK to route Ingress traffic. GatewayClass users must set up BNK controller (f5-cne-controller) in GatewayClass. This will make BNK controller recognize the GatewayClass and set up the TMM accordingly, see [Gateway](https://clouddocs.f5.com/bigip-next-for-kubernetes/2.0.0-GA/bnk-install-gatewayapi-crds.html#).    

---  

#### [BIG-IP Next for Kubernetes](https://clouddocs.f5.com/bigip-next-for-kubernetes/latest/installing-bnk-dpu-using-f5-lifecycle-operator/)  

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

