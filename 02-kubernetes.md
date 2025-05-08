# 2.Kubernetes Configuration 
[Main page](../README.md)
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

## Configure Kubernetes

The Kubernetes cluster has been created using using Kubespray. A default configuration has been deployed, including the default Calico CNI installational.

Additionally, Multus has been enabled

#### Verify Kubernetes infrastructure

```bash
kubectl get nodes
``` 

![CTF challenge](../images/ctf.png)

#### Verify Multus configuration

```bash
kubectl get daemonset kube-multus-ds-amd64 -n kube-system
``` 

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


#
#### Navigation
Next: 3. [DPU configuration](03-dpu/README.md)  
Lab Guide [Table of Contents](../README.md)