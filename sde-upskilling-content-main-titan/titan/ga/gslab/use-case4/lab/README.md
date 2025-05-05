# Ingress with the F5 Gateway - Interactive lab

In this lab we are looking at Ingress using the F5 Gateway and implementation of the Kubernetes Gateway API that works with the tmm.

This lab will setup Ingress to an NGINX app deployed to the Kubernetes cluster.

## Client validation

The client at this point should be able to ping the external self-ip of the TMM. If this is not the case make sure the VLAN configured for the external VLAN on the TMM matches the VLAN assigned to your client.

We are using a flat external network.  Your client should have an IP address in the same range as the TMM external self IP which in the sample was set to **192.168.10.201**.

Login to your client and confirm that you can ping the self-ip of the external VLAN on the tmm.

```bash
ping -c 2 192.168.10.201
```

If this fails make sure your client and the external tmm are using the same VLAN ID.  Make sure you have an external interface defined on the f5-tmm.

```bash
kubectl exec -it daemonsets/f5-tmm -c debug -- ip --br a s | grep -i external
```

If the external vlan is missing check the logs in the BNK ingress for clues, search for the vlan name or IP address to start your review.

```bash
kubectl logs deployments/f5-cne-controller --all-containers | less
```

## Create your deployment and service

Return to your host node.

First we can make a folder for the ingress objects.

```bash
cd ~/bnk-install
mkdir -p ~/bnk-install/ingress
```

We are going to deploy our application and service into the **red** namespace which we will create now unless that is already done.

```bash
cd ~/bnk-install/ingress
cat << EOF > namespace-red.yaml
apiVersion: v1
kind: Namespace
metadata:
  name: red
EOF
kubectl create -f namespace-red.yaml
```

Now we can create the nginx deployment in the red namespace along with the supporting service. TMM will use the service to find the valid endpoints and then route traffic directly to a POD.

```bash
cd ~/bnk-install/ingress
cat << EOF > nginx-deployment.yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: nginx-deployment
  namespace: red
  labels:
    app: nginx-tcp
spec:
  replicas: 1
  selector:
    matchLabels:
      app: nginx-tcp
  template:
    metadata:
      labels:
        app: nginx-tcp
    spec:
      containers:
      - name: nginx-tcp
        image: nginx:latest
        ports:
        - containerPort: 80
        imagePullPolicy: IfNotPresent
EOF
```

Now deploy and check on the POD.

```bash
kubectl create -f nginx-deployment.yaml
kubectl get pods -n red
```

Now we can create the service for this deployment.  Titan will use the service to find the endpoints (POD) IP addresses and then route traffic directly to the POD.

```bash
cd ~/bnk-install/ingress
cat << EOF > nginx-service.yaml
apiVersion: v1
kind: Service
metadata:
  name: nginx-app-svc
  namespace: red
spec:
  ports:
  - port: 80
    targetPort: 80
  selector:
    app: nginx-tcp
EOF
```

Now deploy and check on the Service.

```bash
kubectl create -f nginx-service.yaml
kubectl get all -n red
```

## F5 Gateway Ingress Configuration

The Titan solution uses an F5 implementation of the Kubernetes Gateway API for ingress.  This is a newer Kubernetes standard that provides better consistency, improved extendability and RBAC controls.  This is a replacement for the traditional Ingress solution which is not deprecated but does have less development emphasis going forward.  F5 has support for the [TCPRoute and UDPRoute](https://gateway-api.sigs.k8s.io/concepts/api-overview/?h=tcp#tcproute-and-udproute).  HTTPRoute is very close or has just been added to the supported Routes.

We will create a Gateway class, Gateway and a TCPRoute.

First we will start with the Gateway Class, of type F5 BIG-IP Kubernetes Gateway.  This is a cluster wide object and is not namespace scoped.  Once installed it does not need to be recreated again for later Ingress needs.  This is something that could be managed by the [Infrastructure Provider](https://gateway-api.sigs.k8s.io/concepts/api-overview/?h=tcp#roles-and-personas) role.  This role could for example also install another type or implementation of the Kubernetes Gateway API such as the NGINX Gateway Fabric.

```bash
cd ~/bnk-install/ingress
cat << EOF > red-gatewayclass.yaml
apiVersion: gateway.networking.k8s.io/v1
kind: GatewayClass
metadata:
  name: f5-gateway-class
spec:
  controllerName: "f5.com/default-f5-cne-controller"
  description: "F5 BIG-IP Kubernetes Gateway"
EOF
kubectl create -f red-gatewayclass.yaml
```

The Gateway is essentially the IP address we want to use.  This is very similar to creating a VIP for the classic BIG-IP administrator, in the next step we will define the PORT for our VIP.

Now we can also allow the IP PAM service to manage a pool of IP addresses if we want also.  In the following example we are just using the single IP address.

```bash
cd ~/bnk-install/ingress
cat << EOF > red-gateway.yaml
apiVersion: gateway.networking.k8s.io/v1
kind: Gateway
metadata:
  name: my-l4route-tcp-gateway
  namespace: red
spec:
  addresses:
  - type: "IPAddress"
    value: 192.168.10.100
  gatewayClassName: f5-gateway-class
  listeners:
  - name: nginx
    protocol: TCP
    port: 80
    allowedRoutes:
      kinds:
      - kind: L4Route
        group: gateway.k8s.f5net.com
EOF
kubectl create -f red-gateway.yaml
```

Now we will create the TCPRoute object which F5 calls the L4Route.  This object references the Gateway.

```bash
cd ~/bnk-install/ingress
cat << EOF > red-l4route.yaml
apiVersion: gateway.k8s.f5net.com/v1
kind: L4Route
metadata:
  name: l4-tcp-app
  namespace: red
spec:
  protocol: TCP
  parentRefs:
  - name: my-l4route-tcp-gateway
    sectionName: nginx
  rules:
  - backendRefs:
    - name: nginx-app-svc
      namespace: red
      port: 80
EOF
kubectl create -f red-l4route.yaml
```

## Routing Annotation for ingress

Now we want to add an annotation to the titan node for the ovs to use that will define the ip forwarding address as the internal interface on the titan node. Be sure to replace titanX with your host name.

We are going to use the internal virtual function ip as the ingress default gateway for TMM.  Remember this is linked to the pf1vf0 interface on the DPU.

```bash
ip a s enp181s0f1v0
```

Now we note that on our host node.

```bash
kubectl annotate node $HOSTNAME 'k8s.ovn.org/node-primary-ifaddr={"ipv4":"192.168.20.52"}'
kubectl describe nodes $HOSTNAME | grep -B2 k8s
```

Now you should be able to test connectivity to your new nginx web server from your client.

Go ahead and log into the client using **npi** / **4uADCmstr**. Be sure to update the **X** to your
group number. So if you are in room 1, it is 1; if you are in room 2, it is 2; and so forth.

```bash
ssh npi@titanX-client.npi.f5net.com
```

Then try to check using `curl`.

```bash
curl http://192.168.10.100
```

## Troubleshooting

If the connection failed make sure you can ping the self-ip for the external VLAN on the TMM which might be 192.168.10.201.  Next see if you can ping and curl the NGINX web server from the TMM debug POD.

```bash
kubectl exec -it daemonsets/f5-tmm -c debug -- bash
ping <NGINX POD IP>
ping <External Client IP>
```

Next you could start tcpdump and monitor for port 80 or maybe a host IP address.

```bash
kubectl exec -it daemonsets/f5-tmm -c debug -- bash
tcpdump -envi 0.0 port 80
```

Do you notice something wrong with the data path when looking at tcpdump output?

To get the IP address of the application, run `kubectl get pods -owide` and look at the IP column.

<details>
  <summary>Click here for a hint!</summary>

Looks like traffic is coming into **f5-tmm** from the external interface but leaving it on
**eth0**!!!! BAD! Why?

There was a command from above where set the internal gateway, do you see a typo?

Take a look at the [Annotate Internal-facing interfaces](https://clouddocs.f5.com/bigip-next-for-kubernetes/2.0.0-GA/bnk-configure-network.html?highlight=f5spkvlan#annotate-internal-facing-interfaces)
page.

</details>

<details>
  <summary>Click here for the answer</summary>

The annotate address we provided is incorrect. It is missing the netmask portion of the IP.

Go ahead and `kubectl edit node $HOSTNAME` then update that value so that it has `/24` which is the
netmask of the internal network.

When that is done, you will need to restart the application pod for the proper routes to pick up.
Easy way to do this is to `kubectl -n red delete pod nginx-<tab><tab>` and let the *Deployment*
take care of the restarting.

Once that is done, run your `curl` command on the client while `tcpdump` is running.

```bash
    192.168.20.201.60782 > 10.244.241.177.80: Flags [F.], cksum 0xd23d (incorrect -> 0x6bed), seq 79, ack 854, win 501, options [nop,nop,TS val 1672830805 ecr 677345258], length 0 out slot1/tmm0 lis=red-my-l4route-tcp-gateway-192.168.10.100-nginx-vs port=1.2 trunk=
21:46:45.515006 ba:6b:d1:e0:e5:26 > 0e:f5:f5:00:01:01, ethertype 802.1Q (0x8100), length 149: vlan 4094, p 0, ethertype IPv4 (0x0800), (tos 0x0, ttl 63, id 33850, offset 0, flags [DF], proto TCP (6), length 52)
    10.244.241.177.80 > 192.168.20.201.60782: Flags [F.], cksum 0x6be9 (correct), seq 854, ack 80, win 502, options [nop,nop,TS val 677345260 ecr 1672830805], length 0 in slot1/tmm0 lis=red-my-l4route-tcp-gateway-192.168.10.100-nginx-vs port=1.2 trunk=
21:46:45.515044 0e:f5:f5:00:00:01 > 00:50:56:ba:a1:49, ethertype 802.1Q (0x8100), length 149: vlan 1206, p 0, ethertype IPv4 (0x0800), (tos 0x0, ttl 62, id 33850, offset 0, flags [DF], proto TCP (6), length 52)
```

</details>

( Next: [Use case5 Lab ](../../use-case5/lab/README.md))
( Previous: [Use case3 Lab ](../../use-case3/lab/README.md))
___
End of Lab
___
