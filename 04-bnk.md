# 4. Deploy BNK

[Home page](00-overview.md)

## BNK 2.1.0-GA update
If you want to deploy v2.1 instead of v2.0, click here: [BNK 2.1 deployment](04-bnk-2.1.md)<br>

<details>
<summary>Table of Contents</summary>
1. [Lab Introduction](01-intro.md)<br>  
2. [Kubernetes configuration](02-kubernetes.md)<br>  
3. [DPU configuration](03-dpu.md)<br>  
4. [BNK deployment](04-bnk.md)<br>  
5. [L4 Ingress](05-ingress.md)<br>  
6. [HTTP Ingress](06-http-ingress.md)<br>  
7. [Egress](07-egress.md)<br>  
8. [BGP Routing](08-routing.md)<br>  
9. [Firewall](09-firewall.md)<br>  
10. [Analytics](10-analytics.md)<br>  
11. [Trouble-shooting](11-troubleshooting.md)<br>
</details>

[![CTF challenge](images/ctf.png)](https://ctf.secure-demo.net)<br>
**Challenges in this section: Challenge 2, 3**

## 4.1 Deployment

### 4.1.1 Deploy FLO

BNK deployments are orchestrated by the F5 Lifecycle Operator (FLO). FLO is deployed using HELM. Prior to deploying FLO, we need to configure a secret to allow HELM to access the F5 Repo (FAR). Also, the CRDs must be separately deployed in the current BNK release.

All configuration is performed on the Jumphost, from the directory below. We will restart bash to update the environment.

```bash
cd ~/udf-cne/bnk-2.0.0-ga
bash
```

**Note: By default, the BNKGatewayClass CR deployment will install the product in the ```default``` namespace. However, this approach is not recommended. Therefore, we will use the ```f5-bnk``` for BNK deployment. Ensure you configure resources in the correct namespace!**

From the Jumphost, run the following commands:
```bash

# authentication details for FAR repo
bash create-far-secret-repo.sh # creates far-secret.yaml from cne_pull_64.json
kubectl apply -f far-secret.yaml -n f5-bnk
kubectl apply -f far-secret.yaml -n f5-utils
cat cne_pull_64.json | helm registry login -u _json_key_base64 --password-stdin repo.f5.com

# deploy CRDs
helm upgrade --install f5-spk-crds-common oci://repo.f5.com/charts/f5-spk-crds-common --version 8.7.4 -f crd-values.yaml
helm upgrade --install f5-spk-crds-service-proxy oci://repo.f5.com/charts/f5-spk-crds-service-proxy --version 8.7.4 -f crd-values.yaml

# Deploy F5 Lifecycle Operator (FLO)
helm upgrade --install flo oci://repo.f5.com/charts/f5-lifecycle-operator --version v1.7.8-0.3.37 -f flo-values.yaml -n f5-bnk
```

check the operator pods are running

```bash
ubuntu@jumphost:~/udf-cne/bnk-2.0.0-ga$ kubectl get pods -n f5-bnk
NAME                                         READY   STATUS    RESTARTS   AGE
f5-ipam-operator-78d9c9d664-njkp8            1/1     Running   0          2m32s
flo-f5-lifecycle-operator-69d64b587d-dng9g   1/1     Running   0          2m32s
```

### 4.1.2 Deploy BNK

BNK follows the GatewayAPI specification to reduce the dependency of vendor-proprietary CRDs. These are complemented with F5-specific CRDs which add additional functionality.

Apply the following configuration to install the GatewayAPI features.

Deployment of Gateways is performed at two levels:

GatewayClass - a Cluster-wide configuration. In BNK, this comprises the following objects:

**GatewayClass**
- BNKGatewayClass (F5 CRD)
- GatewayClass (GatewayAPI CRD)<br>

**Gateways**
- Gateway (GatewayAPI CRD)

In this section, we will configure the GatewayClass CRDs. This will cause FLO to instantiate all the required BNK components, ready for Services to be deployed. We also need to use the GatewayAPI gateway class to associate BNK with the GatewayAPI resources.

<details markdown=1>
<summary>Expand: Before deploying BNK, you should see the following in the `f5-bnk` and `f5-utils` namespaces</summary>

```bash
ubuntu@jumphost:~/my-bnk$ kubectl get pods -n f5-bnk
NAME                                         READY   STATUS     RESTARTS        AGE
f5-ipam-operator-78d9c9d664-zsmgg            1/1     Running    1 (3h48m ago)   8h
flo-f5-lifecycle-operator-5db565fc76-pnwsr   2/2     Running    0               8h

ubuntu@jumphost:~/my-bnk$ kubectl -n f5-utils get pods
No resources found in f5-utils namespace.
```

</details>  

### Follow flo-f5-lifecycle-operator logs before BNKGatewayClass instantiation 
*Optional:* Open a new session on *Jumphost* and follow the FLO logs using ```kubectl logs deployments/flo-f5-lifecycle-operator -n f5-bnk -f```  

&nbsp;

### Instantiate the BNKGatewayClass CRD  

Use the `bnk-gatewayclass.yaml` file:  

```bash
kubectl apply -f cpcl-key.yaml -n f5-utils #required due to BZ1967881
kubectl apply -f bnk-gatewayclass.yaml -n f5-bnk
```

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
  name: my-bnkgatewayclass
spec:
  manifestVersion: "2.0.0-1.7.8-0.3.37"
  containerPlatform: Generic
  # Disable telemetry
  telemetry:
    loggingSubsystem:
      enabled: false
    metricSubsystem:
      enabled: true
  certificate:
    clusterIssuer: bnk-ca-cluster-issuer
  deploymentSize: "Small"
  image:
    repository: "repo.f5.com/images"
    imagePullSecrets:
    - name: far-secret
    imagePullPolicy: Always
  networkAttachments:
  - external-net
  - internal-net

  # Features
  # CSRC Egress
  pseudoCNI:
    enabled: true
  # BGP: Disable
  dynamicRouting:
    enabled: true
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


After waiting a few minutes you should see BNK is now installed.

```bash
ubuntu@jumphost:~/my-bnk$ kubectl get pods -n f5-bnk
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
kubectl apply -f csrc.yaml -n f5-utils
```

**NOTE:** The **f5-node-labeler** DaemonSet is stuck in the `Init` state. This is expected because BNK is running on a VM environment rather than on actual DPU hardware. BNK will remain functional throughout this lab.

**NOTE:** You may also notice some pods in the **f5-utils** namespace that are in the `Pending`
state. BNK is pushing our CPU resources on our cluster so some can not start. This one here is
related to **dssm** so it is okay for now in this lab.

### Instantiate the Gateway API GatewayClass CRD  

```bash
kubectl apply -f https://github.com/kubernetes-sigs/gateway-api/releases/download/v1.2.0/standard-install.yaml
kubectl apply -f gatewayclass.yaml -n f5-bnk
```

**Wait for all containers (except f5-node-labeler pods) to reach the running state before attempting to configure licencing. This may take a few minutes.**


### 4.2 Licencing

Licencing is enabled with a JWT token which can be applied by FLO. In this lab, we will apply the licence manually using the CWC API.
For this lab, a Bash function is used to simplify the API call. (You can use ```declare -f cwc-api``` to see what this command does)

Run ```cwc-api``` to check the CWC status. The typical output is below. If it does not return anything, CWC is still starting.
Wait a minute and try again.

```bash
ubuntu@jumphost:~/udf-cne/bnk-2.0.0-ga$ cwc-api
{
  "InitialRegistrationStatus": {
    "ClusterDetails": {
      "Name": "My Cluster"
    },
    "LicenseDetails": {},
    "LicenseStatus": {
      "State": "Device Registration Failed",
      "Error": "Invalid Payload: {\"SignedJwt\":\"SignedJwt is empty\"}",
      "SuggestedAction": "Please check the payload and reactivate using reactivate/switch API."
    }
  },
  "TelemetryStatus": {}
}
```

We need to activate the licence. We use cwc-api to do this as shown below:
```bash
cwc-api reactivate -X POST -d@secrets/latest.jwt
```

You can use ```cwc-api``` to check the progress of the licencing. It will take 30-60 seconds before the verification is complete. 
Ensure that ```"State": "Telemetry In Progress"``` before attempting to create VLANs.


### 4.2.1 Production and Development Licences

In BNK 2.0.0-GA, the licencing process is slightly different depending on whether you are using External Production (customer) or Internal Development (F5) licences.
You can check the JWT with the following command:

```bash
cat secrets/latest.jwt | cut -d. -f1 | base64  -d | jq .jku
```

**If the JKU in the JWT is https://product.apis.f5.com/ee/v1/keys/jwks, this means a customer JWT is being used - proceed directly to VLAN creation.**

If the JKU is https://product-tst.apis.f5networks.net/ee/v1/keys/jwks, you are using an internal JWT - see the process below to change the configuration.


<details markdown=1>
<summary>Configuration with internal JWT</summary>

If a internal JWT is used for licencing, it is necessary to change to keys the CWC uses to communicate with the F5 licencing server.
This can be done using the commands below. Note, in GA 2.0.0, these are the default values.

**Only** run these commands if the JKU is https://product-tst.apis.f5networks.net/ee/v1/keys/jwks, otherwise the licensing will fail.

```bash
helm upgrade flo oci://repo.f5.com/charts/f5-lifecycle-operator --version v1.7.8-0.3.37 --reuse-values -f flo-values-bz1967881-internal.yaml -n f5-bnk
kubectl delete -f cpcl-key.yaml -n f5-utils
```

Restart (delete) the CWC pod, and run the reactive command once all containers in the CWC are running again.

```bash
cwc-api reactivate -X POST -d@secrets/latest.jwt
```

If ```cwc-api``` returns ```"Error": "Unverifiable JWT: JWT verification failed. Error: crypto/rsa: verification error"``` it is likely the
wrong keys are being used. If you need to change back to keys for an internal JWT, re-apply the original Helm chart, then perform licencing again,
as shown below.

_If using a new Evaluation JWT, it will be necessary to additionally delete the existing license details using the script as shown. This is because it
is not possible to 'reactivate' a trial._

```bash
# ONLY run these commands if you need to revert to Customer JWT
helm upgrade --install flo oci://repo.f5.com/charts/f5-lifecycle-operator --version v1.7.8-0.3.37 -f flo-values.yaml -n f5-bnk
kubectl apply -f cpcl-key.yaml -n f5-utils
bash license-del.sh #required only if using evaluation JWT
```

Restart (delete) the CWC pod, and run the reactive command once all containers in the CWC are running again.

```bash
cwc-api reactivate -X POST -d@secrets/latest.jwt
```

</details>  

### 4.3 Create vlan
The F5SPKVLAN Custom Resource (CR) configures the Traffic Management Microkernel (TMM) network interface settings: VLAN tags, Self IP addresses, Maximum Transmission Size (MTU), bonding, and packet hashing algorithms. For the full list of CRs, refer to the [BIG-IP Next for Kubernetes CRs](https://clouddocs.f5.com/bigip-next-for-kubernetes/2.0.0-LA/spk-custom-resources.html).

Let's first look at the tmm network interface configuration before the SPKVLAN is instantiated.
You can run the following command below to view interface details.  

```bash
kubectl exec daemonsets/f5-tmm -n f5-bnk -c debug -- ip -br a
```
<details markdown=1>
<summary>Example: TMM interfaces **before** **internal-vlan** exists:</summary>

```bash
ubuntu@jumphost:~/udf$ kubectl exec daemonsets/f5-tmm -n f5-bnk -c debug -- ip -br a
lo               UNKNOWN        127.0.0.1/8 ::1/128
xeth0@if12       UP
net1@if3         UP
net2@if4         UP
tmm              UP             169.254.0.253/24 fc00:f5::1/64 fe80::201:23ff:fe45:6700/64 fe80::298:76ff:fe54:3210/64
eth0             UNKNOWN        10.233.92.167/32 fe80::cca4:f7ff:fe94:79fb/64 fe80::70c8:50ff:fef6:d6c1/64
```  
</details>  

#### 4.3.1 Instantiate VLANs

Create the VLAN using the provided `internal-vlan.yaml` file:

```bash
kubectl apply -f internal-vlan.yaml -n f5-bnk
```
The yaml file contains definitions for a VLAN named "internal". This is used to connect to the internal CNI. Note that this vlan (and only this vlan) is configured with the `internal: true` setting.

We will create additional vlans on the external interface as we add services to BNK.

It is helpful to name the VLANs xxxx-vlan to avoid confusing them with interfaces and network-attachments.

**Note:** VLAN deployment will fail if the f5-tmm pod is not ready. Try again after f5-tmm is fully ready

<details markdown=1>
<summary>Example error when f5-tmm pod not ready</summary>

```bash
ubuntu@jumphost:~/udf/uc-files/uc1-ingress$ kubectl create -f vlan.yaml

Error from server (InternalError): error when creating "vlan.yaml":
Internal error occurred: failed calling webhook "f5validate.f5net.com":
failed to call webhook: Post "https://f5-validation-svc.f5-bnk.svc:5000/f5-validator?timeout=10s":
tls: failed to verify certificate: x509: certificate has expired or is not yet valid:
current time 2025-03-24T21:28:44Z is after 2025-02-25T22:49:36Z

Error from server (InternalError): error when creating "vlan.yaml":
Internal error occurred: failed calling webhook "f5validate.f5net.com":
failed to call webhook: Post "https://f5-validation-svc.f5-bnk.svc:5000/f5-validator?timeout=10s":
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
| **`metadata`**     | Contains metadata about the resource:<br>   - **name**: The name assigned to the VLAN resource (`outside`, `inside`).<br>   - **namespace**: The Kubernetes namespace where the resource resides (`f5-bnk`).                                                             |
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


At this point, you should see the "internal" interface on the tmm  

```bash
kubectl exec daemonsets/f5-tmm -n f5-bnk -c debug -- ip -br a
```  

<details markdown=1>
<summary>Example: tmm interfaces after SPKVlan</summary>  

```bash
ubuntu@jumphost:~/udf$ kubectl exec daemonsets/f5-tmm -c debug -n f5-bnk -- ip -br a
. . .
internal-vlan    UNKNOWN        10.1.20.202/24 fe80::10c1:cdff:feea:467b/64 fe80::a8bd:17ff:fed1:aa1c/64 
```

</details>  

<details markdown=1>
<summary>Expand: Not seeing the vlans being populated?</summary>  

This is typically related to licensing but if you are doing this for the first time on the UDF
environment, it will take about 3-4 minutes for this process to complete.

There are a few areas where you can follow logs related to licensing.

```bash
kubectl -n f5-utils logs deployments/f5-spk-cwc
kubectl logs deployments/f5-cne-controller -n f5-bnk -c f5-lic-helper
```

A license created for this session expires during **July 2025**. So if your vlans are not appearing and we are past this date obtain a renewed license.

Here is an example output where license was successful from the **f5-spk-cwc** pod. This takes
about 3-4 minutes. So if **f5-tmm** configuration isn't showing up past 5 minutes, there might be
an issue with licensing.

An bash function is configured on the Jumphost to make an API call to the CWC to check the licence server.

```bash
bash # restart shell if alias not set
cwc-api
```

You can use ```declare -f cwc-api``` to get more details on what this alias is doing.

```bash
ubuntu@jumphost:~$ kubectl -n f5-utils logs -f deployments/f5-spk-cwc
. . .
"ts"="2025-04-16 16:16:24.658"|"l"="info"|"m"="Mode is configured"|"lt"="A"|"id"="18030-000088"|"mode"="connected"|"ct"="spkcwc"|"v"="1.0"
"ts"="2025-04-16 16:16:24.658"|"l"="info"|"m"="Signature verification successful"|"lt"="A"|"id"="18030-000106"|"status"=""|"payload"="{\"reportType\":\"initialize\",\"reportName\":\"BNK-6e59333c-1199-4119-bd39-c0245c11ad7d\",\"observationStartTime\":\"2025-04-16T16:15:32Z\",\"observationEndTime\":\"2025-04-16T16:15:32Z\",\"telemetryRecords\":[{\"metricName\":\"cluster_kru\",\"timestamp\":\"2025-04-16T16:15:33Z\",\"modeValue\":16},{\"metricName\":\"crd_cluster\",\"timestamp\":\"2025-04-16T16:15:41Z\",\"crdUsageRecords\":[]},{\"metricName\":\"crd_ns\",\"timestamp\":\"2025-04-16T16:16:01Z\",\"crdUsageRecords\":[{\"crdPerNS\":[],\"namespace\":\"f5-bnk\",\"tmm\":[{\"maxValue\":1,\"metricName\":\"tmm_replicas\"},{\"maxValue\":1,\"metricName\":\"tmm_cpus\"}]}]}],\"entitledFeature\":[{\"featureFlag\":\"spk_cluster_kru\",\"featureValueType\":\"integral\",\"featureUnlimited\":false,\"featurePermitted\":1000,\"featureUsed\":480,\"featureRemain\":520,\"uomTerm\":\"\",\"uomTermStart\":0,\"entitledFeatureId\":\"8facf8cc-c9cc-4747-85a4-3fc780e25ac8\"}],\"operatingEnvironment\":\"{\\\"clusterName\\\":\\\"My Cluster\\\",\\\"clusterWideControllerVersion\\\":\\\"\\\",\\\"containerRuntime\\\":\\\"containerd://1.7.24\\\",\\\"kubernetesVersion\\\":\\\"v1.32.0\\\",\\\"productVersion\\\":\\\"\\\"}\",\"signedAck\":\"eyJhbGciOiJSUzUxMiIsImtpZCI6InYxIiwiamt1IjoiaHR0cHM6Ly9wcm9kdWN0LXRzdC5hcGlzLmY1bmV0d29ya3MubmV0L2VlL3YxL2tleXMvandrcyJ9.eyJkb2N1bWVudFR5cGUiOiJDbG91ZC1OYXRpdmUgVGVsZW1ldHJ5IiwiZG9jdW1lbnRWZXJzaW9uIjoiMSIsInJlcG9ydE5hbWUiOiJCTkstNmU1OTMzM2MtMTE5OS00MTE5LWJkMzktYzAyNDVjMTFhZDdkIiwicmVwb3J0VHlwZSI6ImluaXRpYWxpemUiLCJkaWdpdGFsQXNzZXRJZCI6Ijk5NjcwMDhhLWU4YzItNDUxNy1hNDQ3LWJmYWQzNmU2YzViOCIsImRpZ2l0YWxBc3NldE5hbWUiOiJDTkUiLCJkaWdpdGFsQXNzZXRWZXJzaW9uIjoiMS4yLjAiLCJjdXN0b21lclByb3ZpZGVkSWQiOiJNeSBDbHVzdGVyIiwiZXBvY2hUaW1lIjoxNzQ0ODIwMTMyLCJvYnNlcnZhdGlvblN0YXJ0VGltZSI6IjIwMjUtMDQtMTZUMTY6MTU6MzJaIiwib2JzZXJ2YXRpb25FbmRUaW1lIjoiMjAyNS0wNC0xNlQxNjoxNTozMloiLCJ0ZWxlbWV0cnlSZWNvcmRzIjpbeyJtZXRyaWNOYW1lIjoiY2x1c3Rlcl9rcnUiLCJ0aW1lc3RhbXAiOiIyMDI1LTA0LTE2VDE2OjE1OjMzWiIsIm1vZGVWYWx1ZSI6MTZ9LHsibWV0cmljTmFtZSI6ImNyZF9jbHVzdGVyIiwidGltZXN0YW1wIjoiMjAyNS0wNC0xNlQxNjoxNTo0MVoiLCJjcmRVc2FnZVJlY29yZHMiOltdfSx7Im1ldHJpY05hbWUiOiJjcmRfbnMiLCJ0aW1lc3RhbXAiOiIyMDI1LTA0LTE2VDE2OjE2OjAxWiIsImNyZFVzYWdlUmVjb3JkcyI6W3sibmFtZXNwYWNlIjoiZGVmYXVsdCIsInRtbSI6W3sibWV0cmljTmFtZSI6InRtbV9yZXBsaWNhcyIsIm1heFZhbHVlIjoxfSx7Im1ldHJpY05hbWUiOiJ0bW1fY3B1cyIsIm1heFZhbHVlIjoxfV0sImNyZFBlck5TIjpbXX1dfV0sImVuYWJsZWRGZWF0dXJlcyI6bnVsbCwib3BlcmF0aW5nRW52aXJvbm1lbnQiOnsiY2x1c3Rlck5hbWUiOiJNeSBDbHVzdGVyIiwia3ViZXJuZXRlc1ZlcnNpb24iOiJ2MS4zMi4wIiwiY29udGFpbmVyUnVudGltZSI6ImNvbnRhaW5lcmQ6Ly8xLjcuMjQiLCJjbHVzdGVyV2lkZUNvbnRyb2xsZXJWZXJzaW9uIjoiIiwicHJvZHVjdFZlcnNpb24iOiIifSwiandrcyI6eyJrZXlzIjpbeyJraWQiOiJ2MSIsImFsZyI6IlJTNTEyIiwia3R5IjoiUlNBIiwibiI6IjI2RmNBMTI2OVJDNldOZ1JnaElCN1g3NzJ6VFR0czAyTnNxcU4tX2tlU3o1RlZxMUVrZzE1MU5GdV81M1RnejFGR3NVaVg0T1VqLWZPbXVoSzl1emtRdjB6WVpnWFk2em1Sb185UC1RZ2l5Y3VGbzdEV3F1RHdFeDRyWmlNeFh3bEE5RVI1NnM4UERkYlh5ZmkzY2VNVi1hVVFaRnFNaVU2Z09UbDVkN3VNZnNrb2NQRjRqYThaUnJMbFhBenpSSVI2MlZnYlFhLTNzVDBfU1o0dzFNRTRlTHpPMXliLUV4OXZhNEpud1RvVkxTS2ZzWnA2allzOW52QUdqWjhhTjJfbHpCeDh1aVoxSFFvekdxY2YwQUVqVS1GRVk3M1Vtdm15dnpkNHdvUUxRbGJ2eXJSdEw5X0lrTDJ5U2RROVpuaDJsWEJkc21BOWNMejRaQVlQZG12Y2pzeUJhWm1oMTVFT2tjenBWVmFuMV9WVkQ0bzI4dUxEcHpRVkRrX0dOVVlvWklSc3VPenVLdnppaDBna3YtU3RIMjl1bUhiZEtYclVobE1XTTF6eWF4ejhna0hhdG4tZzV1aDcwV3dWd3FQdGZIYU5yUTBmRmlXb3lHVk9BXy1YcXNKV0E5TkxKb3Jld3A5SE9WbHlGOHF6dTVzOWNGTzRVR1FhczBmRjJRUjlRdmhnQ3ltSzdpV2JFRkYzUFhxVVFUTGZGc0lUZ2l4M21tZVhWWUMzT0RzUEt2Y0ZoTkJxUXhtZVhNMDROMlhNTGx1ejJxcDU4MU5VSnlnV0FBZnE3bGEweWxESjFNdGVmeUVTRDhTQnMxYXQyYThrU0VCSkNkQ3RBdU5YMnEzM0pqeFFQM0FpR3ZIY0tFQWpkMXVhTmVTZ2RIQzkzQnpUM3UwZ2JoMk9rIiwiZSI6IkFRQUIiLCJ4NWMiOlsiTUlJRnFEQ0NCSkNnQXdJQkFnSVJBSytMYnJTMmdrYUpTZW9VUXBNSzBMc3dEUVlKS29aSWh2Y05BUUVMQlFBd2dhY3hDekFKQmdOVkJBWVRBbFZUTVJNd0VRWURWUVFJREFwWFlYTm9hVzVuZEc5dU1Sb3dHQVlEVlFRS0RCRkdOU0JPWlhSM2IzSnJjeXdnU1c1akxqRWVNQndHQTFVRUN3d1ZRMlZ5ZEdsbWFXTmhkR1VnUVhWMGFHOXlhWFI1TVRVd013WURWUVFEREN4R05TQlRWRWNnU1hOemRXbHVaeUJEWlhKMGFXWnBZMkYwWlNCQmRYUm9iM0pwZEhrZ1ZFVkZUU0JXTVRFUU1BNEdBMVVFQnd3SFUyVmhkSFJzWlRBZUZ3MHlNVEV3TVRFeU16STBOVEZhRncweU5qRXdNVEV3TURJME5URmFNSUdCTVFzd0NRWURWUVFHRXdKVlV6RVRNQkVHQTFVRUNBd0tWMkZ6YUdsdVozUnZiakVRTUE0R0ExVUVCd3dIVTJWaGRIUnNaVEVhTUJnR0ExVUVDZ3dSUmpVZ1RtVjBkMjl5YTNNc0lFbHVZeTR4RFRBTEJnTlZCQXNNQkZSRlJVMHhJREFlQmdOVkJBTU1GMFkxSUZOVVJ5QlVSVVZOSUVwWFZDQkJkWFJvSUhZeE1JSUNJakFOQmdrcWhraUc5dzBCQVFFRkFBT0NBZzhBTUlJQ0NnS0NBZ0VBMjZGY0ExMjY5UkM2V05nUmdoSUI3WDc3MnpUVHRzMDJOc3FxTisva2VTejVGVnExRWtnMTUxTkZ1LzUzVGd6MUZHc1VpWDRPVWorZk9tdWhLOXV6a1F2MHpZWmdYWTZ6bVJvLzlQK1FnaXljdUZvN0RXcXVEd0V4NHJaaU14WHdsQTlFUjU2czhQRGRiWHlmaTNjZU1WK2FVUVpGcU1pVTZnT1RsNWQ3dU1mc2tvY1BGNGphOFpSckxsWEF6elJJUjYyVmdiUWErM3NUMC9TWjR3MU1FNGVMek8xeWIrRXg5dmE0Sm53VG9WTFNLZnNacDZqWXM5bnZBR2paOGFOMi9sekJ4OHVpWjFIUW96R3FjZjBBRWpVK0ZFWTczVW12bXl2emQ0d29RTFFsYnZ5clJ0TDkvSWtMMnlTZFE5Wm5oMmxYQmRzbUE5Y0x6NFpBWVBkbXZjanN5QmFabWgxNUVPa2N6cFZWYW4xL1ZWRDRvMjh1TERwelFWRGsvR05VWW9aSVJzdU96dUt2emloMGdrditTdEgyOXVtSGJkS1hyVWhsTVdNMXp5YXh6OGdrSGF0bitnNXVoNzBXd1Z3cVB0ZkhhTnJRMGZGaVdveUdWT0EvK1hxc0pXQTlOTEpvcmV3cDlIT1ZseUY4cXp1NXM5Y0ZPNFVHUWFzMGZGMlFSOVF2aGdDeW1LN2lXYkVGRjNQWHFVUVRMZkZzSVRnaXgzbW1lWFZZQzNPRHNQS3ZjRmhOQnFReG1lWE0wNE4yWE1MbHV6MnFwNTgxTlVKeWdXQUFmcTdsYTB5bERKMU10ZWZ5RVNEOFNCczFhdDJhOGtTRUJKQ2RDdEF1TlgycTMzSmp4UVAzQWlHdkhjS0VBamQxdWFOZVNnZEhDOTNCelQzdTBnYmgyT2tDQXdFQUFhT0I4akNCN3pBSkJnTlZIUk1FQWpBQU1COEdBMVVkSXdRWU1CYUFGTERkSzMzUUQ5RmRMbnJWRncrWkFrUVVheXhDTUIwR0ExVWREZ1FXQkJRdy9oTmdmMkFvSkFGMDg2TlY3SkdRaitCMk56QU9CZ05WSFE4QkFmOEVCQU1DQmFBd0hRWURWUjBsQkJZd0ZBWUlLd1lCQlFVSEF3RUdDQ3NHQVFVRkJ3TUNNSE1HQTFVZEh3UnNNR293YUtCbW9HU0dZbWgwZEhBNkx5OWpjbXd0ZEdWbGJTMXpkR2N0YjNKbExXWTFMbk16TG5WekxYZGxjM1F0TWk1aGJXRjZiMjVoZDNNdVkyOXRMMk55YkM4NVpHRm1OR1ZsTnkxaU9HTmtMVFJpT0RFdE9XRTBNQzAwWWpVM01HWTBOMlZoWVdVdVkzSnNNQTBHQ1NxR1NJYjNEUUVCQ3dVQUE0SUJBUUFwemtTbnNmdU5TTUh4Vm1MNzhwT1ErUnhrejF1WVNWVDBrMVc0NWl1ZlZtUDBpeGQ4aEZQY2ZiOHUxUm9IWi81OEdsNTJKUEN1ZEFCMnNjNGsvbEhOVDljS0w0dzVGOEx5YkI4dU5KWGlrQXF6dTRIRm9iUllNaVB0VlE3TThjRno1U2d2R2NseHpCQWJaeks1dTV4WnVHU2tJNnRHOWwrRDVKaFcyTGVzUnVRU0JRbmlCZ1JobXRBSkI3U1h1WjJzTktzcTA0aDdEV2NwZGpDU2ZlcnltZUNPTFFjZ3k1RjNyYWdLTUw4enl1TmVLcXR2Wm5VekpFbEtvVThHK09vN01RWE83UDVuNkhYME5MZnFxaXN2OENmU0pVWlRhMUlSY2ZGVURKcmNIdENnemluZ2FsekxMS3p5ZWxxUitZZVkrajIxandWZG5EVlpJa0ZpZDJIZSIsIk1JSUZEakNDQXZhZ0F3SUJBZ0lCQlRBTkJna3Foa2lHOXcwQkFRc0ZBRENCaERFTE1Ba0dBMVVFQmhNQ1ZWTXhDekFKQmdOVkJBZ1RBbGRCTVJnd0ZnWURWUVFLRXc5R05TQk9aWFIzYjNKcmN5QkpibU14SGpBY0JnTlZCQXNURlVObGNuUnBabWxqWVhSbElFRjFkR2h2Y21sMGVURXVNQ3dHQTFVRUF4TWxSalVnU1c1MFpYSnRaV1JwWVhSbElFTmxjblJwWm1sallYUmxJRUYxZEdodmNtbDBlVEFlRncweE9ERXlNVE14T1RVM05EbGFGdzB5T0RFeU1UQXhPVFUzTkRsYU1JR25NUXN3Q1FZRFZRUUdFd0pWVXpFVE1CRUdBMVVFQ0F3S1YyRnphR2x1WjNSdmJqRWFNQmdHQTFVRUNnd1JSalVnVG1WMGQyOXlhM01zSUVsdVl5NHhIakFjQmdOVkJBc01GVU5sY25ScFptbGpZWFJsSUVGMWRHaHZjbWwwZVRFMU1ETUdBMVVFQXd3c1JqVWdVMVJISUVsemMzVnBibWNnUTJWeWRHbG1hV05oZEdVZ1FYVjBhRzl5YVhSNUlGUkZSVTBnVmpFeEVEQU9CZ05WQkFjTUIxTmxZWFIwYkdVd2dnRWlNQTBHQ1NxR1NJYjNEUUVCQVFVQUE0SUJEd0F3Z2dFS0FvSUJBUUMxelFWekZBa3pKZERNaytibGNtUTUwNitHaFdaT29lMzJyU1dwa3p0ZEg3bllIdEU2SVR4NDRuSEVyUkxPWFhjWXNmOG5RWnlWMlJpRTVHeXh3dmRnM0NsQzlYcWZUNzAyRnhGV0xQcEQvSTUzY1JaYXNZSDNkRmZkdkR6dEVPbFRzVXJNZm83QnpmaDdaTWFNa0JjekhubzBEZFA2MWxwNnBmenNRUkxTZmRhV3hMS2tDeGMzUDJ4RFV5eDlGN3VYM2xYc1QwNDJPdWlacG9Dck11bU81M2htdnc2WnRQNm1IN2Q2ZE03bmhZaFRJR3hSTVlyekVBSEtsK0pNMEpuYWFid3h3NFVCTWt4b3p4UCtrTHZEWHJ3TEFEak1zbEV1VmVxMXI3V3dOYTMzeThhWGZCVVpwRENnSktmWXZ2UFFJVUQ1ZDZ1aTB2N3Z3QVFSZ1gvZkFnTUJBQUdqWmpCa01CMEdBMVVkRGdRV0JCU3czU3Q5MEEvUlhTNTYxUmNQbVFKRUZHc3NRakFmQmdOVkhTTUVHREFXZ0JSejF1VkZ2UU1OMFNXWjh6akdmUUxaK3ZydDZUQVNCZ05WSFJNQkFmOEVDREFHQVFIL0FnRUJNQTRHQTFVZER3RUIvd1FFQXdJQmhqQU5CZ2txaGtpRzl3MEJBUXNGQUFPQ0FnRUFCQjh5Z3NmdnBJZDJPUE1oM2puVHRFcGZjSnk4MHl1N3ZGVlNNRFEvNHhLVEJTUjBpRmNDTm1NSjhpNFBMMEU4UnFGemNzVWFHOVJxMnV5aVc3MVkvK1FpQzAveE44cFhUdWE5ekgxYVlQTEtUYTYySUI1RG5mYXgrUWNjTkNlaENBb0ovVzR5VmVZOS9uSGJTbFl0OCtlT01TZFVKZi9oY2FQdUhiTHM2ckpJOUdIbzlDTmVCdFdIMHErWHczclJBWFNyTlhNZytDUkU1NUpPVmFEZHpSVU9FZGY5NjJQZC9NUk43K1N5cHlqMmRSOXJDSi9TS3hmMEhRcjZOT0dTQWMzUWJMdW4wYnpldy8wTmx3dzhVcENYVi9BQmlCRlVCRHZJaGFwTVFxb0VyTXVQbTBDdnFCZFZDV2FmT2E4cXlsSEhPQ2tFVXhUbHh0azNXVHdFSTRSY3JIbkhWTzRlSWtzdExlOCs0SHZLdkN3WHdvRGxjbXM0NGxJelFwb1B2VmNsa1lZS0gwZDlHalkxZERTWHhZZUltN2FQZUE2VnV0UW9UZDhvektxWkZqdWVFU0pCN0pBVEMxcTVQU2lPaE5JVXIxZDlZN0NiVHBMV0FsN2t0SnQ1eVpsY0pCZDMrNXd6dHVDdHdmUW5jakVSUmw4U2V5M1V1Q2pEODM2RTdkNFpQbGRLVWFKcERLcGR6WElpaXdEV0NUTDNHMWlQQnorTzFZeVBBb1F6Nk5GVXNpSERudUlhR01mWUxvdWYwbHR1SFRCd3pjUWJrRnRIN1BlWTVRd3RzNjE3QVFCeTVsQ0ozSExkSjlIZzNDd1RYbEJxRlIrVC84dkYwbjYrQXVFMFpGam1iSllKczBtNEVPYmswSU9jZXg0ZnQzM2ZQREVGV1JKcEhJcz0iLCJNSUlHRnpDQ0EvK2dBd0lCQWdJQkFqQU5CZ2txaGtpRzl3MEJBUXNGQURDQnNERVlNQllHQTFVRUNoTVBSalVnVG1WMGQyOXlhM01nU1c1ak1TRXdId1lEVlFRTEV4aEdOU0JEWlhKMGFXWnBZMkYwWlNCQmRYUm9iM0pwZEhreEhUQWJCZ2txaGtpRzl3MEJDUUVXRG5KdmIzUkFiRzlqWVd4b2IzTjBNUkF3RGdZRFZRUUhFd2RUWldGMGRHeGxNUXN3Q1FZRFZRUUlFd0pYUVRFTE1Ba0dBMVVFQmhNQ1ZWTXhKakFrQmdOVkJBTVRIVVkxSUZKdmIzUWdRMlZ5ZEdsbWFXTmhkR1VnUVhWMGFHOXlhWFI1TUI0WERUSXlNRGN5TVRJeE1UUXhPVm9YRFRNeU1EY3hPREl4TVRReE9Wb3dnWVF4Q3pBSkJnTlZCQVlUQWxWVE1Rc3dDUVlEVlFRSUV3SlhRVEVZTUJZR0ExVUVDaE1QUmpVZ1RtVjBkMjl5YTNNZ1NXNWpNUjR3SEFZRFZRUUxFeFZEWlhKMGFXWnBZMkYwWlNCQmRYUm9iM0pwZEhreExqQXNCZ05WQkFNVEpVWTFJRWx1ZEdWeWJXVmthV0YwWlNCRFpYSjBhV1pwWTJGMFpTQkJkWFJvYjNKcGRIa3dnZ0lpTUEwR0NTcUdTSWIzRFFFQkFRVUFBNElDRHdBd2dnSUtBb0lDQVFDZy91TGl1NkJieklmWm5laG9hQmVwTFZWUUllRWdDVVB4ZzZpSE5BTnZsUkMzRlRFbHJpTElETEozekFrdGRkM0IxQ1N0dEc4c1M0ejNUS21OMStDMUdYSlJVWjJUbFBSU2FQQkloUHMzeEdGUmd3QlRKcFRrblkyb1pJVHBmb0RlZ0FJdVpjdmZGNXJ3YmN2bmRvMlNpQ2JOSEZ5dEQvdElqV09KKzJhOGs0VCs4dEJqYUJ4UnlnUFNReWNSNmRjaUZvMUFSSktmZVdRVjdKa2MwbnpPZDBUNkpZaDJGamt5engyRUpjYTF6eDg4ZXRJaGZSZzdYTW8zU1dMRjZYSkVvTUJHb1RlQUFuRTNvbys3S2JCbWNNWWZjV0drd2EvYk9yQkw0R0NFL3UzT1M5ejB3SW9aOC9FeGRJdnd2WGZZQ3JITzdRN21XL1RMOVZiblhRanFRaVV1NktVYXc3U25QMlZucU9tV3haeWVLR01QbnAxQ0ROemxqbzk3TlVxK1lCWFdOVU1yZEcvYWhlbWNLb0xRajZYOVZOWHJ2NXBFMnU0SGRzVEhzWExFK2JmNGd2aFdTUE9vSlIwNmQ3N0MwZXBwTUdtc2VZVElwaHZyRlliT2t5VXFKM1FQZWgwYWx5UkVSUHdabzdLV1hiaVd3d1RzMllhMElQNG5kVnhmblBKQ0FkeUxzNWRaY0NQd2FTWmNxS1MrcnVHcS9OQ2RwdjljNHFRbG9nNGNnUEphTGpkdnloZ3R0SHhLRmI4Z0x3ZW5zRTJSNWoyRUtrL2VEVlNNWkg3RE14QU1WQ093QVhDN3lVLy9qenhiTTc5b0xYSkt0R1VPcUk1THFvMTRvQlE5R045ak1hZEg3UUlmOThXVUt4b0k5akcyYjdSVlRhVkk2M3hVdVFJREFRQUJvMll3WkRBZEJnTlZIUTRFRmdRVWM5YmxSYjBERGRFbG1mTTR4bjBDMmZyNjdla3dId1lEVlIwakJCZ3dGb0FVdnQzLzc2cE5aMUlxa3VqeTFhV1lFbVpzNGJvd0VnWURWUjBUQVFIL0JBZ3dCZ0VCL3dJQkFUQU9CZ05WSFE4QkFmOEVCQU1DQVlZd0RRWUpLb1pJaHZjTkFRRUxCUUFEZ2dJQkFGOEVtRXIwNkxlZ2ppMDQxZGkyTmJHNDJvUTBKZ2FhNGR1L1Y5amxvVXAvTjRRbzV0MXVwRHJTUWNFR2RrTENndkdCRFVLSGFaV2RKU1J0b1c0T3hsTlVmT2VVMEhFa3QyNFRqd3JXMDhlWERqbW1EbnFZamhQaGVlVkpOTVAyZTArS2o1bDNuY1RXUEQvYVM4SHRaVWRnZ3BVOEw5WTh2ZzZUbDE0M2RaYWVQUUVqK0ZIZ2htUmVJa1JvSjJHVC9oWEZwMTdwMGxUVGxjamRSdi96VS9ZdnRwN0YwSkw4dGprTXF5MUFsNXhaWURXWnpuYW1LZE1VVDcxaWtNRlZIT1ZSZ0s0TCttZkxHakEzckhUL2hUV1E2RWVudFFtV3d2MSt3RzhmdlNoQkw0OFl3SUZDVzAyVnhEL3FkSmpnY0xHSjNLQjl4eE8ySUJHbzk5YlQyRDF4TFhnbnU1b2RMV01JQjNyVVIyaEtKV1JKSStoYU9EWGdFOHgrdnpIak1wUWprdjBVZDBUZEwxL1VMbkxrVzBySWlrc1JRdnRXTlhmSmUzM01uTXgrUCtjUTh3dnBDYnRjTFpWVmxucHFSbWZpTitZSzlzdHZaUzBSS09pMTBXZFIydEpwWU9VaS90SjRkUS91N2VyWVVybXUvb25WYmUwTThQOHc0Q3VEeGh5RUMzczFHazR3cHBlOVNxWmdNMk9wNEZhUkJ6dm03b3hNZzI3Um5nWjZCZEs1SkJsRFk0U1ZYbTVZeEdrS011cFRqWE1vOThwU240bXhscjVvNE1VMFlLc3JVV0VOQk0rTVBVS2IyclJScTB5eXkweHNudnIzM2hyOU9JbFJqWVlyMDZNaUdITTVZTEt4c0ptNzNZaXZPaFpLQXdoV0VIU0E2dVo3ZEN2QSIsIk1JSUdGekNDQS8rZ0F3SUJBZ0lCQVRBTkJna3Foa2lHOXcwQkFRc0ZBRENCc0RFWU1CWUdBMVVFQ2hNUFJqVWdUbVYwZDI5eWEzTWdTVzVqTVNFd0h3WURWUVFMRXhoR05TQkRaWEowYVdacFkyRjBaU0JCZFhSb2IzSnBkSGt4SFRBYkJna3Foa2lHOXcwQkNRRVdEbkp2YjNSQWJHOWpZV3hvYjNOME1SQXdEZ1lEVlFRSEV3ZFRaV0YwZEd4bE1Rc3dDUVlEVlFRSUV3SlhRVEVMTUFrR0ExVUVCaE1DVlZNeEpqQWtCZ05WQkFNVEhVWTFJRkp2YjNRZ1EyVnlkR2xtYVdOaGRHVWdRWFYwYUc5eWFYUjVNQjRYRFRFM01UQXpNVEl5TVRRMU9Wb1hEVEkzTVRBeU9USXlNVFExT1Zvd2dZUXhDekFKQmdOVkJBWVRBbFZUTVFzd0NRWURWUVFJRXdKWFFURVlNQllHQTFVRUNoTVBSalVnVG1WMGQyOXlhM01nU1c1ak1SNHdIQVlEVlFRTEV4VkRaWEowYVdacFkyRjBaU0JCZFhSb2IzSnBkSGt4TGpBc0JnTlZCQU1USlVZMUlFbHVkR1Z5YldWa2FXRjBaU0JEWlhKMGFXWnBZMkYwWlNCQmRYUm9iM0pwZEhrd2dnSWlNQTBHQ1NxR1NJYjNEUUVCQVFVQUE0SUNEd0F3Z2dJS0FvSUNBUUNnL3VMaXU2QmJ6SWZabmVob2FCZXBMVlZRSWVFZ0NVUHhnNmlITkFOdmxSQzNGVEVscmlMSURMSjN6QWt0ZGQzQjFDU3R0RzhzUzR6M1RLbU4xK0MxR1hKUlVaMlRsUFJTYVBCSWhQczN4R0ZSZ3dCVEpwVGtuWTJvWklUcGZvRGVnQUl1WmN2ZkY1cndiY3ZuZG8yU2lDYk5IRnl0RC90SWpXT0orMmE4azRUKzh0QmphQnhSeWdQU1F5Y1I2ZGNpRm8xQVJKS2ZlV1FWN0prYzBuek9kMFQ2SlloMkZqa3l6eDJFSmNhMXp4ODhldEloZlJnN1hNbzNTV0xGNlhKRW9NQkdvVGVBQW5FM29vKzdLYkJtY01ZZmNXR2t3YS9iT3JCTDRHQ0UvdTNPUzl6MHdJb1o4L0V4ZEl2d3ZYZllDckhPN1E3bVcvVEw5VmJuWFFqcVFpVXU2S1VhdzdTblAyVm5xT21XeFp5ZUtHTVBucDFDRE56bGpvOTdOVXErWUJYV05VTXJkRy9haGVtY0tvTFFqNlg5Vk5YcnY1cEUydTRIZHNUSHNYTEUrYmY0Z3ZoV1NQT29KUjA2ZDc3QzBlcHBNR21zZVlUSXBodnJGWWJPa3lVcUozUVBlaDBhbHlSRVJQd1pvN0tXWGJpV3d3VHMyWWEwSVA0bmRWeGZuUEpDQWR5THM1ZFpjQ1B3YVNaY3FLUytydUdxL05DZHB2OWM0cVFsb2c0Y2dQSmFMamR2eWhndHRIeEtGYjhnTHdlbnNFMlI1ajJFS2svZURWU01aSDdETXhBTVZDT3dBWEM3eVUvL2p6eGJNNzlvTFhKS3RHVU9xSTVMcW8xNG9CUTlHTjlqTWFkSDdRSWY5OFdVS3hvSTlqRzJiN1JWVGFWSTYzeFV1UUlEQVFBQm8yWXdaREFkQmdOVkhRNEVGZ1FVYzlibFJiMEREZEVsbWZNNHhuMEMyZnI2N2Vrd0h3WURWUjBqQkJnd0ZvQVV2dDMvNzZwTloxSXFrdWp5MWFXWUVtWnM0Ym93RWdZRFZSMFRBUUgvQkFnd0JnRUIvd0lCQVRBT0JnTlZIUThCQWY4RUJBTUNBWVl3RFFZSktvWklodmNOQVFFTEJRQURnZ0lCQUdnWGhkRmFMdnFZeXpCVHNjMmpyZkpXdm53d1F6dHdraysrUjJ2UjVTa3doeTFrZTUrZnljbWFpd0VSdE91cXFqcTBwSnBGSmlPNjFUMHdsbS92RjJIcXNNTWlidk5nclNDdkd1ckd5Q2RWVEthaFlOS3FIV3NldmhobnFqb0dXU2xtN2hnVno1d3RHUW95SW1KTWEzK3FGdk10T1pTRnBIelNsdGVpbkx1Y1ByQTRFRXVUTmgxUmpSTm1xN0owb0FsMytQRzViSzVEcHlTT2g0algxMTlHN1A5VmhYK2FMVmFuZ1lpOVprQkpnbXg0dG1zZzdDYXFnN1JGMHRJc25UZGFkOXVJK1dLdHkvdnNYRG50Yjh6em9uVGc1OUJoVzN6TWNUMXA2WHV0ejRXeUMwQkhlY3VscSs4THRMTzBHMkR4eHplaWsvVjlaMDNtT1c4YnNjamtQaDVHY1h0d1RkU1ppeWgxZXdHdHlSMEpjajZ2WXFCTGtYUXRmWDVKRVJ1Q3VGY2IxNU5FMU1yM1Y5MWtkSnMxV1BQWTdmY3dnUFZFZEJDYTRZby9Gcnd6b0t1WXFRSUU4am5MRVgrWU9BY1M4VlMxZXVyUFJsN3Y1WlpTTVUyUm5hY3ZYTDlUSi9XazMyS2dVQ09MankyTzNNbWFQWkxuYXNnRFZRR1hPZFA0UTJwcDdUUndqdlIzR0p2TENGUXR2S0JPWk8zNUVodkYwQXdBeGk1UG1Ud1NMM2szemRZbFlBREl5eW8xWU1oaVMvRlF1ZW8wNmR0eVNoc29TUHRtbzdKdGh1czl4S3hveVFWaWgxMVVkRGllUjlaZGlrTlJYODA1dzFqYzVPMERXRmtxOUFLRHhMWUtVa0UvTXh1dlh6WGxzOVJGSFN3S012emZ4YTByIl0sInVzZSI6InNpZyJ9XX0sImVudGl0bGVtZW50Ijp7ImNvbXBsaWFuY2UiOnsiZGlnaXRhbEFzc2V0Q29tcGxpYW5jZVN0YXR1cyI6InZhbGlkIiwiZGlnaXRhbEFzc2V0RXhwaXJpbmdTb29uIjpmYWxzZSwiZGlnaXRhbEFzc2V0T3V0T2ZDb21wbGlhbmNlRGF0ZSI6IiIsImRpZ2l0YWxBc3NldERheXNSZW1haW5pbmdJblN0YXRlIjpudWxsLCJlbnRpdGxlbWVudEV4cGlyeVN0YXR1cyI6InZhbGlkIiwiZW50aXRsZW1lbnRDaGVja1N0YXR1cyI6InZhbGlkIiwidGVsZW1ldHJ5U3RhdHVzIjoidmFsaWQiLCJ1c2FnZUV4Y2VlZGVkU3RhdHVzIjoidmFsaWQifSwiZW50aXRsZWRGZWF0dXJlcyI6W3siZmVhdHVyZVJlbWFpbiI6NTIwLCJmZWF0dXJlVXNlZCI6NDgwLCJlbnRpdGxlZEZlYXR1cmVJZCI6IjhmYWNmOGNjLWM5Y2MtNDc0Ny04NWE0LTNmYzc4MGUyNWFjOCIsImZlYXR1cmVGbGFnIjoic3BrX2NsdXN0ZXJfa3J1IiwiZmVhdHVyZVBlcm1pdHRlZCI6MTAwMCwiZmVhdHVyZVZhbHVlVHlwZSI6ImludGVncmFsIiwiZmVhdHVyZVVubGltaXRlZCI6ZmFsc2V9XSwiZW50aXRsZW1lbnRNZXRhZGF0YSI6eyJlbnRpdGxlbWVudEV4cGlyeURhdGUiOiIyMDI1LTA1LTEyVDAwOjAwOjAwLjAwMFoiLCJlbmZvcmNlbWVudEJlaGF2aW9yIjoidmlzaWJpbGl0eSIsIm9yZGVyVHlwZSI6InBhaWQiLCJlbnRpdGxlbWVudE1vZGVsIjoiYWdncmVnYXRlZCIsImV4cGlyaW5nU29vbk5vdGlmaWNhdGlvbkRheXMiOjUsIm5vbkNvbnRhY3RQZXJpb2RIb3VycyI6MC4xLCJncmFjZVBlcmlvZERheXMiOjAuMDAxLCJlbmZvcmNlbWVudFBlcmlvZERheXMiOjAuMDAxLCJub25GdW5jdGlvbmFsUGVyaW9kRGF5cyI6MC4wMDEsInRlbGVtZXRyeUZyZXF1ZW5jeSI6MSwiY29tcGxpYW5jZUVuZm9yY2VtZW50cyI6WyJlbnRpdGxlbWVudCJdLCJjb21wbGlhbmNlU3RhdGVzIjp7ImRldmljZS10d2luIjpbImluLWdyYWNlLXBlcmlvZCIsImluLWVuZm9yY2VtZW50LXBlcmlvZCIsIm5vbi1mdW5jdGlvbmFsIl0sImVudGl0bGVtZW50IjpbImluLWdyYWNlLXBlcmlvZCIsImluLWVuZm9yY2VtZW50LXBlcmlvZCIsIm5vbi1mdW5jdGlvbmFsIl0sInRlbGVtZXRyeSI6WyJpbi1ncmFjZS1wZXJpb2QiLCJpbi1lbmZvcmNlbWVudC1wZXJpb2QiLCJub24tZnVuY3Rpb25hbCJdLCJ1c2FnZSI6WyJpbi1ncmFjZS1wZXJpb2QiLCJpbi1lbmZvcmNlbWVudC1wZXJpb2QiXX19LCJzdWJzY3JpcHRpb25NZXRhZGF0YSI6eyJwcm9ncmFtTmFtZSI6ImxpbWl0LWVuZm9yY2UiLCJwcm9ncmFtVHlwZURlc2NyaXB0aW9uIjoibGltaXQtZW5mb3JjZSIsInN1YnNjcmlwdGlvbklkIjoiU1VCLTcyZGEyZjJlLWM1ZGUtNDJiZC05MTZlLTQ2ZDg1YjI3N2FmYyIsInN1YnNjcmlwdGlvbkV4cGlyeURhdGUiOiIyMDI1LTA1LTEyVDAwOjAwOjAwLjAwMFoiLCJzdWJzY3JpcHRpb25Ob3RpZnlEYXlzIjoiMzAifSwidGVuYW50TWV0YWRhdGEiOnsiZW50aXRsZW1lbnRJZCI6IjU4YTdmMTg1LTZjYzItNGVlNC1iOWM3LTBlZTVjZGY4MWZkNSJ9fX0.NsauuG6K-ERh40lZEkUuDnP6lGJbCWVhzBxBRwAmiVDmmBPdsT_WrtVZFQsbB9Tx1QgRbu8N1Ojtc7qAel82QWqXQODk4CRVmuqQ_isoSboZ5e1wOgr-Koj6UFpNeLJ5ee4wkdumVBGqIZkrHmLCzZqPey2c7eM_xTMGC2I7GhaPBoOYVaypYfSWcPB4amekrhvso6VMAa3nc6dp3lWNrHQbK6U1RA4MKBXMmUuWfCuSc36do_7wVJIUQAEMsdlwiLV1XbEtVy9b2uLInioaMNMTjTCzsoHdlwm0oIO6gkurK6Qh_rzXUM1c3e23lboM_be6LgpcncS_4BTJ7FmrtdxbaOMDFNHA0GZgldmOScFAczhDf6gwI-5CMTAGxCN-xnhrx9SmfZNRIVYubDBDUjj1Kh2NuhF4oEQjTsUnNDDYwHBBn_mUu8xsJmOf48opqW9DF_J4qlg0jMbyZXOsCWmoD_7HQTOnnt01PDCQ42vjVsYFN2H9h0cWfjGHXF0J_jPbrIvjsnOSgVUy8qX6ZgM-E9T5feZTMoyc11LSPfWLx5LbbCluAQTXaSI1EigVEGFfKkReVuVWkXB1yQ_gm2cPnq35c9IxecG4I49euWkp2-49JqS45BMUvdH-sPnIDuwETUj1FS6JNTzQfv4bfYYB_vTTwhstLkxJcSH1Hlo\",\"digitalAssetId\":\"9967008a-e8c2-4517-a447-bfad36e6c5b8\"}"|"ct"="spkcwc"|"v"="1.0"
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

ubuntu@jumphost:~$ kubectl -n f5-utils get secrets licensestatus --template={{.data.licensestatus}} | base64 -d | jq
{"Name":"","State":12,"ErrCode":0,"ErrString":"","OperatorAction":"","DigitalAssetId":"9967008a-e8c2-4517-a447-bfad36e6c5b8","LicenseExpiryDate":"2025-05-12T00:00:00Z","EntitlementType":"paid","IsActive":true}
```

</details>  

&nbsp;

## Appendix:
### Reference to YAML files used in this section

- [crd-values.yaml](https://gitlab.com/etlawby/udf-cne/-/raw/main/bnk-2.0.0-ga/crd-values.yaml)
- [flo-values.yaml](https://gitlab.com/etlawby/udf-cne/-/raw/main/bnk-2.0.0-ga/flo-values.yaml)
- [gatewayclass.yaml](https://gitlab.com/etlawby/udf-cne/-/raw/main/bnk-2.0.0-ga/gatewayclass.yaml)
- [bnk-gatewayclass.yaml](https://gitlab.com/etlawby/udf-cne/-/raw/main/bnk-2.0.0-ga/bnk-gatewayclass.yaml)
- [csrc.yaml](https://gitlab.com/etlawby/udf-cne/-/raw/main/bnk-2.0.0-ga/csrc.yaml)
- [internal-vlan.yaml](https://gitlab.com/etlawby/udf-cne/-/raw/main/bnk-2.0.0-ga/internal-vlan.yaml)



#
#### Navigation
Next: 5. [L4 Ingress](05-ingress.md)  
Lab Guide [Table of Contents](00-overview.md)