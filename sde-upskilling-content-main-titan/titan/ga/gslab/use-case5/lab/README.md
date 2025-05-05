# Egress with the F5 Gateway - Interactive lab

In this section we are working on configuring Egress to a from a pod deployed to the cluster. The pod will request a simple web page from a server running outside the cluster.  The CSRC pod will monitor the namespace, any time a new pod is created or an existing pod is removed the CSRC pod will update the IP rules on the worker node.

![Egress overview](../images/egress.png)

## A little VXLAN background

Why VXLAN?  VLANs are limited to 4096 networks.  Need more networks, well then you need VXLAN. VXLAN supports up to 16 million networks. VLANS lack load balancing, if more than one valid link to the root exists load balancing cannot happen between the links and so you need VXLAN again.

VXLANS use layer 3 devices and protocols for the underlay.  These layer 3 protocols like OSPF and BGP can route traffic but the VXLAN tunnel is still layer 2.

### Prep

First we can make a folder for the ingress objects.

```bash
mkdir -p ~/bnk-install/egress
cd ~/bnk-install/egress
```

### External web server

Each environment should have a client already configured.  This is client is something you have likely used in Lab4 and during other stages of the training sessions.  This client also have a local webserver installed.  We will be routing traffic from a POD in the red namespace to this client.  This test our egress traffic and provide a simple service that can respond to our requests.

Login to your client and confirm the NGINX web server is running. We will test it via the localhost address and external address.  If it fails to respond quickly check it is running.  If it is not running start it and if it is missing then we can install the NGINX web server now.

```bash
ssh npi@titanX-client.npi.f5net.com
```

Test the web server.

```bash
curl http://localhost
curl http://$HOSTNAME
```

Check the status and start the server if necessary.

```bash
systemctl status nginx
sudo systemctl start nginx
```

>Note: Only run these commands if you need to install the NGINX web server.

```bash
sudo apt install nginx -y
sudo systemctl enable nginx --now
curl localhost
```

## Egress Prerequisites

The VXLAN rules for Titan are managed by the CSRC POD.  However, generally networkd will manage the IP rules on a host.  CSRC has been configured to work with this service but in early testing there have been some conflicts.  If you find that some of the expected VXLAN rules on a worker node are missing you might try to restart the CSRC pod on that node to refresh or clean up the existing IP rules.

Check the existing IP rules now. We expect to see rules for the main and default tables but nothing custom yet. We can check the existing vxlan route table.

```bash
ip rule show
cat /etc/iproute2/rt_tables
ip route show table local
ip route show table main
```

![IP Rule show](../images/ip-rule-show.png)

## VXLAN setup

On the titan host we want to create vxlan object for our POD.  This object will exist in the red namespace.  Our goal is to create a VXLan tunnel to the TMM from the red namespace.  This will enable the TMM pod to determine ingress traffic based on the namespace and then forward that traffic outbound using a configured SNAT address.  The traffic will egress the red POD and ingress the TMM POD.

Now we will create the SNAT pool for our TMM.  The SNAT addresses are unique per TMM. They are picked based on the closest IP address to the nexthop (gateway or direct network) for intended destination.

```bash
cd ~/bnk-install/egress
cat << EOF > red-bnk-snatpool.yaml
apiVersion: "k8s.f5net.com/v1"
kind: F5SPKSnatpool
metadata:
  name: "red-snat"
spec:
  name: "red-snat"
  addressList:
    - - 192.168.10.53
      - 2001::192:168:10:53
EOF
```

Now we can deploy the snatpool and check the status.

```bash
kubectl create -f red-bnk-snatpool.yaml
kubectl get f5-spk-snatpools.k8s.f5net.com
```

Now we can create the Egress. The Egress rule is based on the assumption that the POD will only have one interface and the name will be eth0.  Traffic leaving this interface should be routed by the host VXLAN tunnel to the TMM hosted VTEP or Virtual Tunnel EndPoint which should be called red.  This is the interface we setup on the TMN previously in this lab.

```bash
cd ~/bnk-install/egress
cat << EOF > red-bnk-egress.yaml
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
#      ipv4Subnet: 198.18.64.0
#      ipv4PrefixLen: 18
EOF
```

Now we can create the object, check the status and see if the CSRC pod on the titan node has taken notice. The F5 CSRC pod in the f5-utils should act on this object and create a rule for our existing POD in the red namespace that is unique for the existing POD.

```bash
kubectl create -f red-bnk-egress.yaml
kubectl get f5-spk-egress
```

The service you'd look at to troubleshoot routing from the above can be seen below.

```bash
kubectl -n f5-utils logs daemonsets/f5-spk-csrc
```

Now we can test egress from our POD.

```bash
kubectl -n red exec -it deployments/nginx-deployment -- bash
curl http://192.168.10.221 # IP from client
```

If this fails... check the logs in csrc, run a packet capture on the TMM see if the traffic is making it to the TMM from the POD.  Check to make sure you have a VXLAN rule for the NGINX pod.

Check the IP rules, there should be one for each pod in your deployment.

```bash
ip rule show
```

Check the ip rules and make sure there is one for your external network too, in this lab that should be 192.168.0.0/16. If there are issues with any of the rule delete the csrc pod and it should redeploy and apply all the expected VXLAN rules.  The rollout restart will create a new csrc pod and delete the old one.

```bash
kubectl -n f5-utils rollout restart daemonset f5-spk-csrc
```

Next check to see if you have the local red VXLAN endpoint defined on your host.  In this lab that IP address is 198.18.100.1.

```bash
ip -br a s | grep red
```

If you find an issue and fix it in one of the configuration file and things are still not working then remove all three object and recreate them again.  Check the tmm log for clues.

( Next: [Use case6 Lab ](../../use-case6/lab/README.md))  
( Previous: [Use case4 Lab ](../../use-case4/lab/README.md))  

___
End of Lab
___
