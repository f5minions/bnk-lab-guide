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

## Configure Kubernetes

The Kubernetes cluster has been created using using Kubespray. A default configuration has been deployed, including the default Calico CNI installational.

Additionally, Multus has been enabled

### Verify Kubernetes infrastructure

```bash
kubectl get nodes
``` 

![CTF challenge](images/ctf.png)

### Verify Multus configuration

```bash
kubectl get daemonset kube-multus-ds-amd64 -n kube-system
``` 




#
#### Navigation
Next: 3. [DPU configuration](03-dpu.md)  
Lab Guide [Table of Contents](00-overview.md)