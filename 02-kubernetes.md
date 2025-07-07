# 2.Kubernetes Configuration

[Home page](00-overview.md)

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
cat ~/secrets/cne_pull_64.json | helm registry login -u _json_key_base64 --password-stdin repo.f5.com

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
Lab Guide [Table of Contents](00-overview.md)