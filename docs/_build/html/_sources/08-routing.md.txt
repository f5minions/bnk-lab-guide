# 8. Dynamic Routing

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

## 8.1 Configure eBGP

Deploy a new external VLAN which we will use for BGP peering.

```bash
kubectl apply -f external-vlan.yaml -n f5-bnk
```
Apply the routing configuration. Note this command may respond with a warning message - this is expected.
```bash
kubectl apply -f zebos-conf.yaml -n f5-bnk
```

To view the router configuration, connect to the Access Router

```bash
ssh vyos@access-router
configure
show
```

**IMPORTANT:** The Access Router is configured with Static Routes for testing. These will have priority over Dynamic Routes, so should be removed if you want to verify the correct forwarding via dynamic routing. This is not necessary if you jusy want to verify that BNK is correctly advertising routes. 

## 8.2 Inspecting BNK configuration

Use ```kubectl get pods -n f5-bnk``` to obtain the name of one of the TMM pods, then use this to connect
to the routing container in one of the TMM pods using IMISH.

```bash
kubectl exec f5-tmm-45cl2 -c f5-tmm-routing -n f5-bnk -it -- imish
```

From the IMISH prompt you can run standard ZebOS commands to view the routing on BNK, for example:

```bash
f5-tmm-45cl2[0]>show ip route bgp
f5-tmm-45cl2[0]>show ip bgp summary
f5-tmm-45cl2[0]>show ip bgp neighbors
f5-tmm-45cl2[0]>show ip bgp
f5-tmm-45cl2[0]>show bfd interface 
```

Additionally, you can connect view the TMM routing table directly using bdt_cli via the debug container:

```bash
kubectl exec f5-tmm-45cl2  -c debug -n f5-bnk -it -- bdt_cli route
kubectl exec f5-tmm-45cl2  -c debug -n f5-bnk -it -- bdt_cli help
```

## 8.3 Testing

Connect to the Access Router and inspect the routes learned via BGP from BNK.

```bash
ssh vyos@access-router
show interfaces 
show ip bgp summary 
show ip bgp
show bfd peers brief
```

## Appendix:
### Reference to YAML files used in this section

- [external-vlan.yaml](https://gitlab.com/etlawby/udf-cne/-/raw/main/bnk-2.0.0-ga/external-vlan.yaml)
- [zebos-conf.yaml](https://gitlab.com/etlawby/udf-cne/-/raw/main/bnk-2.0.0-ga/zebos-conf.yaml)


#### Navigation
Next: 9. [Firewall](09-firewall.md)  
Lab Guide [Table of Contents](00-overview.md)