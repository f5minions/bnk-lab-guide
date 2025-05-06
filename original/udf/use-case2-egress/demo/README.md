# Titan Egress Demo

## Table of Contents
 
- [Introduction](#introduction)
- [1. BNK Base Lab Config](#1-bnk-base-lab-config)
- [2. Demo Steps](#2-demo-steps)
  - [2.1 Create SNAT Pool](#21-create-snatpool)
  - [2.2 Deploy Egress](#22-deploy-egress)
  - [2.3 Deploy Application to Red Namespace](#23-deploy-application-to-the-red-namespace)
  - [2.4 Test Egress From the Red Application Container](#24-test-egress-from-the-red-application-container)
- [Appendix](#appenix)
  - [File Reference](#appendix-a-file-reference)
  - [Navigation Links](#site-navigation)
    - [Next: Use-case2-Egress Lab](../lab/README.md)
    - [Back to the Start: Egress Introduction/Overview](../README.md)

BNK in CloudDocs(*Recommended*): [BNK on Nvidia BlueField-3 DPU Documentation](https://clouddocs.f5.com/bigip-next-for-kubernetes/2.0.0-GA/)  
    - **Great docs!** CloudDocs is the best place to get official details about the Titan flavor of BNK.

---

## Introduction
In this demo, we will demonstrate an F5SPKEgress configuration that will allow a host inside the
Kubernetes cluster to initiate connections to hosts outside of the cluster with VXLAN.


![Titan Egress High-Level](../../images/uc2/egress_from_red_namespace_demo_overview.png)


This egress service is achieved by setting up a VXLAN tunnel between the Kubernetes worker node on which the application is running and the DPU node on which TMM is running. When a host internal to the Kubernetes cluster initiates a connection with a destination outside of the cluster, routing rules are configured by the f5-spk-csrc pod on the worker node, that routes traffic to the TMM self-ip on the DPU node. The TCP packet destined for a host outside the cluster is encapsulated in a UDP packet and sent via the VXLAN tunnel to the DPU node. The worker node unwraps the UDP packet to get the TCP packet within and processes the TCP packet.

![itan Egress UDP VxLAN packet"](../../images/uc2/VXLAN-demo-UDF-packet.png)

## Flow of an Egress packet through TMM


![VXLAN view from TMM](../../images/uc2/egress-DEMO-Egress VXLAN view tmm.png)

Here is an example of the first two parts of a TCP Three-way handshake traversing TMM via the VXLAN tunnel. Notice the TCP SYN packet that originated from a host inside the cluster is encapsulated in a UDP packet by the worker node. The UDP packet is sent to the TMM self-IP 10.1.20.201. TMM strips off the outer UDP and sends the TCP packet contained within to its destination address. Then, we see the reverse as the external web server responds with a SYN, ACK. The TCP packet arrives at the external interface of TMM. TMM encapsulates the TCP SYN/ACK into the payload of a UDP packet and sends the UDP packet to the ens7 interface of the worker node. The worker node unwraps the UDP-encapsulated TCP packet and processes it. 

  

### 1. BNK base lab config
Note: If you completed previous labs, run the cleanup script below:  

```bash
bash /home/ubuntu/udf/uc-files/snippets/big-clean.sh
```

The following BNK components need to be in place to support the egress demo:  

1. [**NetworkAttachmentDefinition:**](https://clouddocs.f5.com/bigip-next-for-kubernetes/2.0.0-GA/sriov-plugin.html?highlight=multus#multus-network-attachment-definition): Attach external and internal networks to pods.  
2. [**BNKGatewayClass:**](https://clouddocs.f5.com/bigip-next-for-kubernetes/2.0.0-GA/bnk-gatewayclass-parameters.html) Deploys BNK.  
4. [**SPKVlan:**](https://clouddocs.f5.com/bigip-next-for-kubernetes/2.0.0-GA/spk-vlan-crd.html) Configures the Traffic Management Microkernel (TMM) network interface settings: VLAN tags, Self IP, MTU, bonding, and packet hashing algorithms.
#### Run the following on Super Jumphost to prepare for the egress configuration:

```bash
bash /home/ubuntu/udf/uc-files/uc2-egress/demo/prep/pre-setup.sh
```

Confirm the **external** and **internal** vlans exist on **f5-tmm**.

On Super Jumphost:

```  
kubectl exec daemonsets/f5-tmm -c debug -- ip -br a
```   


<details markdown=1>
<summary>Example: Showing vlan added interfaces on TMM</summary>  

```bash
ubuntu@superjump:~$ kubectl exec daemonsets/f5-tmm -c debug -- ip -br a
. . .
external         UNKNOWN        192.168.10.201/24 2001::192:168:10:201/112 fe80::9007:bcff:fe11:d5b6/64 fe80::aca5:b1ff:fe68:8d15/64 
internal         UNKNOWN        10.1.20.201/24 2001::10:1:20:201/112 fe80::5c4a:9aff:feb1:88da/64 fe80::2410:3dff:fe1b:2068/64 
```

</details>


**NOTE:** If the VLANs do not exist, check logs from the **f5-cne-controller** deployment. It is likely because of a license issue. You will need to get a new one, so contact SDE for
help.

Remember when we noticed the **f5-spk-csrc** DaemonSet was missing? The CSRC pods (known as the
**pseudoCNI**) are responsible for creating the proper VXLAN routes on the node of our NGINX deployment
in this use case. Create a **CSRC** CR, which then will deploy the **f5-spk-csrc** Daemonset as the
workaround for this bug.

```bash
kubectl create -f /home/ubuntu/udf/uc-files/uc2-egress/demo/csrc.yaml
```

#### Main egress lab configuration Objects


1. [**Application**](../../uc-files/uc2-egress/demo/red-app.yaml): Nginx pod in the red namespace acts as a client to test outbound connectivity from within the cluster.
1. [**F5SPKSnatpool**](https://clouddocs.f5.com/bigip-next-for-kubernetes/2.0.0-GA/spk-snatpool-crd.html): Pool of SNAT IPs for translating source IPs of outgoing traffic.
1. [**F5SPKEgress**](https://clouddocs.f5.com/bigip-next-for-kubernetes/2.0.0-GA/spk-egress-crd.html?highlight=f5spkegress#vxlan-with-f5spkegress-cr): Configuration for VXLAN and enabling outbound traffic routing through the VXLAN tunnel and f5-tmm pod.
1. **Test**: Use `curl` from the Nginx pod to verify traffic flow through the VXLAN tunnel and SNAT a host `10.1.10.8:80` outside of the cluster.

---
&nbsp;
&nbsp; 



### 2. Demo Steps
Note: YAML files for this are located on Super Jumphost at `/home/ubuntu/udf/uc-files/uc2-egress/demo/`


### 2.1 Create snatpool
Here, we will create a snatpool referenced by the **F5SPKEgress** object created in the
next step. We only listed one for IPv4 and IPv6 because we only have one **f5-tmm** pod in the
cluster. If we had multiple DPU nodes running **f5-tmm** pods, we would need at least one, or more
SNAT addresses for each **f5-tmm** pod.

**ACTION:**
```bash
kubectl create -f ~/udf/uc-files/uc2-egress/demo/snatpool.yaml
```


<details markdown=1>
<summary>Expand: The contents of `snatpool.yaml`:</summary>  

```yaml
---
apiVersion: "k8s.f5net.com/v1"
kind: F5SPKSnatpool
metadata:
  name: "red-snat"
spec:
  name: "red-snat"
  addressList:
    - - 192.168.10.221
      - 2001::192:168:10:221
```

</details>  

<details markdown=1>
<summary>Expand: Details of the `spec` section from the **F5SPKSnatpool** definition:</summary>  

| **Field**        | **Description**                                                                                       | **Example Value**           |
|-------------------|-------------------------------------------------------------------------------------------------------|-----------------------------|
| `name`           | Defines the name of the SNAT pool within the F5 BIG-IP system.                                        | `red-snat`                  |
| `addressList`    | Lists the SNAT pool addresses (IP addresses) that can be used.                                        |                             |
| `- IPv4 Address` | Specifies an IPv4 address as part of the SNAT pool.                                                   | `192.168.10.221`               |
| `- IPv6 Address` | Specifies an IPv6 address as part of the SNAT pool.                                                   | `2001::192:168:10:221`         |

</details>

**NOTE:** Make note we just changed our **external** subnet. We will reference this again later.


### 2.2 Deploy Egress
Now we will create an [F5SPKEgress](https://clouddocs.f5.com/bigip-next-for-kubernetes/2.0.0-GA/spk-egress-crd.html). 
The F5SPKEgress Custom Resource (CR) enables egress connectivity for internal Pods requiring access
to external networks. The VXLAN information is also configured in this CR. The F5SPKEgress
definition will use Source Network Address Translation (SNAT) referencing the pool, named
`red-snat`, which was configured in the previous step.

**ACTION:**
Use the `egress.yaml` file to create the **F5SPKEgress** object:
```
kubectl create -f ~/udf/uc-files/uc2-egress/demo/egress.yaml
```


<details>
<summary>Expand: The contents of `egress.yaml`:</summary>    

```yaml
---
apiVersion: k8s.f5net.com/v3
kind: F5SPKEgress
metadata:
  name: red-egress
spec:
  dualStackEnabled: true
  snatType: SRC_TRANS_SNATPOOL
  egressSnatpool: red-snat
  pseudoCNIConfig:
    namespaces:
      - red
    # Routing default pod interface eth0.
    # Assumes pod does not have additional interfaces configured.
    appPodInterface: eth0
    vxlan:
      create: true
      tmmInterfaceName: "internal"
      key: 100

```
</details>


<details markdown=1>
<summary>Expand: Details of the **spec** section in the egerss.yaml:</summary>  


| **Field**             | **Description**                                                                                     | **Example Value**       |
|------------------------|-----------------------------------------------------------------------------------------------------|-------------------------|
| `dualStackEnabled`     | Indicates whether dual-stack networking (support for both IPv4 and IPv6) is enabled.                | `true`                 |
| `snatType`             | Specifies the SNAT type being used.                                                                | `SRC_TRANS_SNATPOOL`   |
| `egressSnatpool`       | Name of the SNAT pool used for egress traffic.                                                     | `red-snat`             |
| `pseudoCNIConfig`      | Configuration for pseudo-CNI (Container Network Interface).                                         | N/A                    |
| `pseudoCNIConfig.namespaces` | List of namespaces part of this configuration.                                       | `red`                  |
| `pseudoCNIConfig.appPodInterface` | The default pod interface used for routing (assumed to be eth0 unless additional interfaces exist). | `eth0`                 |
| `pseudoCNIConfig.vxlan.create`     | Determines if a VXLAN tunnel be created.                                                 | `true`                  |
| `pseudoCNIConfig.vxlan.tmmInterfaceName`     | Specifies the TMM VLAN interface on which the VXLAN is to be created.          | `internal`              |
| `pseudoCNIConfig.vxlan.key`     | Specifies the Virtual Network Identifier (VNI) to be used for the VXLAN tunnel.             | `100`                   |

</details>

#### **Functionality and Usage:**
This definition is designed to:
1. Enable egress traffic.  
2. Facilitate communication between Kubernetes worker and DPU nodes using an overlay network decided by BNK if not defined.  
3. Associate specific tmm interface (`internal`) with the VXLAN configuration.  
4. Provide overlay connectivity for both IPv4 and IPv6 via self-IPs and peer endpoints.  
5. Maintain segmentation consistency with VNI `100`.


Example of a VXLAN UDP packet encapsulating a TCP packet with an HTTP request in it:

![Titan Egress UDP VxLAN packet](../../images/uc2/VXLAN-demo-UDF-packet.png)

<details markdown=1>
<summary>Expand: TMM network config before vxlan is configured</summary>  

```bash
ubuntu@superjump:~$ kubectl exec daemonsets/f5-tmm -c debug -- ip -br a
lo               UNKNOWN        127.0.0.1/8 ::1/128 
xeth0@if14       UP             
net1@if3         UP             
net2@if4         UP             
tmm              UP             169.254.0.253/24 fc00:f5::1/64 fe80::201:23ff:fe45:6700/64 fe80::298:76ff:fe54:3210/64 
eth0             UNKNOWN        10.233.92.147/32 fe80::24e3:ddff:fe3c:af3/64 fe80::3c6d:94ff:fe56:3d15/64 
external         UNKNOWN        192.168.10.201/24 2001::10:1:10:201/112 fe80::6096:d2ff:fe6b:4683/64 fe80::e429:3eff:fef4:6ca9/64 
internal         UNKNOWN        10.1.20.201/24 2001::10:1:20:201/112 fe80::a08d:12ff:fea5:f9b/64 fe80::54ce:fcff:fe03:2067/64 
```  
</details>  

<details markdown=1>
<summary>Expand: TMM network config after vxlan is configured </summary>

```bash
ubuntu@superjump:~$ kubectl exec daemonsets/f5-tmm -c debug -- ip -br a
lo               UNKNOWN        127.0.0.1/8 ::1/128 
xeth0@if14       UP             
net1@if3         UP             
net2@if4         UP             
tmm              UP             169.254.0.253/24 fc00:f5::1/64 fe80::201:23ff:fe45:6700/64 fe80::298:76ff:fe54:3210/64 
eth0             UNKNOWN        10.233.92.147/32 fe80::24e3:ddff:fe3c:af3/64 fe80::3c6d:94ff:fe56:3d15/64 
external         UNKNOWN        192.168.10.201/24 2001::10:1:10:201/112 fe80::6096:d2ff:fe6b:4683/64 fe80::e429:3eff:fef4:6ca9/64 
internal         UNKNOWN        10.1.20.201/24 2001::10:1:20:201/112 fe80::a08d:12ff:fea5:f9b/64 fe80::54ce:fcff:fe03:2067/64 
vxlan100         UNKNOWN        10.0.0.1/17 fd00::1/113 fe80::2cf5:aff:fe00:1/64 fe80::8c51:1cff:fe25:1d2/64 
```
</details>


<details markdown=1>
<summary>Expand: The k8s-worker2 node network before vxlan is configured</summary>   

```bash
root@k8s-worker2:/etc/netplan# ip -br a
lo               UNKNOWN        127.0.0.1/8 ::1/128 
ens5             UP             10.1.1.7/24 metric 100 fe80::5054:ff:fedb:1e4d/64 
ens6             UP             10.1.10.7/24 fe80::5054:ff:fe8e:ad45/64 
ens7             UP             10.1.20.7/24 fe80::5054:ff:fe97:eb0b/64 
ens8             DOWN           
nodelocaldns     DOWN           169.254.25.10/32 
vxlan.calico     UNKNOWN        10.233.118.128/32 fe80::6480:85ff:fedf:2b56/64 
calicb858d127a9@if2 UP             fe80::ecee:eeff:feee:eeee/64 
calibdb4810a695@if2 UP             fe80::ecee:eeff:feee:eeee/64 
cali70b814fc8a5@if2 UP             fe80::ecee:eeff:feee:eeee/64 
cali54339c87f7f@if2 UP             fe80::ecee:eeff:feee:eeee/64 
cali46d059639c1@if2 UP             fe80::ecee:eeff:feee:eeee/64 
calibb3aa23c18f@if2 UP             fe80::ecee:eeff:feee:eeee/64 
cali0753d262ba0@if2 UP             fe80::ecee:eeff:feee:eeee/64 
cali4c838afb5a5@if2 UP             fe80::ecee:eeff:feee:eeee/64 
cali172f88fd0be@if2 UP             fe80::ecee:eeff:feee:eeee/64 
calib0d5d063ef0@if2 UP             fe80::ecee:eeff:feee:eeee/64 
cali23b09b96817@if2 UP             fe80::ecee:eeff:feee:eeee/64 
```  

</details>

<details markdown=1>
<summary>Expand: The k8s-worker2 node network after vxlan</summary>

```bash
root@k8s-worker2:/etc/netplan# ip -br a
lo               UNKNOWN        127.0.0.1/8 ::1/128 
ens5             UP             10.1.1.7/24 metric 100 fe80::5054:ff:fedb:1e4d/64 
ens6             UP             10.1.10.7/24 fe80::5054:ff:fe8e:ad45/64 
ens7             UP             10.1.20.7/24 fe80::5054:ff:fe97:eb0b/64 
ens8             DOWN           
nodelocaldns     DOWN           169.254.25.10/32 
vxlan.calico     UNKNOWN        10.233.118.128/32 fe80::6480:85ff:fedf:2b56/64 
calicb858d127a9@if2 UP             fe80::ecee:eeff:feee:eeee/64 
calibdb4810a695@if2 UP             fe80::ecee:eeff:feee:eeee/64 
cali70b814fc8a5@if2 UP             fe80::ecee:eeff:feee:eeee/64 
cali54339c87f7f@if2 UP             fe80::ecee:eeff:feee:eeee/64 
cali46d059639c1@if2 UP             fe80::ecee:eeff:feee:eeee/64 
calibb3aa23c18f@if2 UP             fe80::ecee:eeff:feee:eeee/64 
cali0753d262ba0@if2 UP             fe80::ecee:eeff:feee:eeee/64 
cali4c838afb5a5@if2 UP             fe80::ecee:eeff:feee:eeee/64 
cali172f88fd0be@if2 UP             fe80::ecee:eeff:feee:eeee/64 
calib0d5d063ef0@if2 UP             fe80::ecee:eeff:feee:eeee/64 
cali23b09b96817@if2 UP             fe80::ecee:eeff:feee:eeee/64 
vxlan100         UNKNOWN        10.0.64.0/32 fd00::4000/128 fe80::2f5:aff:fe00:4000/64 
```

</details>


<details markdown=1>
<summary>Expand: TMM Virtual Servers after **F5SPKEgress** configured</summary>  

Now, there are two listeners. One for IPv4 and one for IPv6
```bash
ubuntu@superjump:$ kubectl exec daemonsets/f5-tmm -c debug -- tmctl -d blade virtual_server_stat -s name
/tmctl -d blade virtual_server_stat -s name
name                          
------------------------------
default-red-egress-egress-ipv4
default-red-egress-egress-ipv6
```

</details>

### 2.3 Deploy application to the `red` namespace
Now that we have egress configured, when we spin up the red application pod, new `ip rules` will be set on the application node (k8s-worker2) for each application pod in the red namespace to direct egress traffic to be handled by the tmm on the DPU node.

Let's have a look at the `ip rule` on the application worker node before we create the application:

On k8s-worker2:  

```  
ip rule show
```  



#### 2.3.1 Example: `ip rule show` before application   

```bash
root@k8s-worker2:/# ip rule show
0:      from all lookup local
32254:  from all to 10.233.64.0/18 lookup main
32254:  from all to 10.233.0.0/18 lookup main
32254:  from all to 10.1.0.0/16 lookup main
32254:  from 10.233.64.0/18 to 10.233.64.0/18 lookup main
32766:  from all lookup main
32767:  from all lookup default
```  
Let's take a look at the four `32254` rules. The rules defined here are ignored from being
processed by **f5-tmm**. Entries 1 and 2 entries are configured from **BNKGatewayClass** in
the `pseudoCNI` section via the `EXCLUDE_CIDR` environment variable. The fourth one is for the
default CNI network. So these are okay because we expect them here.

**IMPORTANT:** Notice the third `32254` entry which shows a large /16 network. The CSRC daemonset
tries to also exclude the mgmt node traffic from being processed by **f5-tmm**. It is unable to
find the netmask so it will always use `/16`. Our node mgmt network is `10.1.1.0/24`. And since it
can not find the netmask, it uses `10.1.0.0/16` as an entry. This became a problem if your
**external** SelfIP falls under the 10.1.0.0/16 entry. That was the case for us in this lab and
that is the reason why we had to use a completely different network.

#### 2.3.1 Deploy the Nginx app  
```bash
kubectl create -f ~/udf/uc-files/uc2-egress/demo/red-app.yaml
```

Let's now explore the new IP rules and rule table on k8s-worker2 **after** the application and
service is deployed:

```bash
root@k8s-worker2:/# ip rule show
0:      from all lookup local
32254:  from all to 10.233.64.0/18 lookup main
32254:  from all to 10.233.0.0/18 lookup main
32254:  from all to 10.1.0.0/16 lookup main
32254:  from 10.233.64.0/18 to 10.233.64.0/18 lookup main
32276:  from 10.233.118.129 lookup default_default-red-egress_vxlan100_ipv4_278
32766:  from all lookup main
32767:  from all lookup default
```

**Notice the new entry `32276:  from 10.233.118.154 lookup defaultredipv4276`.** 

We can look deeper into the new table:
```bash
root@k8s-worker2:/# cat /etc/iproute2/rt_tables
#
# reserved values
#
255     local
254     main
253     default
0       unspec
#
# local
#
#1      inr.ruhep
276	default_default-red-egress_vxlan100_ipv4_276
277	default_default-red-egress_vxlan100_ipv6_277

root@k8s-worker2:/# ip rule show table 276
32276:	from 10.233.118.129 lookup default_default-red-egress_vxlan100_ipv4_278

root@k8s-worker2:/# ip route show table from 10.233.118.129 lookup default_default-red-egress_vxlan100_ipv4_278 # Show route table of new rule
default via 10.0.0.1 dev vxlan100 metric 1234 
10.0.0.1 via 10.0.0.1 dev vxlan100
```

## 2.4 Test egress from the red application container


### Testing egress
Log in to the red application pod, nginx-tcp container:

On Super Jumphost:
```bash
kubectl -n red exec -it deployments/nginx-deployment -c nginx-tcp -- bash
```

Make an egress request to a server outside of the cluster in the **external** subnet (10.1.10.0/24)
```bash
curl 192.168.10.8
```



To look for this traffic, go into the f5-tmm debug container and run a `tcpdump` on the `0.0`
interface to see captures from all interfaces.

On Super Jumphost go into the **debug** container:
```bash
kubectl exec -it daemonsets/f5-tmm -c debug -- bash
```
<details markdown=1>
<summary>Example: vxlan100 interface showing</summary>  

```bash
ip -br a
lo               UNKNOWN        127.0.0.1/8 ::1/128 
xeth0@if14       UP             
net1@if3         UP             
net2@if4         UP             
tmm              UP             169.254.0.253/24 fc00:f5::1/64 fe80::201:23ff:fe45:6700/64 fe80::298:76ff:fe54:3210/64 
eth0             UNKNOWN        10.233.92.147/32 fe80::24e3:ddff:fe3c:af3/64 fe80::3c6d:94ff:fe56:3d15/64 
external         UNKNOWN        192.168.10.201/24 2001::10:1:10:201/112 fe80::6096:d2ff:fe6b:4683/64 fe80::e429:3eff:fef4:6ca9/64 
internal         UNKNOWN        10.1.20.201/24 2001::10:1:20:201/112 fe80::a08d:12ff:fea5:f9b/64 fe80::54ce:fcff:fe03:2067/64 
vxlan100         UNKNOWN        10.0.0.1/17 fd00::1/113 fe80::2cf5:aff:fe00:1/64 fe80::d8bd:7fff:fe64:12e2/64 
```

</details>

Now, let's start a capture to see all traffic on port 80.
```bash
tcpdump -s0 -ni 0.0 port 80
```
The above gives a lot of traffic. Here are three VLAN-only captures:
Here are captures on the three tmm VLANs that show traffic flowing through tmm:

Below show the `tcpdump` output on the **vxlan100** interface.
```bash
/tcpdump -s0 -qni vxlan100 port 80 
tcpdump: verbose output suppressed, use -v[v]... for full protocol decode
listening on red, link-type EN10MB (Ethernet), snapshot length 65535 bytes
22:58:27.997902 IP 10.0.64.1.43110 > 192.168.10.8.80: tcp 0 in slot1/tmm0 lis= port=10.1.20.7 trunk=
22:58:27.999936 IP 192.168.10.8.80 > 10.0.64.1.43110: tcp 0 out slot1/tmm0 lis=default-red-egress-egress-ipv4 port=10.1.20.7 trunk=
22:58:28.003067 IP 10.0.64.1.43110 > 192.168.10.8.80: tcp 0 in slot1/tmm0 lis=default-red-egress-egress-ipv4 port=10.1.20.7 trunk=
22:58:28.003108 IP 10.0.64.1.43110 > 192.168.10.8.80: tcp 76 in slot1/tmm0 lis=default-red-egress-egress-ipv4 port=10.1.20.7 trunk=
22:58:28.005193 IP 192.168.10.8.80 > 10.0.64.1.43110: tcp 0 out slot1/tmm0 lis=default-red-egress-egress-ipv4 port=10.1.20.7 trunk=
22:58:28.005234 IP 192.168.10.8.80 > 10.0.64.1.43110: tcp 252 out slot1/tmm0 lis=default-red-egress-egress-ipv4 port=10.1.20.7 trunk=
22:58:28.007316 IP 10.0.64.1.43110 > 192.168.10.8.80: tcp 0 in slot1/tmm0 lis=default-red-egress-egress-ipv4 port=10.1.20.7 trunk=
22:58:28.007359 IP 10.0.64.1.43110 > 192.168.10.8.80: tcp 0 in slot1/tmm0 lis=default-red-egress-egress-ipv4 port=10.1.20.7 trunk=
22:58:28.009375 IP 192.168.10.8.80 > 10.0.64.1.43110: tcp 0 out slot1/tmm0 lis=default-red-egress-egress-ipv4 port=10.1.20.7 trunk=
22:58:28.011540 IP 10.0.64.1.43110 > 192.168.10.8.80: tcp 0 in slot1/tmm0 lis=default-red-egress-egress-ipv4 port=10.1.20.7 trunk=
```


Below show the `tcpdump` output on the **internal** interface.

**Note:** Here, I removed the port 80 filters from the capture:
```bash
/tcpdump -s0 -qni internal
tcpdump: verbose output suppressed, use -v[v]... for full protocol decode
listening on internal, link-type EN10MB (Ethernet), snapshot length 65535 bytes
23:00:39.464667 IP 10.1.20.7.52746 > 10.1.20.201.4789: UDP, length 82 in slot1/tmm0 lis= port=1.2 trunk=
23:00:39.483503 ARP, Request who-has 10.1.20.7 tell 10.1.20.201, length 57
23:00:39.485608 ARP, Reply 10.1.20.7 is-at 52:54:00:97:eb:0b, length 57
23:00:39.485662 IP 10.1.20.201.6542 > 10.1.20.7.4789: UDP, length 82 out slot1/tmm0 lis=_wcard_tunnel_vxlan100 port=1.2 trunk=
23:00:39.487759 IP 10.1.20.7.52746 > 10.1.20.201.4789: UDP, length 74 in slot1/tmm0 lis=_wcard_tunnel_vxlan100 port=1.2 trunk=
23:00:39.487792 IP 10.1.20.7.52746 > 10.1.20.201.4789: UDP, length 150 in slot1/tmm0 lis=_wcard_tunnel_vxlan100 port=1.2 trunk=
23:00:39.489890 IP 10.1.20.201.6542 > 10.1.20.7.4789: UDP, length 74 out slot1/tmm0 lis=_wcard_tunnel_vxlan100 port=1.2 trunk=
23:00:39.489925 IP 10.1.20.201.6542 > 10.1.20.7.4789: UDP, length 326 out slot1/tmm0 lis=_wcard_tunnel_vxlan100 port=1.2 trunk=
23:00:39.492088 IP 10.1.20.7.52746 > 10.1.20.201.4789: UDP, length 74 in slot1/tmm0 lis=_wcard_tunnel_vxlan100 port=1.2 trunk=
23:00:39.492119 IP 10.1.20.7.52746 > 10.1.20.201.4789: UDP, length 74 in slot1/tmm0 lis=_wcard_tunnel_vxlan100 port=1.2 trunk=
23:00:39.494254 IP 10.1.20.201.6542 > 10.1.20.7.4789: UDP, length 74 out slot1/tmm0 lis=_wcard_tunnel_vxlan100 port=1.2 trunk=
23:00:39.496431 IP 10.1.20.7.52746 > 10.1.20.201.4789: UDP, length 74 in slot1/tmm0 lis=_wcard_tunnel_vxlan100 port=1.2 trunk=
```

Below show the `tcpdump` output on the **external** interface.
```bash
/tcpdump -s0 -qni external port 80
tcpdump: verbose output suppressed, use -v[v]... for full protocol decode
listening on external, link-type EN10MB (Ethernet), snapshot length 65535 bytes
23:02:31.000837 IP 192.168.10.221.25897 > 192.168.10.8.80: tcp 0 out slot1/tmm0 lis=default-red-egress-egress-ipv4 port=1.1 trunk=
23:02:31.002844 IP 192.168.10.8.80 > 192.168.10.221.25897: tcp 0 in slot1/tmm0 lis=default-red-egress-egress-ipv4 port=1.1 trunk=
23:02:31.005048 IP 192.168.10.221.25897 > 192.168.10.8.80: tcp 0 out slot1/tmm0 lis=default-red-egress-egress-ipv4 port=1.1 trunk=
23:02:31.005108 IP 192.168.10.221.25897 > 192.168.10.8.80: tcp 76 out slot1/tmm0 lis=default-red-egress-egress-ipv4 port=1.1 trunk=
23:02:31.007180 IP 192.168.10.8.80 > 192.168.10.221.25897: tcp 0 in slot1/tmm0 lis=default-red-egress-egress-ipv4 port=1.1 trunk=
23:02:31.007213 IP 192.168.10.8.80 > 192.168.10.221.25897: tcp 252 in slot1/tmm0 lis=default-red-egress-egress-ipv4 port=1.1 trunk=
23:02:31.009318 IP 192.168.10.221.25897 > 192.168.10.8.80: tcp 0 out slot1/tmm0 lis=default-red-egress-egress-ipv4 port=1.1 trunk=
23:02:31.009358 IP 192.168.10.221.25897 > 192.168.10.8.80: tcp 0 out slot1/tmm0 lis=default-red-egress-egress-ipv4 port=1.1 trunk=
23:02:31.011363 IP 192.168.10.8.80 > 192.168.10.221.25897: tcp 0 in slot1/tmm0 lis=default-red-egress-egress-ipv4 port=1.1 trunk=
23:02:31.013547 IP 192.168.10.221.25897 > 192.168.10.8.80: tcp 0 out slot1/tmm0 lis=default-red-egress-egress-ipv4 port=1.1 trunk=
```


In my app Nginx pod, I also have a [netshoot](https://github.com/nicolaka/netshoot) container with tools unavailable on the Nginx container in the pod.
To exec into the netshoot container of the pod specify it in the -c of the exec command:  

```bash
kubectl -n red exec -it deployments/nginx-deployment -c netshoot -- bash
```

Here is a traceroute showing the egress path:
```bash
nginx-deployment-797bf99b5c-ctmwr:~# traceroute -n 192.168.10.8
traceroute to 192.168.10.8 (192.168.10.8), 30 hops max, 46 byte packets
 1  10.1.1.7  0.007 ms  0.005 ms  0.005 ms
 2  10.0.0.1  4.599 ms  1.986 ms  1.941 ms
 3  192.168.10.8  18.913 ms  3.009 ms  2.752 ms
 ```

 - 10.1.1.7 is **ens5** on the k8s-worker2 node ip 
 - 10.0.0.1 is **vxlan100** interface on **f5-tmm** container
 - 192.168.10.8 is the web server outside of the cluster


#### End of Titan Egress Demo

### Cleanup

Now to cleanup this environment. Run the following commands to cleanup objects that were created.

```bash
kubectl delete -f /home/ubuntu/udf/uc-files/uc2-egress/demo/red-app.yaml
kubectl delete -f /home/ubuntu/udf/uc-files/uc2-egress/demo/egress.yaml
kubectl delete -f /home/ubuntu/udf/uc-files/uc2-egress/demo/snatpool.yaml
kubectl delete -f /home/ubuntu/udf/uc-files/uc2-egress/demo/prep/vlan.yaml
kubectl delete -f /home/ubuntu/udf/uc-files/uc2-egress/demo/prep/bnk-gatewayclass.yaml
kubectl wait pods -l app=f5-tmm --for=delete --timeout=2m # Wait for f5-tmm to become Ready
kubectl delete -f /home/ubuntu/udf/uc-files/uc2-egress/demo/prep/network-attachments.yaml
kubectl delete ns red
```

### Appenix:
#### Appendix A: File reference:
- [egress.yaml](../../uc-files/uc2-egress/demo/egress.yaml)
- [red-app.yaml](../../uc-files/uc2-egress/demo/red-app.yaml)
- [snatpool.yaml](../../uc-files/uc2-egress/demo/snatpool.yaml)
- [csrc.yaml](../../uc-files/uc2-egress/demo/csrc.yaml)


#### Site Navigation. 
Next: [Use-case2-lab](../lab/README.md)  
Previous: [Egress Overview](../README.md)  
Top Page: [BIG-IP NEXT for Kubernetes, V2.0.0 UDF Lab Introduction-Overview](../../README.md)  







