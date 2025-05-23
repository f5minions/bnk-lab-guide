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
Lab Guide [Table of Contents](00-overview.md)