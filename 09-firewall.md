# 9. Configure Firewall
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
9. Firewall<br>
10. Analytics<br>
11. Troubleshooting
</details>


## 10.1 Deploy Firewall

First, update the BNK GatewayClass to include Firewall functionality:
```bash
kubectl apply -f bnk-fw-gatewayclass.yaml -n f5-bnk
```

### 10.1.2 Test Firewall Policy

Test the HTTP ingress. From the Jumphost, use the following commands to run tests from the Client instance.

```bash
ssh client curl --interface 10.1.30.101 http://red.demo.net
ssh client curl --interface 10.2.30.101 http://red.demo.net
```

Now apply a Firewall Policy, which drops traffic from specific source addresses:

```bash
kubectl apply -f red-fw-policy.yaml -n red
```

Repeat the tests:
```bash
ssh client curl --interface 10.1.30.101 http://red.demo.net
ssh client curl --interface 10.2.30.101 http://red.demo.net
```

**NOTE**
It may be necessary to increase the memory on the Host devices to support the increased requirements for TMM.

#
#### Navigation
Next: 10. [Analytics](10-analytics.md)  
Lab Guide [Table of Contents](00-overview.md)
