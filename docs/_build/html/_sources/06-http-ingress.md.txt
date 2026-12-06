# 6. Configure HTTP Ingress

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
**Challenges in this section: Challenge 6, 7, 8**

## 6.1 HTTP Ingress

### 6.1.1 Configure HTTP Ingress

We will create a new namespace for additional applications with it's own IP range.
Then we will create two applications. We will then use BNK to send traffic to the correct app.

```bash
kubectl create ns blue
kubectl apply -f blue-pool.yaml 
kubectl patch namespace blue -p '{"metadata":{"annotations":{"cni.projectcalico.org/ipv4pools":"[\"blue-pool\"]"}}}'

kubectl apply -f test-app.yaml -n blue
kubectl apply -f blue-app-conf.yaml

kubectl apply -f test-app2.yaml -n blue
kubectl apply -f blue-app2-conf.yaml
```

Then create a vlan and a gateway in order to expose the apps externally through BNK:

```bash
kubectl apply -f blue-vlan.yaml -n f5-bnk
kubectl apply -f blue-app-http-gateway.yaml
```

### 6.1.2 Test HTTP Ingress

Test the HTTP ingress. From the Jumphost, use the following commands to run tests from the Client instance.

```bash
ssh client curl http://blue.demo.net
ssh client curl http://blue2.demo.net

ssh client curl http://blue.demo.net/flag
ssh client curl http://blue2.demo.net/flag
```

DNS entries have been configured in /etc/hosts on the client. You can verify the IP addesses if required:

```bash
ssh client dig blue.demo.net
ssh client dig blue2.demo.net
```


## 6.2 HTTPS Ingress

We can also use the GatewayAPI configuration in BNK to perform SSL off-loading.

### 6.2.1 Configure HTTPS Ingress

Verify the certificate we will use is valid and then store this in a Kubernetes secret:

```bash
openssl x509 -in secure-demo.crt -noout -subject -enddate
kubectl create secret tls tls-secret --cert=secure-demo.crt --key=secure-demo.key -n blue
```

Configure the HTTPS Gateway:
```bash
kubectl apply -f blue-app-https-gateway.yaml
```

Note thay for the HTTPS Gateway, we do not define the IP Address in the Gateway CR. Instead, the IP is allocated by the F5 IPAM, using F5BnkGateway. The configuration
used is shown below. Note, for this lab, we only define one possible IP to simplify testing.

```bash
apiVersion: k8s.f5net.com/v1
kind: F5BnkGateway
metadata:
  name: my-https-bnkgateway
  namespace: f5-bnk # this must be IPAM namespace
spec:
  ingressConfig:
    defaultListenerNetworks:
    - name: default_ipv4
      ipv4BaseCidr: 172.16.202.0/24
      startAddress: 172.16.202.101
      endAddress: 172.16.202.101
```


### 6.2.2 Test HTTPS Ingress

Test the HTTP ingress. From the Jumphost, use the following commands to run tests from the Client instance.


```bash
ssh client curl https://blue.secure-demo.net
ssh client curl https://red.secure-demo.net

ssh client curl https://red.secure-demo.net/flag
```

### 6.3 iRules

**This section is only applicable to BNK 2.1 and later**

The Gateway configuration includes annotations to attach an iRules. The iRule below performs some basic HTTP Header Enrichment.
```bash
# test the service without iRule
ssh client curl blue.demo.net

kubectl apply -f blue-net-policy.yaml -n blue
kubectl apply -f irule.yaml -n blue # applied to the gateway namespace

# test the service with iRule
ssh client curl blue.demo.net
```


## Appendix:
### Reference to YAML files used

- [blue-pool.yaml](https://gitlab.com/etlawby/udf-cne/-/raw/main/bnk-2.0.0-ga/blue-pool.yaml)
- [blue-vlan.yaml](https://gitlab.com/etlawby/udf-cne/-/raw/main/bnk-2.0.0-ga/blue-vlan.yaml)

- [test-app.yaml](https://gitlab.com/etlawby/udf-cne/-/raw/main/bnk-2.0.0-ga/test-app.yaml)
- [blue-app-conf.yaml](https://gitlab.com/etlawby/udf-cne/-/raw/main/bnk-2.0.0-ga/blue-app-conf.yaml)
- [blue-app-http-gateway.yaml](https://gitlab.com/etlawby/udf-cne/-/raw/main/bnk-2.0.0-ga/blue-app-http-gateway.yaml)

- [test-app2.yaml](https://gitlab.com/etlawby/udf-cne/-/raw/main/bnk-2.0.0-ga/test-app2.yaml)
- [blue-app2-conf.yaml](https://gitlab.com/etlawby/udf-cne/-/raw/main/bnk-2.0.0-ga/blue-app2-conf.yaml)
- [blue-app-https-gateway.yaml](https://gitlab.com/etlawby/udf-cne/-/raw/main/bnk-2.0.0-ga/blue-app-https-gateway.yaml)

- [blue-net-policy.yaml](https://gitlab.com/etlawby/udf-cne/-/raw/main/bnk-2.0.0-ga/scripts/upgrade/2.1.0/blue-net-policy.yaml)
- [irule.yaml](https://gitlab.com/etlawby/udf-cne/-/raw/main/bnk-2.0.0-ga/irule.yaml)

#
#### Navigation
Next: 7. [Egress](07-egress.md)  
Lab Guide [Table of Contents](00-overview.md)