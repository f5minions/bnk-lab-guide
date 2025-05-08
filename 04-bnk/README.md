# 4. Deploy BNK
[Home page](../README.md)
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
9. Troubleshooting<br>
10. Analytics
</details>


## Deployment
From the Jumphost, run the following commands:
```bash
kubectl apply -f far-secret.yaml
kubectl apply -f far-secret.yaml -n f5-utils

helm upgrade --install f5-spk-crds-common oci://devrepo.f5.com/charts/f5-spk-crds-common --version 8.7.4 -f crd-values.yaml

helm upgrade --install f5-spk-crds-service-proxy oci://devrepo.f5.com/charts/f5-spk-crds-service-proxy --version 8.7.4 -f crd-values.yaml

helm upgrade --install flo oci://devrepo.f5.com/charts/f5-lifecycle-operator --version v1.7.8-0.3.37 -f flo-values.yaml



kubectl apply -f https://github.com/kubernetes-sigs/gateway-api/releases/download/v1.2.0/standard-install.yaml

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
ubuntu@jumphost:~/my-bnk$ kubectl get pods
NAME                                         READY   STATUS     RESTARTS        AGE
f5-ipam-operator-78d9c9d664-zsmgg            1/1     Running    1 (3h48m ago)   8h
flo-f5-lifecycle-operator-5db565fc76-pnwsr   2/2     Running    0               8h

ubuntu@jumphost:~/my-bnk$ kubectl -n f5-utils get pods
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

**NOTE:** You may notice the **csrc** pod is missing. This is bug and we will work around this
during the egress use case.

**NOTE:** The **f5-node-labeler** DaemonSet is stuck in the `Init` state. This is okay because
this is running on a VM environment. BNK will remain functional throughout this lab.

**NOTE:** You may also notice some pods in the **f5-utils** namespace that are in the `Pending`
state. BNK is pushing our CPU resources on our cluster so some can not start. This one here is
related to **dssm** so it is okay for now in this lab.


kubectl apply -f bnk-gatewayclass.yaml 
kubectl apply -f gatewayclass.yaml 

kubectl apply -f internal-vlan.yaml

``` 

#
#### Navigation
Next: 5. [L4 Ingress](05-ingress/README.md)  
Lab Guide [Table of Contents](../README.md)