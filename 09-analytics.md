# 9. Analytics
[Home page](00-overview.md)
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

## 9.1 Deploy Prometheus and Grafana

```bash
kubectl create ns f5-analytics
kubectl apply -f otel-certs.yaml -n f5-bnk
kubectl apply -f prometheus.yaml -n f5-analytics
kubectl apply -f grafana.yaml -n f5-analytics 
```

## 9.2 Explore BIG-IP Next telemetry through Prometheus and Grafana

** The Grafana UI is exposed on Port 32000 on Node1 (Control Plane) **
** The Prometheus UI is exposed on Port 3000 on Node1 (Control Plane) **

It may be necessary to create Access Methods in UDF:

![Prometheus Access](images/prometheus-access.png)

![Grafana Access](images/grafana-access.png)

Check that Prometheus has a connection to the BNK OTEL pod. This page is helpful when trouble-shooting connection issues:

![Prometheus Target](images/prometheus-target.png)

We will access the deployed Grafana web user interface through the link provided as part of the lab. Open a browser to your lab Grafana URL.

![Grafana Login](images/grafana-login.png)

The default credentials are:

- username: admin  
- password: admin

You will be prompted to change the password. Go ahead and do that or Skip it.

Create a new dashboard and view the BNK metrics that can be added.

You’ve already seen the commands to generate traffic which ingresses and egress Red and Blue tenants.

Generate traffic from the client ingressing the cluster to your red (http://red.demo.net) or blue (http://blue.demo.net) virtual servers. Observe their traffic visualizations.

See if you can use kubectl exec to generate traffic from the ‘red’ and ‘blue’ pods to your egressing towards the client (http://10.2.30.101) web services. Observe their traffic visualizations.

In our lab we demonstrated a few things:

Kubernetes cluster concepts and details which make BIG-IP Next for Kubernetes valuable

How BIG-IP Next for Kubernetes is installed and works with the infrastructure and services

How Kubernetes workloads deployed in Kubernetes namespace tenants get BIG-IP Next for Kubernetes application delivery and security for both ingress and egress traffic.

#
#### Navigation
Next: 10. [Troubleshooting](10-troubleshooting.md)  
Lab Guide [Table of Contents](00-overview.md)