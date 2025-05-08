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


## Configure HTTP Ingress

```bash
kubectl create ns blue
kubectl apply -f blue-app.yaml 
kubectl apply -f blue-app2.yaml 
kubectl apply -f blue-vlan.yaml
kubectl apply -f blue-app-http-gateway.yaml
```

Test the HTTP ingress. From the Jumphost, use the following commands to run tests from the Client instance.

```bash
ssh client curl http://blue.demo.net
ssh client curl http://blue2.demo.net

ssh client curl http://blue.demo.net/flag
ssh client curl http://blue2.demo.net/flag
```

#### <span style="color:red">WORK-IN-PROGRESS</span>
> This may fail if TMM does not have VLANs working correctly. Try deleting the TMM pod.

#### Configure HTTPS Ingress

```bash
openssl x509 -in secure-demo.crt -noout -subject -enddate
kubectl create secret tls tls-secret --cert=secure-demo.crt --key=secure-demo.key -n blue
kubectl apply -f blue-app-https-gateway.yaml
```
![CTF challenge](images/ctf.png)

Test the HTTP ingress. From the Jumphost, use the following commands to run tests from the Client instance.

```bash
ssh client curl https://blue.secure-demo.net
ssh client curl https://red.secure-demo.net

ssh client curl https://blue.secure-demo.net/flag
ssh client curl https://red.secure-demo.net/flag
```
![CTF challenge](images/ctf.png)

#
#### Navigation
Next: 7. [Egress](07-egress.md)  
Lab Guide [Table of Contents](00-overview.md)