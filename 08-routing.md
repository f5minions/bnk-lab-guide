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

#### <span style="color:red">WORK-IN-PROGRESS</span>
> Peer BGP using both VLAN self-ips and add route-map to filter. The external-vlan can be removed.

```bash
kubectl apply -f external-vlan.yaml -n f5-bnk
```

```bash
kubectl apply -f zebos-conf.yaml 
```

```bash
ssh vyos@access-router
configure
set protocols bgp system-as 64521
set protocols bgp peer-group bnk-peer-group remote-as 64522
set protocols bgp peer-group bnk-peer-group address-family ipv4-unicast 
set protocols bgp peer-group bnk-peer-group update-source 10.1.10.5
set protocols bgp peer-group bnk-peer-group bfd
set protocols bgp neighbor 10.1.201.201 peer-group bnk-peer-group
set protocols bgp neighbor 10.1.201.202 peer-group bnk-peer-group
set protocols bgp neighbor 10.1.202.201 peer-group bnk-peer-group
set protocols bgp neighbor 10.1.202.202 peer-group bnk-peer-group
delete protocols static route 172.16.201.0/24
delete protocols static route 172.16.202.0/24
commit
save
```

**IMPORTANT:** The Access Router is configured with Static Routes for testing. These will priority over Dynamic Routes, so should be removed if you want to verify the correct forwarding via dynamic routing. This is not necessary if you jusy want to verify that BNK is correctly advertising routes. 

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