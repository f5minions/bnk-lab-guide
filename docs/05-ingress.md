# 5. Configure L4 Ingress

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

[![CTF challenge](images/ctf.png)](https://ctf.secure-demo.net)<br>
**Challenges in this section: Challenge 4, 5**

## 5.1 Ingress overview
We will deploy and apply a **Layer 4 Gateway** to the **red** namespace and expose it to external connections outside the K8s cluster.

We will configure a GatewayClass, Gateway, and L4Route to enable ingress from a client external to the cluster. A tmm listener will be automatically created to listen for connections on the `external` interface based on the Gateway and L4Route configuration.


## 5.2 Deploy app in red namespace
We will deploy an Nginx web application in the **red** namespace and a port 80 service to make it available within the cluster.
This is the app you will access from a client outside the cluster to test.

### 5.2.1 Create namespace "red" to be used by the application
On Jumphost:

```bash
kubectl create ns red
```


### 5.2.2 Instantiate the red application
Use the red-app.yaml to deploy the application into the red ns.

```bash
kubectl apply -f test-app.yaml -n red
kubectl apply -f red-app-conf.yaml
```

The **red app** Deployment creates pods with an nginx container providing a website.


| Client1 --> | Listener --> | tmm -->     | Pod IP in red NS |
|-------------|--------------|-------------|--------------------|
| 10.1.30.101   | 172.16.201.100:80  | 10.2.201.201 | 10.233.118.185     |

**Note:** Pod IP will vary, you can find yours by running `kubectl -n red get pods -o wide`.


<details markdown=1>
<summary>Expand: Example Application YAML definition</summary>

**Note: this configuration is a typical example, please refer to the files in ~/udf-cne/bnk-2.0.0-ga on the Jumphost or https://gitlab.com/etlawby/udf-cne/-/tree/main/bnk-2.0.0-ga for the configuration in use.**

```yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: nginx-deployment
  namespace: red
  labels:
    app: nginx
spec:
  replicas: 1
  selector:
    matchLabels:
      app: nginx
  template:
    metadata:
      labels:
        app: nginx
    spec:
      nodeSelector:
        kubernetes.io/hostname: node2
      containers:
      - name: nginx
        image: nginx:latest
        ports:
        - containerPort: 80
        imagePullPolicy: IfNotPresent
        volumeMounts:
        - name: html-config-volume
          mountPath: /usr/share/nginx/html/index.html
          subPath: index.html
      volumes:
      - name: html-config-volume
        configMap:
          name: red-app-config
---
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
    app: nginx
```

</details>

&nbsp;
&nbsp;

### 5.2.3 Create Gateway to listen for 172.16.201.100:80

Creating a Gateway and L4Route in the red namespace will trigger the creation of a Listener in the tmm configuration.

See TMM showing no Virtual Servers before the Gateway and L4Route are deployed:  
 
```bash
for pod in $(kubectl get pods -l app=f5-tmm -n f5-bnk -o jsonpath='{.items[*].metadata.name}'); do   echo "===== $pod =====";   kubectl exec $pod -n f5-bnk -c debug -- tmctl -d blade virtual_server_stat -s name; done
```

Deploy the External VLAN and the Gateway:
```bash
kubectl create -f red-vlan.yaml -n f5-bnk

kubectl apply -f red-app-gateway.yaml
```

<details markdown=1>
<summary>Expand: red-app-gateway.yaml</summary>

**Note: this configuration is a typical example, please refer to the files in ~/udf-cne/bnk-2.0.0-ga on the Jumphost or https://gitlab.com/etlawby/udf-cne/-/tree/main/bnk-2.0.0-ga for the configuration in use.**

```yaml
apiVersion: gateway.networking.k8s.io/v1
kind: GatewayClass
metadata:
  name: f5-gateway-class
  namespace: red
spec:
  controllerName: "f5.com/default-f5-cne-controller"
  description: "F5 BIG-IP Kubernetes Gateway"
---
apiVersion: gateway.networking.k8s.io/v1
kind: Gateway
metadata:
  name: my-l4route-tcp-gateway
  namespace: red
spec:
  addresses:
  - type: "IPAddress"
    value: 172.16.201.100
  gatewayClassName: f5-gateway-class
  listeners:
  - name: nginx
    protocol: TCP
    port: 80
    allowedRoutes:
      kinds:
      - kind: L4Route
        group: gateway.k8s.f5net.com
---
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
```

</details>

In this lab, we manually specify specify the external IP used by the Gateway. It is also possible to use the BNK IPAM functionality to perform this allocation dyanmically.

<details markdown=1>
<summary>Expand: Details about the Gateway/L4Route YAML definitions</summary>

#### Components in Gateway YAML

| **Resource**      | **Property**                | **Description**                                                                 |
|--------------------|-----------------------------|---------------------------------------------------------------------------------|
| **GatewayClass**   | `name`                     | `f5-gateway-class`: The name of the GatewayClass resource.                     |
|                    | `namespace`                | `red`: The namespace (optional; GatewayClass is cluster-wide).                 |
|                    | `controllerName`           | `f5.com/default-f5-cne-controller`: Specifies the controller for this GatewayClass.|
|                    | `description`              | "F5 BIG-IP Kubernetes Gateway": Clarifies its role or purpose.                 |
| **Gateway**        | `name`                     | `my-l4route-tcp-gateway`: Name of the Gateway instance.                        |
|                    | `namespace`                | `red`: The namespace for the Gateway.                                          |
|                    | `addresses`                | `172.16.201.100`: IP address used for the gateway traffic endpoint.               |
|                    | `gatewayClassName`         | `f5-gateway-class`: Links the Gateway to the specified GatewayClass.           |
|                    | `listeners`                | Listens on `TCP`, port `80`, and allows route types of `L4Route`.              |
| **L4Route**        | `name`                     | `l4-tcp-app`: Name of the L4Route resource.                                    |
|                    | `namespace`                | `red`: The namespace for the L4Route.                                          |
|                    | `protocol`                 | `TCP`: Protocol used for the L4Route.                                          |
|                    | `parentRefs`               | Refers to `my-l4route-tcp-gateway` (specifically the `nginx` section).         |
|                    | `rules.backendRefs.name`   | Links traffic to `nginx-app-svc`.                                              |
|                    | `rules.backendRefs.port`   | Specifies the backend service's port as `80`.                                  |

<details markdown=1>
<summary>Expand: More red-app-gateway.yaml details</summary>

**Note: this configuration is a typical example, please refer to the files in ~/udf-cne/bnk-2.0.0-ga on the Jumphost or https://gitlab.com/etlawby/udf-cne/-/tree/main/bnk-2.0.0-ga for the configuration in use.**

### Detailed Breakdown

#### 1. **GatewayClass**
```yaml
apiVersion: gateway.networking.k8s.io/v1
kind: GatewayClass
metadata:
  name: f5-gateway-class
  namespace: red
spec:
  controllerName: "f5.com/default-f5-cne-controller"
  description: "F5 BIG-IP Kubernetes Gateway"
```
- **Purpose**: Defines the **GatewayClass**, which provides a templated abstraction for Gateways, linking them to a specific controller (here, the F5 BIG-IP Gateway Controller).
- **Fields**:
  - `name`: Unique name for the GatewayClass (`f5-gateway-class`).
  - `namespace`: Specified as `red` (though technically optional because GatewayClass is cluster-scoped).
  - `controllerName`: Declares the F5 controller managing this GatewayClass. Here, it must be `f5.com/default-f5-cne-controller`
  - `description`: A human-readable note about the GatewayClass.




#### 2. **Gateway**
```yaml
apiVersion: gateway.networking.k8s.io/v1
kind: Gateway
metadata:
  name: my-l4route-tcp-gateway
  namespace: red
spec:
  addresses:
  - type: "IPAddress"
    value: 172.16.201.100
  gatewayClassName: f5-gateway-class
  listeners:
  - name: nginx
    protocol: TCP
    port: 80
    allowedRoutes:
      kinds:
      - kind: L4Route
        group: gateway.k8s.f5net.com
```
- **Purpose**: Represents a specific Gateway instance, which handles external traffic and routes it based on the given GatewayClass.
- **Fields**:
  - `name`: `my-l4route-tcp-gateway`: Identifies the Gateway.
  - `namespace`: `red`: Ensures the resource is in the appropriate namespace.
  - `addresses`: Assigns the external IP `172.16.201.100` for client connections.
  - `gatewayClassName`: Links the Gateway to the `f5-gateway-class`.
  - `listeners`: Listens for `TCP` traffic on port `80` with the name `nginx` and allows routing of `L4Route` objects.

#### 3. **L4Route**
```yaml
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
```
- **Purpose**: Defines **L4 routing rules** for handling TCP traffic and forwarding it to backend services.
- **Fields**:
  - `name`: `l4-tcp-app`: Name of the L4Route resource.
  - `namespace`: `red`: Operates within the `red` namespace.
  - `protocol`: `TCP`: Specifies the protocol as TCP.
  - `parentRefs`: References the Gateway `my-l4route-tcp-gateway` under the `nginx` listener.
  - `rules`:
    - `backendRefs`: Specifies the backend service (`nginx-app-svc`) in the `red` namespace and directs traffic to port `80`.


### Summary
This YAML defines a complete configuration for routing external TCP traffic to an internal Kubernetes service (`nginx-app-svc`) using the F5BNK as the gateway. The setup includes a `GatewayClass` for the F5 controller, a specific `Gateway` bound to an external IP and configured for TCP traffic on port 80, and a `L4Route` to match rules for forwarding traffic to the backend service. The resources are all scoped within the `red` namespace.

</details>

</details>

Have a look at the Virtual Server created by running a non-interactive shell in the debug utility to run tmctl:  

```bash
kubectl exec daemonset/f5-tmm -c debug -n f5-bnk -- tmctl -d blade virtual_server_stat -s name
```

<details markdown=1>
<summary>Expand: Example output showing Listener name</summary>  

```bash
ubuntu@jumphost:~/udf$ kubectl exec daemonset/f5-tmm -c debug -n f5-bnk -- tmctl -d blade virtual_server_stat -s name
name
-------------------------------------------------
red-my-l4route-tcp-gateway-172.16.201.100-nginx-vs
```  

</details>  

&nbsp;
&nbsp;

### 5.2.4 Test with traffic from client

| Component | IP   |
| --------- | ---- |
| Client1   | 10.1.30.101 |
| Listener  | 172.16.201.100:80 |
| red-vlan   | 10.2.201.201  (self-IP) |
| internal-vlan    | 10.1.20.201  (self-IP) |
| App pod   | 10.233.xxx.xxx  - *This will be unique in your lab* |

To test this setup we can log into **Client** host in UDF and make some requests to the application.

**Note:** the command below runs the command on the Client direct from the Jumphost to avoid running multiple windows.


```bash
ssh client curl red.demo.net
```

to get the flag
```bash
ssh client curl red.demo.net/flag
```

**Verify that the HTTP response shows that the source IP is 10.1.20.x.** If the _source_ address is 10.233.x.x, this indicates the request is routed
via the CNI and not directly from TMM to the pod. In this case, verify the **internal vlan** is correctly applied. Refer to section 4.3.1 if needed.

DNS entries have been configured in /etc/hosts on the client. You can verify the IP addesses if required:

```bash
ssh client dig red.demo.net
```


We can use this **tmctl** non-interactive command to exec into the debug utility and run **tmctl** to see tmm Virtual Server stats increment:


```bash
for pod in $(kubectl get pods -l app=f5-tmm -n f5-bnk -o jsonpath='{.items[*].metadata.name}'); do   echo "===== $pod =====";   kubectl exec $pod -n f5-bnk -c debug -- tmctl -d blade virtual_server_stat -s name,clientside.max_conns,clientside.tot_conns -w 160; done
```


### Tcpdump TMM pod `debug` container

In the tmm debug container:
- a capture on the `external` interface will see client side of request
- a capture on `internal` interface will see server-side
- a capture on 0.0 will see both

##### Generate traffic by making requests from **Client1**:
   

```bash
ssh client curl -Ls red.demo.net
```

From the `debug` container in the f5-tmm pod, you can watch packets using tcpdump. You can enter
the debug container from f5-tmm. As we've two tmms you'll have to check which one is showing the packets.

```bash
kubectl exec -it daemonset/f5-tmm -c debug  -n f5-bnk -- bash
```

##### See captures on both client and server side  

Once you are in the debug container, you can run the `tcpdump` commands.


```bash
tcpdump -s0 -ni 0.0 port 80
```

#### Client-side capture  


```bash
tcpdump -s0 -ni external port 80
```
#### Server-side capture:


```bash
tcpdump -s0 -ni internal port 80
```

##### Capture with hostname resolsolution

Interested inseeing a capture with hostname resolution enabled in tcpdump? You can see the K8s dns names.
This is the same server-side as above but without the `-n` option.

```bash
tcpdump -s0 -i  0.0 port 80
```

### Use `bdt_cli route` to view route changes related to application pods

First, let get the IP address the the application pod:


```bash
kubectl get pods -n red -o jsonpath="{.items[*].status.podIP}"
```  

Then, have a look at the current routes by running `bdt_cli route` on TMM:  


```bash
kubectl exec daemonsets/f5-tmm -c debug -n f5-bnk -- bdt_cli route
```  

If the application is scaled there will be an entry for each new IP resulting from the pods.  

*Scale deployment:*  
Lets scale the deployment ad see the new entries coresponding to the new pod IP addresses:  


```  
kubectl -n red scale deployment nginx-deployment --replicas 12
```

Look at route entries

```bash
kubectl exec daemonsets/f5-tmm -c debug -n f5-bnk -- bdt_cli route
```  
  
Lets scale the deployment back to one pod.  


```  
kubectl -n red scale deployment nginx-deployment --replicas 1
```
---  

### Watch f5-cne-controller logs during application scale
In this section, open two sessions to the **Jumphost**. One to follow the *f5-cne-controller** logs and the other to run kubectl commands. 

In session one, watch the logs for the **f5-cne-controller** pod:


```  
kubectl logs -f deployments/f5-cne-controller -n f5-bnk

```

In session two, get the current pod IP for the red application so you can look for it later in the logs


```  
kubectl -n red get pods -o wide
```  

Now scale the deployment by setting `--replicas 0` to terminate the one pod in the application


```
kubectl -n red scale deployment nginx-deployment --replicas 0 
```  

Go back to the **Jumphost** session one, and observe what is logged relating to the IP address of the pod that got removed when scaling to zero.

<details markdown=1>
<summary>Example removing 10.233.118.154</summary>

The first message related to the IP of the removed pod is a error message:

```
"ts"="2025-04-13 18:06:02.108"|"l"="error"|"m"="Error getting vtep IP: Vxlan manager could not get VtepMac for 10.233.118.154's node."|"lt"="A"|"pod"="f5-cne-controller-7d896cff88-btwp2"|"ct"="f5-controller"|"v"="1.0"

```

</details>  

Scale up and see new logs:
On **Jumphost** session Two:

In one session follow the logs and in the other session scale the deployment to one:

```
kubectl -n red scale deployment nginx-deployment --replicas 1
```  

Get the IP of the new pod:

```  
kubectl -n red get pods -o wide
```  

Look a new related log entries:
On **Jumphost**:

Set variable and grep the f5-cne logs:  

Manually set variable for IP address:

```   
pod_ip=<pod_ip>
```  

Find IP in the logs:  

```  
kubectl logs deployments/f5-cne-controller -n f5-bnk | grep "$pod_ip"

```  

<details markdown=1>
<summary>Example adding 10.233.118.156</summary>

The first message related to the IP of the removed pod is a error message, same as removing the pod:

```
"ts"="2025-04-13 19:09:16.336"|"l"="error"|"m"="Error getting vtep IP: Vxlan manager could not get VtepMac for 10.233.118.156's node."|"lt"="A"|"pod"="f5-cne-controller-7d896cff88-btwp2"|"ct"="f5-controller"|"v"="1.0"
```

</details>  


### Watching stats using large amount of requests

We can send a large amount of requests using [`ab`](https://httpd.apache.org/docs/2.4/programs/ab.html) on **Client**.


***Send a larger amount of requests:**
```bash
ssh client sudo apt install apache2-utils
ssh client ab -n 99999 -c 300 http://red.demo.net/
```

<details markdown=1>
<summary>Example: tmctl -d blade virtual_server_stat -s name,clientside.tot_conns,serverside.tot_conns -w 100</summary>

```bash
kubectl exec  daemonset/f5-tmm  -c debug -n f5-bnk -- tmctl -d blade virtual_server_stat -s name,clientside.max_conns,clientside.tot_conns,serverside.tot_conns -w 100
```

</details>


---

## Appendix:
### Reference to YAML files used

- [red-vlan.yaml](https://gitlab.com/etlawby/udf-cne/-/raw/main/bnk-2.0.0-ga/red-vlan.yaml)
- [test-app.yaml](https://gitlab.com/etlawby/udf-cne/-/raw/main/bnk-2.0.0-ga/test-app.yaml)
- [red-app-conf.yaml](https://gitlab.com/etlawby/udf-cne/-/raw/main/bnk-2.0.0-ga/red-app-conf.yaml)
- [red-app-gateway.yaml](https://gitlab.com/etlawby/udf-cne/-/raw/main/bnk-2.0.0-ga/red-app-gateway.yaml)


#
#### Navigation
Next: 6. [HTTP Ingress](06-http-ingress.md)  
Lab Guide [Table of Contents](00-overview.md)