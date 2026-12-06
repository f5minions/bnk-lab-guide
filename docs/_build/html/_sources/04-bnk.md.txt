# 4. Deploy BNK [v2.2.0]

**Updated for 2.2.0-ga deployment**

If you want to deploy v2.0 instead of v2.2, click here: [BNK v2.0 deployment](04-bnk-2.0.md)<br>
If you want to deploy v2.1 instead of v2.2, click here: [BNK v2.1 deployment](04-bnk.md)

[Home page](00-overview.md)

<details markdown="1">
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
12. [Additional Tools](12-tools.md)<br>

</details>

[![CTF challenge](images/ctf.png)](https://ctf.secure-demo.net)<br>
**Challenges in this section: Challenge 2, 3**

## 4.1 Deployment

### 4.1.1 Deploy FLO

BNK deployments are orchestrated by the F5 Lifecycle Operator (FLO). FLO is deployed using HELM. Prior to deploying FLO, we need to configure a secret to allow HELM to access the F5 Repo (FAR).

All configuration is performed on the Jumphost, from the ~/udf-cne/bnk-2.2.0-ga/ directory. We will create a new directory for v2.2 and 
restart bash to update the environment.

```bash
source ~/udf-cne/bnk-2.0.0-ga/scripts/upgrade/2.2.0/update-environment.sh
```

**Note: By default, the CNEinstance CR deployment will install the product in the ```default``` namespace. However, this approach is not recommended. Therefore, we will use the ```f5-bnk``` for BNK deployment. Ensure you configure resources in the correct namespace!**

From the Jumphost, run the following commands:
```bash

# authentication details for FAR repo
bash create-far-secret-repo.sh # creates far-secret.yaml from cne_pull_64.json
kubectl apply -f far-secret.yaml -n f5-bnk
kubectl apply -f far-secret.yaml -n f5-utils
cat cne_pull_64.json | helm registry login -u _json_key_base64 --password-stdin repo.f5.com

# Deploy F5 Lifecycle Operator (FLO)
helm upgrade --install flo oci://repo.f5.com/charts/f5-lifecycle-operator --version v2.9.27-0.2.10 -f flo-values.yaml -n f5-bnk
```

check the operator pod is running

```bash
ubuntu@jumphost:~/udf-cne/bnk-2.2.0-ga$ kubectl get pods -n f5-bnk
NAME                                         READY   STATUS    RESTARTS   AGE
flo-f5-lifecycle-operator-69d64b587d-dng9g   1/1     Running   0          2m32s
```

### 4.1.2 Deploy BNK

BNK follows the GatewayAPI specification to reduce the dependency of vendor-proprietary CRDs. These are complemented with F5-specific CRDs which add additional functionality.

**Note:** In BNK 2.2, FLO automatically installs the required CRDs. However, if there are previous CRDs that have been manually deployed, they will not be updated.
The script ~/udf-cne/bnk-2.2.0-ga/scripts/upgrade/2.2.0/delete-crds.sh can be used to delete the existing CRDs.

Deployment of Gateways is performed at two levels:

GatewayClass - a Cluster-wide configuration. In BNK, this comprises the following objects:

**GatewayClass**
- CNEinstance (F5 CRD)
- GatewayClass (GatewayAPI CRD)<br>

**Gateways**
- Gateway (GatewayAPI CRD)

In this section, we will configure the GatewayClasses. This will cause FLO to instantiate all the required BNK components, ready for Services to be deployed. We also need to use the GatewayAPI gateway class to associate BNK with the GatewayAPI resources.

<details markdown=1>
<summary>Expand: Before deploying BNK, you should see the following in the `f5-bnk` and `f5-utils` namespaces</summary>

```bash
ubuntu@jumphost:~/udf-cne/bnk-2.2.0-ga$ kubectl get pods -n f5-bnk
NAME                                         READY   STATUS     RESTARTS        AGE
flo-f5-lifecycle-operator-5db565fc76-pnwsr   2/2     Running    0               8h

ubuntu@jumphost:~/udf-cne/bnk-2.2.0-ga$ kubectl -n f5-utils get pods
No resources found in f5-utils namespace.
```

</details>  

### Follow flo-f5-lifecycle-operator logs before BNKGatewayClass instantiation 
*Optional:* Open a new session on *Jumphost* and follow the FLO logs using ```kubectl logs deployments/flo-f5-lifecycle-operator -n f5-bnk -f```  

&nbsp;

### Instantiate the CNEinstance 

**Note from v2.2.0, the BNKgatewayclass CR is replaced by the more general CNEinstance CR**

Use the `cne-instance.yaml` file:  

```bash
kubectl apply -f cne-instance.yaml -n f5-bnk
```

The YAML configuration below describes a Custom Resource (CR) for a Kubernetes cluster with the `CNEinstance`
resource type. The resource is defined within the Kubernetes ecosystem under the `k8s.f5.com/v1`
API group and is used by FLO to deploy BNK.

Let’s look at the spec section of the YAML:

##### **General Structure**

```yaml
apiVersion: k8s.f5.com/v1
kind: CNEInstance
metadata:
  name: "f5-cne-controller"
  namespace: f5-bnk
spec:
  product:
    gatewayAPI: true
    type: BNK
  manifestVersion: 2.2.0-3.2226.0-0.0.385
  wholeCluster: true
  storageClassName: nfs
  dpu:
    enabled: false
  # containerPlatform: Generic # moved to flo-values in v2.2.0
  # Disable telemetry
  telemetry:
    loggingSubsystem:
      enabled: false
    metricSubsystem:
      enabled: true
  certificate:
    clusterIssuer: bnk-ca-cluster-issuer
  deploymentSize: "Small"
  registry:
    uri: "repo.f5.com"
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
  # BGP
  dynamicRouting:
    enabled: true
  # Core dump files
  coreCollection:
    enabled: false
  
  # AFM
  # for testing, reduce resources required by pod
  firewallACL:
    enabled: false # firewallACL

  advanced:
  # use demo mode for deployment in UDF
    demoMode:
      enabled: true
  # enable maintenanceMode using kubectl patch
    maintenanceMode:
      enabled: false
    pseudoCNI:
      env:
      - name: "DISABLE_CHECKSUM_OFFLOAD" # required for smae-node egress in VM environment
        value: "true"
      - name: "EXCLUDE_CIDR"
        value: "100.96.8.0/11,100.96.0.0/11"
    tmm:
      env:
      - name: "TMM_CALICO_ROUTER"
        value: "default"
      - name: "TMM_MAPRES_ADDL_VETHS_ON_DP"
        value: "true"
      - name: "TMM_K8S_ROUTES"
        value: "169.254.0.0/16,10.233.0.0/16"
        
    envDiscovery: # added for CNE v2.2.0
      enabled: false
      stopOnFail: true
      runAfterSuccess: true
      disableCheckVFs: true
      disableCheckSFConfig: false
      disableCheckTaints: false
```

##### **What Does This YAML Configuration Achieve?**

| **Field**                                | **Details**                                                                                                    |
|------------------------------------------|----------------------------------------------------------------------------------------------------------------|
| **`manifestVersion`**                    | Specifies the BNK Version to use, also known as the manifest version. It has versions all containers when BNK is deployed. |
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

Take a look at the [CNEinstance CR](https://clouddocs.f5.com/bigip-next-for-kubernetes/2.2.0-GA/bnk-gatewayclass-parameters.html?highlight=bnkgatewayclass)
and the [Install BIG-IP Next for Kubernetes](https://clouddocs.f5.com/bigip-next-for-kubernetes/2.1.0-GA/bnk-install-bnk.html)
pages for additional details.

This YAML file creates an `CNEinstance` custom resource which BNK will get deployed though FLO.
Ensure that:
- The `networkAttachment` names (`external-net`, `internal-net`) correspond to valid
NetworkAttachmentDefinitions in the cluster.


After waiting a few minutes you should see BNK is now installed.

```bash
ubuntu@jumphost:~/udf-cne/bnk-2.1.0-ga$ kubectl get pods -n f5-bnk
NAME                                         READY   STATUS     RESTARTS        AGE
f5-cne-controller-7d896cff88-tfqtm           3/3     Running    0               8h
f5-tmm-5kw2g                                 2/2     Running    2 (3h48m ago)   8h
flo-f5-lifecycle-operator-5db565fc76-pnwsr   2/2     Running    0               8h

ubuntu@jumphost:~/udf-cne/bnk-2.1.0-ga$ kubectl -n f5-utils get pods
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

The CSRC pods (known as the
**pseudoCNI**) are responsible for creating the proper VXLAN routes on the node of our application deployment. The **f5-spk-csrc** Daemonset is deployed automatically in 2.1.

**NOTE:** You may also notice some pods in the **f5-utils** namespace that are in the `Pending`
state. BNK is pushing our CPU resources on our cluster so some can not start. This one here is
related to **dssm** so it is okay for now in this lab.

### Instantiate the Gateway API GatewayClass CR  

```bash
kubectl apply -f gatewayclass.yaml
```

**Wait for all containers to reach the running state before attempting to configure licencing. This may take a few minutes.**


### 4.2 Licencing

Licencing is enabled with a JWT token which can be applied by FLO. In this lab, we will apply the licence manually using the CWC API.
For this lab, a Bash function is used to simplify the API call. (You can use ```declare -f cwc-api``` to see what this command does)

If you are not using the UDF Blueprint, you can still use ```cwc-api``` by installing **cne-tools**. Refer 
to [Additional Tools](12-tools.md) for details.

Run ```cwc-api``` to check the CWC status. The typical output is below. If it does not return anything, CWC is still starting.
Wait a minute and try again.

```bash
ubuntu@jumphost:~/udf-cne/bnk-2.2.0-ga$ cwc-api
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

In BNK 2.2.0, the licencing process is slightly different depending on whether you are using External Production (customer) or Internal Development (F5) licences.
You can check the JWT with the following command:

```bash
cat secrets/latest.jwt | cut -d. -f1 | base64  -d | jq .jku
```

**If the JKU in the JWT is https://product.apis.f5.com/ee/v1/keys/jwks, this means a customer JWT is being used - proceed directly to VLAN creation.**

If the JKU is https://product-tst.apis.f5networks.net/ee/v1/keys/jwks, you are using an internal JWT - see the process below to change the configuration.


<details markdown=1>
<summary>Configuration with internal JWT</summary>

If a internal JWT is used for licencing, it is necessary to change to keys the CWC uses to communicate with the F5 licencing server.
This can be done using the commands below. Note, in 2.2, there are **NO** default values.

**Only** run these commands if the JKU is https://product-tst.apis.f5networks.net/ee/v1/keys/jwks, otherwise the licensing will fail.

```bash
helm upgrade flo oci://repo.f5.com/charts/f5-lifecycle-operator --version v1.198.4-0.1.36 --reuse-values -f flo-values-cpcl-internal.yaml -n f5-bnk
```
**Note:** if using a different version, use ```helm list -A``` to get the version information.

Restart (delete) the CWC pod, and run the reactive command once all containers in the CWC are running again.

```bash
kubectl rollout restart deployment f5-spk-cwc -n f5-utils
cwc-api reactivate -X POST -d@secrets/latest.jwt
```

If ```cwc-api``` returns ```"Error": "Unverifiable JWT: JWT verification failed. Error: crypto/rsa: verification error"``` it is likely the
wrong keys are being used. If you need to change back to keys for an internal JWT, re-apply the original Helm chart, then perform licencing again,
as shown below.

_If using a new Evaluation JWT, it will be necessary to additionally delete the existing license details using the script as shown. This is because it
is not possible to 'reactivate' a trial._

```bash
# ONLY run these commands if you need to revert to Customer JWT
helm upgrade --install flo oci://repo.f5.com/charts/f5-lifecycle-operator --version v1.198.4-0.1.36 -f flo-values-cpcl.yaml -n f5-bnk
bash license-del.sh #required only if using evaluation JWT
```
**Note:** if using a different version, use ```helm list -A``` to get the version information.

Restart (delete) the CWC pod, and run the reactive command once all containers in the CWC are running again.

```bash
kubectl rollout restart deployment f5-spk-cwc -n f5-utils
cwc-api reactivate -X POST -d@secrets/latest.jwt
```

</details>  

### 4.3 Create vlan
The F5SPKVLAN Custom Resource (CR) configures the Traffic Management Microkernel (TMM) network interface settings: VLAN tags, Self IP addresses, Maximum Transmission Size (MTU), bonding, and packet hashing algorithms. For the full list of CRs, refer to the [BIG-IP Next for Kubernetes CRs](https://clouddocs.f5.com/bigip-next-for-kubernetes/2.2.0-GA/spk-custom-resources.html).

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
"ts"="2025-04-16 16:16:24.658"|"l"="info"|"m"="Signature verification successful"|"lt"="A"|"id"="18030-000106"|"status"=""|"payload"="{\"reportType\":\"initialize\",\"reportName\":\"BNK-6e59333c-1199-4119-bd39-c0245c11ad7d\",\"observationStartTime\":\"20 ...(이하 생략)..."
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

- [flo-values.yaml](https://gitlab.com/etlawby/udf-cne/-/raw/main/bnk-2.2.0-ga/flo-values.yaml)
- [gatewayclass.yaml](https://gitlab.com/etlawby/udf-cne/-/raw/main/bnk-2.2.0-ga/gatewayclass.yaml)
- [cne-instance.yaml](https://gitlab.com/etlawby/udf-cne/-/raw/main/bnk-2.2.0-ga/cne-instance.yaml)
- [csrc.yaml](https://gitlab.com/etlawby/udf-cne/-/raw/main/bnk-2.2.0-ga/csrc.yaml)
- [internal-vlan.yaml](https://gitlab.com/etlawby/udf-cne/-/raw/main/bnk-2.2.0-ga/internal-vlan.yaml)



#
#### Navigation
Next: 5. [L4 Ingress](05-ingress.md)  
Lab Guide [Table of Contents](00-overview.md)

