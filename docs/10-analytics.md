# 10. Analytics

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
11. [Troubleshooting](11-troubleshooting.md)<br>
12. [Additional Tools](12-tools.md)<br>

</details>

## 10.1 Deploy Prometheus and Grafana

```bash
kubectl create ns f5-analytics
kubectl apply -f otel-certs.yaml -n f5-bnk
kubectl apply -f prometheus.yaml -n f5-analytics
kubectl apply -f grafana.yaml -n f5-analytics 
kubectl apply -f grafana-dashboard.yaml -n f5-analytics
```

Note: the OTEL certificates should be created before the BNKGatewayClass is instantiated. If it is done later, it may be necessary to restart otel-collector pod
(using kubectl delete pod) in order for the new certificate to be applied.

## 10.2 Explore BIG-IP Next telemetry through Prometheus and Grafana

**The Grafana UI is exposed on Port 32000 on Node1 (Control Plane)**  
**The Prometheus UI is exposed on Port 30000 on Node1 (Control Plane)**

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

View the F5 BNK dashboard and view the BNK metrics that can be observed.

You’ve already seen the commands to generate traffic which ingresses and egress Red and Blue tenants.

Generate traffic from the client ingressing the cluster to your red (http://red.demo.net) or blue (http://blue.demo.net) virtual servers. Observe their traffic visualizations.

See if you can use kubectl exec to generate traffic from the ‘red’ and ‘blue’ pods to your egressing towards the client (http://10.2.30.101) web services. Observe their traffic visualizations.

#
#### Navigation
Next: 11. [Troubleshooting](11-troubleshooting.md)  
Lab Guide [Table of Contents](00-overview.md)