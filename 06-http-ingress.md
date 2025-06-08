# 6. Configure HTTP Ingress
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


## 6.1 HTTP Ingress

### 6.1.1 Configure HTTP Ingress

First, we will create two applications. We will then use BNK to send traffic to the correct app.
```bash
kubectl create ns blue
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
ssh client curl -Lskm1 http://blue.demo.net
ssh client curl -Lskm1 http://blue2.demo.net

ssh client curl -Lskm1 http://blue.demo.net/flag
ssh client curl -Lskm1 http://blue2.demo.net/flag
```

![CTF challenge](images/ctf.png)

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

### 6.2.2 Test HTTPS Ingress

Test the HTTP ingress. From the Jumphost, use the following commands to run tests from the Client instance.


```bash
ssh client curl -Lskm1 https://blue.secure-demo.net
ssh client curl -Lskm1 https://red.secure-demo.net

ssh client curl -Lskm1 https://blue.secure-demo.net/flag
ssh client curl -Lskm1 https://red.secure-demo.net/flag
```
![CTF challenge](images/ctf.png)

#
#### Navigation
Next: 7. [Egress](07-egress.md)  
Lab Guide [Table of Contents](00-overview.md)