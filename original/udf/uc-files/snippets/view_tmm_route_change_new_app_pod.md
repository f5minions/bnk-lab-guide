### View bdt_cli route changes 





1. Save application pod IP to a variable:

``` 
pod_ip=$(kubectl -n red get po -o jsonpath="{.items[*].status.podIP}")
```

2. Run `bdt_cli route` on TMM:

```
kubectl exec daemonsets/f5-tmm -c debug -- bdt_cli route | grep "${pod_ip}"
```

<details>
<summary>Example output pod_ip 10.233.118.141</summary>
In this example route entry the pod_ip 10.233.118.141 is routed the DPU node, 10.1.20.6 to the worker node, 10.1.20.7. This is the node the **red** application is running on.   

```  
ubuntu@superjump:~$ kubectl exec daemonsets/f5-tmm -c debug -- bdt_cli route | grep "${pod_ip}"
routeType:0 isIpv6:false destNet:{ip:{addr:10.233.118.141, rd:0} pl:32} gw:{ip:{addr:10.1.20.7, rd:0}} gwType:1 interface:internal unresolved:false 
```

</details>


If the application is scaled there will be an entry for each new IP resulting from the pods.  

*Scale deployment:* 

```  
ubuntu@superjump:~$ k -n red scale deployment nginx-deployment --replicas 30
deployment.apps/nginx-deployment scaled
```

*Look at route entries:*

```  
ubuntu@superjump:~$ kubectl exec daemonsets/f5-tmm -c debug -- bdt_cli route
routeType:0 isIpv6:false destNet:{ip:{addr:10.233.118.178, rd:0} pl:32} gw:{ip:{addr:10.1.20.7, rd:0}} gwType:1 interface:internal unresolved:false 
routeType:0 isIpv6:false destNet:{ip:{addr:10.233.118.173, rd:0} pl:32} gw:{ip:{addr:10.1.20.7, rd:0}} gwType:1 interface:internal unresolved:false 
routeType:0 isIpv6:false destNet:{ip:{addr:10.233.118.171, rd:0} pl:32} gw:{ip:{addr:10.1.20.7, rd:0}} gwType:1 interface:internal unresolved:false 
routeType:0 isIpv6:false destNet:{ip:{addr:10.233.118.188, rd:0} pl:32} gw:{ip:{addr:10.1.20.7, rd:0}} gwType:1 interface:internal unresolved:false 
routeType:0 isIpv6:false destNet:{ip:{addr:10.233.118.157, rd:0} pl:32} gw:{ip:{addr:10.1.20.7, rd:0}} gwType:1 interface:internal unresolved:false 
routeType:0 isIpv6:false destNet:{ip:{addr:10.233.118.165, rd:0} pl:32} gw:{ip:{addr:10.1.20.7, rd:0}} gwType:1 interface:internal unresolved:false 
routeType:0 isIpv6:false destNet:{ip:{addr:10.233.118.166, rd:0} pl:32} gw:{ip:{addr:10.1.20.7, rd:0}} gwType:1 interface:internal unresolved:false 
routeType:0 isIpv6:false destNet:{ip:{addr:10.233.118.174, rd:0} pl:32} gw:{ip:{addr:10.1.20.7, rd:0}} gwType:1 interface:internal unresolved:false 
...
``` 

