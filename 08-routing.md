# 3. Configure DPU Networking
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


## Configure Dynamic Routing

#### <span style="color:red">WORK-IN-PROGRESS</span>
> BGP connected using untagged VLAN on 10.1.20.x. Need to work out how to advertise 172.16.x.x to use the correct VLAN for Next-hop

```bash
kubectl apply -f external-vlan.yaml 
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
set protocols bgp neighbor 10.1.10.201 peer-group bnk-peer-group
set protocols bgp neighbor 10.1.10.202 peer-group bnk-peer-group
delete protocols static route 172.16.201.0/24
delete protocols static route 172.16.202.0/24
commit
save
```

**IMPORTANT:** The Access Router is configured with Static Routes. These take priority over Dynamic Routes, so should be removed once BGP is configured. 

## Testing

```bash
ssh vyos@access-router
show interfaces 
show ip bgp summary 
show ip bgp
show bfd peers brief
```


#### Navigation
Next: 9. [Troubleshooting](09-troubleshooting.md)  
Lab Guide [Table of Contents](00-overview.md)