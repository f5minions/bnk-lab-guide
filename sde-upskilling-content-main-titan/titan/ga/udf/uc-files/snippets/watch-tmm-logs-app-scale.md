### Watch f5-cne-controller logs during application scale

Follow the logs for the f5-cne-controller pod:

```  
kubectl logs -f $pod_name

```

#### 2. Open a new connection to **Super Jumphost** and scale the deployment

2.1 Get the current pod IP for the red application so you can look for it in the logs:
```  
kubectl -n red get po -o wide
```  


2.2 Setting to `--replicas 0` to terminate the one pod in the application

```
kubectl -n red scale deployment nginx-deployment --replicas 0 
```  


#### 3. Look at logs
Go back to the Super Jumphost session with the logs and observe what was logged relating to the IP address of the pod that you removed when scaling to zero.

<details>
<summary>Example removing 10.233.118.154</summary>  
The first message related to the IP of the removed pod is a error message:

```
"ts"="2025-04-13 18:06:02.108"|"l"="error"|"m"="Error getting vtep IP: Vxlan manager could not get VtepMac for 10.233.118.154's node."|"lt"="A"|"pod"="f5-cne-controller-7d896cff88-btwp2"|"ct"="f5-controller"|"v"="1.0"

```
</details>  

#### 4. Scale up and see new logs:
On *Super Jumphost**:

4.1 Keep the session following the logs up and in the other session scale the deployment to one:

```
kubectl -n red scale deployment nginx-deployment --replicas 1
```  

4.2 Get the IP of the new pod:

```  
kubectl -n red get po -o wide
```  

#### 5. Look a new related log entries:
On **Super Jumphost**:

5.1 Set variable and grep the f5-cne logs:
Save the full pod name of f5-cne-controller to a variable

```  
pod_name=$(kubectl get pods --no-headers -o custom-columns=":metadata.name" | grep ^f5-cne-controller)
```  

5.2 Grep the logs for the new pod IP:
Manually set variable for IP address:

```   
pod_ip=<red_pod_ip>
```  

5.3
Find IP in the logs:  

```  
kubectl logs -f "$pod_name" | grep "$pod_ip"

```  


<details>
<summary>Example adding 10.233.118.156</summary>  
The first message related to the IP of the removed pod is a error message, same as removing the pod:

```
"ts"="2025-04-13 19:09:16.336"|"l"="error"|"m"="Error getting vtep IP: Vxlan manager could not get VtepMac for 10.233.118.156's node."|"lt"="A"|"pod"="f5-cne-controller-7d896cff88-btwp2"|"ct"="f5-controller"|"v"="1.0"
```
</details>  


