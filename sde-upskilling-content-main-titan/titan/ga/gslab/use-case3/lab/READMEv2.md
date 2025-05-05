# Install and Configure Titan - Interactive lab

In this lab we are going to deploy BIG IP for Kubernetes (or BNK) v2.0.0 to the existing Kubernetes cluster.  It is expected that in the near future BNK will include CNF, SPK and Titan.

## NFS Server

One requirement for BNK 2.0 is an NFS server. This step is normally complete by an admin

We will be setting up an NFS server on the host for these labs

```shell
sudo apt update
sudo apt install nfs-kernel-server
sudo mkdir /mnt/nfs
sudo chown nobody:nogroup /mnt/nfs
```

Now lets update your `/etc/exports`. You will need to update this file so you only have the
following line. The NFS server must hav the `no_root_squash` option.

```shell
/mnt/nfs  *(rw,sync,no_subtree_check,no_root_squash)
```

You config should look like the following.

```shell
npi@titan5:~$ cat /etc/exports
# /etc/exports: the access control list for filesystems which may be exported
#               to NFS clients.  See exports(5).
#
# Example for NFSv2 and NFSv3:
# /srv/homes       hostname1(rw,sync,no_subtree_check) hostname2(ro,sync,no_subtree_check)
#
# Example for NFSv4:
# /srv/nfs4        gss/krb5i(rw,sync,fsid=0,crossmnt,no_subtree_check)
# /srv/nfs4/homes  gss/krb5i(rw,sync,no_subtree_check)
#
/mnt/nfs  *(rw,sync,no_subtree_check,no_root_squash)
```

Now load the config

```shell
sudo exportfs -ra
```

Your NFS server is now ready to go.

## Labels, Taints and namespaces

Your cluster at this time should have two nodes, the host node and the DPU node. We are going to deploy our work load to the control node which is supported but not common in production environments.  If you check the taints on your host node you should find we do not have the common NoSchedule taint on the host node.

```bash
kubectl describe nodes titan5 | grep -i taint
```

We will be marking the DPU node for the **tmm** application but it should not run any other workload. Here we are going to taint the DPU node with a NoSchedule directive and dpu=true.

>**Note**: Replace \<dpu-node-name\> with your actual dpu node name

```bash
kubectl taint node <dpu-node-name> dpu=true:NoSchedule
```

Now we want to add a label to the DPU node for app=f5-tmm to help with the POD scheduling.

```bash
kubectl label nodes <dpu-node-name> app=f5-tmm
```

BNK use two namespaces, default and f5-utils.  We are going to create the namespace f5-utils now.

```bash
kubectl create ns f5-utils
```

We are going to crete a bnk-install folder exists to manage our Titan related configuration files, this folder may have been created previously.

```bash
mkdir ~/bnk-install/
cd ~/bnk-install/
```

## Authenticating to the F5 Artifact Registry (FAR)

F5 now has their own Repository or Registry like Docker hub.  We need to create a couple objects to authenticate to the repo and pull down the Titan packages.  In this example we are pointing to **devrepo.f5.com** but in Production this would be **repo.f5.com**.

We need a valid token for authorization to the F5 repository.  We are going to grab a token from the artifactory but customers will get their token from [MyF5.com](https://myf5.com).

```bash
cd ~/bnk-install/
curl -L -O  https://publish.artifactory.f5net.com/artifactory/f5-f5ingress-generic/f5-far-dev-auth-key.tgz
tar xvf f5-far-dev-auth-key.tgz
```

We are going to use the following script to consume our token and create a secret file that we can deploy to our Kubernetes cluster.

Use the following code snippet to create a file called **create-far-secret-devrepo.sh**.

```bash
#!/bin/bash

# PRODUCTION Create a file with content downloaded from devrepo.f5.com (To be replaced with repo.f5.com when sharing outside F5)
# SERVICE_ACCOUNT_KEY=$(cat cne_pull_64.json)

# DEV Create a file with content downloaded from devrepo.f5.com (To be replaced with repo.f5.com when sharing outside F5)
SERVICE_ACCOUNT_KEY=$(cat dev_pull_64.json)

# Create the SERVICE_ACCOUNT_K8S_SECRET variable by appending "_json_key_base64:" to the base64 encoded SERVICE_ACCOUNT_KEY
SERVICE_ACCOUNT_K8S_SECRET=$(echo "_json_key_base64:${SERVICE_ACCOUNT_KEY}" | base64 -w 0)

# Create the secret.yaml file with the provided content
cat << EOF > far-secret.yaml
---
apiVersion: v1
kind: Secret
metadata:
  name: far-secret
data:
  .dockerconfigjson: $(echo "{\"auths\": {\
\"devrepo.f5.com\":\

{\"auth\": \"$SERVICE_ACCOUNT_K8S_SECRET\"}}}" | base64 -w 0)
type: kubernetes.io/dockerconfigjson
EOF
```

Now we can make the **create-far-secret-devrepo.sh** script executable, create our secrets objects and deploy them to our kubernetes cluster.

```bash
cd ~/bnk-install/
chmod 755 create-far-secret-devrepo.sh
./create-far-secret-devrepo.sh
```

Now we can deploy the secrets to the default and f5-utils namespaces.

```bash
kubectl -n f5-utils apply -f far-secret.yaml
kubectl apply -f far-secret.yaml
```

Finally we need to Sign in to helm registry hosted on devrepo.f5.com (customers will use **repo.f5.com**) for the same purposes.

```bash
cat dev_pull_64.json | helm registry login -u _json_key_base64 --password-stdin https://devrepo.f5.com
```

Now we are going to use the Dev Helm repo to download the f5 certificate tools used to create the client and server certs for Titan.  The **gen_cert.sh** script will create the certificates that will be used by the Cluster Wide Controller (CWC). The CWC manages the license registration and the debug API.

>**Note**: Customer would use repo.f5.com for the same purpose.

```bash
cd ~/bnk-install/
helm pull oci://devrepo.f5.com/utils/f5-cert-gen --version 0.9.1
tar zxvf f5-cert-gen-0.9.1.tgz
chmod 755 cert-gen/gen_cert.sh
cert-gen/gen_cert.sh -s=api-server -a=f5-spk-cwc.f5-utils -n=1
kubectl apply -f cwc-license-certs.yaml -n f5-utils
kubectl apply -f cwc-license-client-certs.yaml -n f5-utils
```

<!-- ## Adding the F5 Scalable Function Container Network Interface  (SF-CNI)

The BlueField 3 exposes two PCI devices on both the host and the DPU, one for each interface on the card.  Virtual Functions are additional PCI devices on the Host allowing direct network traffic with the DPU via the PCI bus.  Scalable Functions (SF) are lightweight VFs on the DPU that allow physical functions to be shared by multiple applications.  F5 has created a the SF binary to support and simply the steps required to manage the SFs on the DPU and share them with TMM.

Customer will download a copy of the SF binary from repos.f5.com but in this lab we wil get a copy from the internal resource devrepo.f5.com using helm.

```bash
helm pull oci://devrepo.f5.com/utils/f5-eowyn  --version 2.0.0-LA.1-0.0.11
tar zxvf f5-eowyn-2.0.0-LA.1-0.0.11.tgz
```

Next we want to copy this binary to **/opt/cni/bin** on your DPU host.  In the following example the dpu hostname is titanX-dpu.npi.f5net.com you will need to change this value to match your environment.


>**Note**: Be sure to update the host name in these commands from **titanX** to your actual host name.

```bash
scp f5-eowyn/sf titanX-dpu.npi.f5net.com:
ssh titanX-dpu.npi.f5net.com "sudo cp ~/sf /opt/cni/bin"
``` -->

## Network attachment definitions for the NVIDIA ports

Now we will create the network attachment definitions.  Here we are pointing to the BlueField 3 interface 0 and 1.

```bash
cd ~/bnk-install/
cat << EOF | tee network-attachments.yaml
apiVersion: "k8s.cni.cncf.io/v1"
kind: NetworkAttachmentDefinition
metadata:
  name: sf-external
  annotations:
    k8s.v1.cni.cncf.io/resourceName: nvidia.com/bf3_p0_sf
spec:
  config: '{
  "type": "sf",
  "cniVersion": "0.3.1",
  "name": "sf-external",
  "ipam": {},
  "logLevel": "debug",
  "logFile": "/var/log/sf/sf-external.log"
}'

---
apiVersion: "k8s.cni.cncf.io/v1"
kind: NetworkAttachmentDefinition
metadata:
  name: sf-internal
  annotations:
    k8s.v1.cni.cncf.io/resourceName: nvidia.com/bf3_p1_sf
spec:
  config: '{
  "type": "sf",
  "cniVersion": "0.3.1",
  "name": "sf-internal",
  "ipam": {},
  "logLevel": "debug",
  "logFile": "/var/log/sf/sf-internal.log"
}'
EOF
```

Now we can apply the network attachments.

```bash
kubectl create -f network-attachments.yaml
```

## Setting up NFS Storage

One prerequisites for BNK 2.0 is it needs a NFS. An NFS should already be configured in a previous
step. We will now start CSI driver pods to enable NFS on the k8s cluster.

```shell
helm repo add csi-driver-nfs https://raw.githubusercontent.com/kubernetes-csi/csi-driver-nfs/master/charts
helm upgrade --install csi-driver-nfs csi-driver-nfs/csi-driver-nfs --namespace kube-system --set kubeletDir=/var/lib/kubelet
```

Now we wait until the service is up. You can run the following command to wait.

```shell
kubectl wait --for=condition=Ready pods --all -n kube-system
```

Once the CSI pods are up and running, we will create a **StorageClass** and make this the default.
You can use the one we defined in this lab.

```bash
cd ~/bnk-install/
cat << EOF | tee storageclass.yaml
allowVolumeExpansion: true
apiVersion: storage.k8s.io/v1
kind: StorageClass
metadata:
  annotations:
    storageclass.kubernetes.io/is-default-class: "true"
  name: nfs
parameters:
  share: /mnt/nfs
  server: <IP of your host>
provisioner: nfs.csi.k8s.io
reclaimPolicy: Delete
volumeBindingMode: Immediate
mountOptions:
  - hard
  - nfsvers=4.0
EOF
vi storageclass.yaml
```

## Install the F5 Lifecycle Operator (FLO)

The F5 Lifecycle Operator (FLO) assists with the installation of BNK 2.0, pulling down required
pods and configurations.

Now we are going to install the FLO chart.

Lets start by creating the `flo-values.yaml` file that we will use.

Be sure to paste your JWT in this file. Below is an example of the JWT to use.
```bash
eyJhbGciOiJSUzUxMiIsInR5cCI6IkpXVCIsImtpZCI6InYxIiwiamt1IjoiaHR0cHM6Ly9wcm9kdWN0LXRzdC5hcGlzLmY1bmV0d29ya3MubmV0L2VlL3YxL2tleXMvandrcyJ9.eyJzdWIiOiJUU1QtYzFjODEyNjItODE3Zi00OTE1LWFiNTctZWFkN2FhMzdlNjFkIiwiaWF0IjoxNzM4MzY5NDc0LCJpc3MiOiJGNSBJbmMuIiwiYXVkIjoidXJuOmY1OnRlZW0iLCJqdGkiOiJlOWVmZDNkMS1lMDMyLTExZWYtOTZkYy0xMTA5YzIxMGRiZGIiLCJmNV9vcmRlcl90eXBlIjoicGFpZCIsImY1X3NhdCI6MTc2OTkwNTQ3NH0.cFrv55L7utaeG_4dyysANxE4BroVMdxJETtbNDWVb8RGCEvhdZJJMtDMlO7F-nKvyG3QfLpFUdsOL6_v8nUfwwzA5sAAkLbUhKHfXnRS7E3xx-278tDbilNlhW-wlJn7fMw-88xqfCi9N5Ww4-YhXuO4c7Feo5j0HVLVX3GnYOpcbnVwvlnYeIkRNygj9re1OkNLpswNMIhmtGUHfxyc8h9kvbsarmfDRmdOBezq1T625f3EU91wL6C5hbCZ3S9NH6_Dx7tqUK0brRxkFgNoI18wHnIzIbS8NRz9K8tqrGERQUvS-AqdcWKDydbKYuT9TWmlrpCCJREz5rqOuO7XeMRG3kcwAQKii_1MrzC4UI4B4zD0BhimORBNBh5WEsPAUhIOPBUZdlPjOvH-zZa0Xy1aoE8AbhKzjIrVei_o3w98FrlnfdxKIU3Pn_paSBWwwCxiP6x6JzKH7cDBq_FzNaadCiiIrAd0_YgZQO8JhgX7vtKSylRdrTvnRKwrv77vMlpa0nVzaRb3oMJQ3yUWj-zX3qr6cNrswFC1ANqe28pC1OLjMYDZNwt2g_nRScvdq5zcDMfiGO-y_XPDZV0MsBIrkIYkvVtHBIRI_ofM3-jbUISq8KfLFH8Ljfs-7EbyHxDpE64kISxA2Ga0cXN9B1yDA6_Sygvd0RdAFaqiWIg
```

Additional information of all variables for
[F5 Lifecycle Operator (FLO)](https://clouddocs.f5.com/bigip-next-for-kubernetes/2.0.0-GA/bink-flo-parameters.html).

```shell
cd ~/bnk-install/
cat << EOF | tee flo-values.yaml
orchestrator:
  enabled: true
global:
  certmgr:
    external: true
conversion:
  namespace: f5-utils

global:
  imagePullSecrets:
    - name: far-secret
  certmgr:
    clusterIssuer: bnk-ca-cluster-issuer

image:
  repository: devrepo.f5.com/images
  name: f5-lifecycle-operator
  pullPolicy: Always

namespace: "default"

fluentbit_sidecar:
  enabled: true
  image:
    name: f5-fluentbit

f5-ipam-operator:
  image:
    repository: devrepo.f5.com/images
    pullPolicy: IfNotPresent
  namespace: "default"
  nameOverride: "f5-ipam-operator"
  fullnameOverride: "f5-ipam-operator"

license:
  jwt: <YourJWKHere>
EOF
vi flo-values.yaml
```

>**Note**: Customer would use **repo.f5.com** for the same purpose.

```bash
helm upgrade --install flo oci://devrepo.f5.com/charts/f5-lifecycle-operator \
  --version v1.7.8-0.3.37 \
  -f flo-values.yaml
```

![Helm install](images/helm-install-orchestrator.png)

At this point, you should see the following pods running in the namespace where FLO is installed.
For the case here, it is the `default` namespace.

There are also **f5.com** specific CRDs that are installed as a result of this. You can see them
by running the following below.

```shell
kubectl get crd | grep k8s.f5.com
```

## Installing F5 CRDs

Now let's install the F5 CRDs which will include the common and service proxy CRDs.

NOTE: If you've worked with LA, the **orchestrator** installed these for you. In GA, FLO cannot do
it so this is a step you will need to do.

Installing them is done via `helm` so let's create a values file for this, named `crd-values.yaml`.

```shell
cd ~/bnk-install/
cat << EOF | tee crd-values.yaml
orchestrator:
  enabled: true
global:
  certmgr:
    external: true
conversion:
  namespace: f5-utils
EOF
```

We are now ready to install the CRDs. Run the following command below to install the common CRDs.

```shell
helm upgrade --install f5-spk-crds-common oci://devrepo.f5.com/charts/f5-spk-crds-common \
  --version 8.7.4 \
  -f crd-values.yaml
```

Then run the followign command below to install the service proxy CRDs.

```shell
helm upgrade --install f5-spk-crds-service-proxy oci://devrepo.f5.com/charts/f5-spk-crds-service-proxy \
  --version 8.7.4 \
  -f crd-values.yaml
```

Below are the resulting CRDs that are installed. Run the following command below to view them.

```shell
kubectl get crd | grep k8s.f5net.com
```

## Start BNK 2.0 using FLO

We are now ready to start BNK. We've setup the config so we are disabling the following service
because they are not the focus on this upskilling session. It also reduces the number of pod running
for simplicity.
1. Telemetry
1. BGP
1. Firewall ACL

NOTE: A change from LA is you only need to create one CR, BNKGatewayClass, to start BNK.

Now let's create the **BNKGatewayClass** configuration.

```shell
cd ~/bnk-install/
cat << EOF | tee bnkgatewayclass-cr.yaml
apiVersion: k8s.f5.com/v1
kind: BNKGatewayClass
metadata:
  labels:
    app.kubernetes.io/name: f5-lifecycle-operator
    # app.kubernetes.io/managed-by: kustomize # Check to see if this is required.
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
    repository: "devrepo.f5.com/images"
    imagePullSecrets:
    - name: far-secret
    imagePullPolicy: Always
  networkAttachments:
  - sf-external
  - sf-internal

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
      enabled: false
    maintenanceMode:
      enabled: false
    pseudoCNI:
      env:
      - name: "EXCLUDE_CIDR"
        value: "100.96.8.0/11,100.96.0.0/11"
    tmm:
      env:
      - name: "TMM_CALICO_ROUTER"
        value: "default"
EOF
```

You can find additional information in the
[BNKGatewayClass CR](https://clouddocs.f5.com/bigip-next-for-kubernetes/2.0.0-GA/bnk-gatewayclass-parameters.html)
guide.

And let's go ahead and start BNK by creating this CR.

NOTE: FLO will check to make sure your **net-attach-def** are created in your **networkAttachments** section of this CR.
If nothing is happening after you applied the CR, check to make sure it is created.

```shell
kubectl create -f bnkgatewayclass-cr.yaml
```

<!-- add screenshot with output for test -->

The following command will monitor the pods and update as they reach the ready state for up to 5 minutes.

```bash
kubectl wait --for=condition=Ready pods --all --all-namespaces --timeout=300s
```

## F5 TMM Self IP addresses and VLANS

One of the CRs that we added to the Kubernetes cluster was the **f5-spk-vlans**.  We are going to use this CR now to create the VLAN definitions and Self-IPs for TMM to use. We are using the 192.168.10.0/24 for the external network and 192.168.20.0/24 for the internal network.

Now we can create the internal vlan configuration file.  If we had more than one DPU in our cluster we add IP addresses for each DPU available.  You are also adding the VLAN tag here too, using VLAN 0 indicates that this will be an untagged interface.

```bash
~/bnk-install
cat << EOF > f5-spk-vlan-internal.yaml
apiVersion: "k8s.f5net.com/v1"
kind: F5SPKVlan
metadata:
  name: internal
spec:
  name: internal
  interfaces:
    - "1.2"
  tag: 0
  selfip_v4s:
    - 192.168.20.201
  prefixlen_v4: 24
  selfip_v6s:
    - 2001::192:168:20:201
  prefixlen_v6: 112
  auto_lasthop: "AUTO_LASTHOP_ENABLED"
  internal: true
EOF
kubectl create -f f5-spk-vlan-internal.yaml
```

Next we can create the external VLAN, this one will use a VLAN of from 1201 to 1205, if you have titan1 use vlan 1201, if you have titan2 use vlan 1202 and so on.

```bash
~/bnk-install
cat << EOF > f5-spk-vlan-external.yaml
apiVersion: "k8s.f5net.com/v1"
kind: F5SPKVlan
metadata:
  name: external
spec:
  name:  external
  interfaces:
    - "1.1"
  tag: 120X
  selfip_v4s:
    - 192.168.10.201
  prefixlen_v4: 24
  selfip_v6s:
    - 2001::192:168:10:201
  prefixlen_v6: 112
  auto_lasthop: "AUTO_LASTHOP_ENABLED"
EOF
vi f5-spk-vlan-external.yaml
```

Now apply the vlan

```bash
kubectl create -f f5-spk-vlan-external.yaml
```

Now you can check for your VLANS in the TMM and in the kubernetes cluster.  They should show a **READY** status of **True**.

```bash
kubectl get f5-spk-vlans.k8s.f5net.com
```

Next check the TMM to see if they are listed when checking of interfaces.

```bash
kubectl exec -it ds/f5-tmm -c debug -- ip -br a s | grep "internal\|external"
```

If you don't see the VLANs review your vlan manifest files and interfaces.

## Patching Calico support traffic source from the internal network.

Next we want to patch our calico instance to support the internal interface 192.168.20.201.

```bash
kubectl patch felixconfiguration default --type='merge' -p='{"spec": {"externalNodesList": ["192.168.20.201"]}}'
```

( Next: [Use case 4 Demo](../../use-case4/demo/README.md))
( Previous: [Use case 3 Demo](../demo/README.md))
___
End of Lab
___
