# 3. Configure DPU Networking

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

## 3.1 DPU Deployment
In production deployments, the BNK dataplane (TMM pods) runs on ARM cores on the Nvidia Bluefield-3 DPU cards. Each DPU card is configured as an separate Kubernetes Node and attached to the cluster. The DPU interfaces to the CPUs within the server over the PCIe bus

### 3.1.1 Configure DPU connectivity

In this lab, we will simulate the DPU cards by deploying additional Ubuntu instances. A GRE tunnel is configured to represent the PCIe bus.

Run the following Bash script to configure the required networking from the Jumphost. 
```bash
bash ~/udf-cne/bnk-2.0.0-ga/scripts/deploy/030-deploy-dpu-conf.sh
``` 


### 3.1.2 Create network-attachments

In Kubernetes, NetworkAttachmentDefinition is a Custom Resource Definition (CRD) that is used primarily in the Multus CNI (Container Network Interface) plugin framework to define and manage additional network configurations for pods. It allows containers to have multiple network interfaces, beyond the default network interface provided by Kubernetes.

In this demo we will attach two interfaces: **external-net** and **internal-net**.

Here is the configuration for the external interface:

```yaml
apiVersion: k8s.cni.cncf.io/v1
kind: NetworkAttachmentDefinition
metadata:
  name: external-net
  namespace: f5-bnk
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
| `metadata.name`       | The name of the network attachment definition. Here, it is `external-net`.                               |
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

## Appendix:
### Reference to YAML files used in this section

- [network-attachments.yaml](https://gitlab.com/etlawby/udf-cne/-/raw/main/bnk-2.0.0-ga/network-attachments.yaml)

#
#### Navigation
Next: 4. [BNK deployment](04-bnk.md)  
Lab Guide [Table of Contents](00-overview.md)