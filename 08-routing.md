# 8. Dynamic Routing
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


## 8.1 Configure eBGP

Deploy a new external VLAN which we will use for BGP peering.

```bash
kubectl apply -f external-vlan.yaml -n f5-bnk
```

```bash
kubectl apply -f zebos-conf.yaml 
```

To view the router configuration, connect to the Access Router

```bash
ssh vyos@access-router
configure
show
```

**IMPORTANT:** The Access Router is configured with Static Routes for testing. These will have priority over Dynamic Routes, so should be removed if you want to verify the correct forwarding via dynamic routing. This is not necessary if you jusy want to verify that BNK is correctly advertising routes. 

## 8.2 Testing

Connect to the Access Router and inspect the routes learned via BGP from BNK.

```bash
ssh vyos@access-router
show interfaces 
show ip bgp summary 
show ip bgp
show bfd peers brief
```


#### Navigation
Next: 9. [Analytics](09-analytics.md)  
Lab Guide [Table of Contents](00-overview.md)