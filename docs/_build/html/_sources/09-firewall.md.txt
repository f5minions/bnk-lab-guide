# 9. Configure Firewall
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

## 9.1 Deploy Firewall

Update the BNK GatewayClass to include Firewall functionality. We will create a new configuration file with the firewall enabled.
```bash
sed "s|enabled: .* # firewallACL|enabled: true # firewallACL|" bnk-gatewayclass.yaml > bnk-fw-gatewayclass.yaml
kubectl apply -f bnk-fw-gatewayclass.yaml -n f5-bnk
```

Because we changed the BNK GatwayClass, it is necessary to update all TMM pods. BNK manages this as a rolling upgrade. View 
the new TMMs being created with ```kubectl get pods -n f5-bnk```. Note that the number of containers within the TMM pods increases.


## 9.1.1 UDF Capacity Work-around

The firewall function deploy a Rules BLOB container within each TMM pod. For testing purposes, we will reduce the size of this container in order for it to run
within the UDF environment. To do this, we need to switch to Maintenance Mode to avoid FLO automatically reverting this change. **This step is not typically required outside of UDF**.

```bash
# enter maintenance mode
kubectl patch bnkgatewayclass.k8s.f5.com my-bnkgatewayclass -n f5-bnk --type=merge -p '{"spec": {"advanced": {"maintenanceMode": {"enabled": true}}}}' 2>&1> /dev/null

# Change blobd container to 500M
BLOBD_MEMORY_REQUEST="500Mi"
blobd_c=$(kubectl get daemonset f5-tmm -n f5-bnk -o json 2> /dev/null | jq '.spec.template.spec.containers | map(.name) | index("blobd")')
blobd_memory="$(kubectl get daemonset f5-tmm -n f5-bnk -o json | jq ".spec.template.spec.containers[${blobd_c}].resources.requests.memory" | tr -d '"')"  
kubectl patch daemonset f5-tmm -n f5-bnk --type=json -p "[{\"op\": \"replace\",\"path\": \"/spec/template/spec/containers/${blobd_c}/resources/requests/memory\",\"value\": \"${BLOBD_MEMORY_REQUEST}\"}]" 2>&1> /dev/null
```

**HINT:** if you hit memory constraints in UDF when running this blueprint, the memory utilisation of DSSM and Observer pods can be reduced by running the following
script: ```bash ~/udf-cne/bnk-2.0.0-ga/scripts/deploy/091-modify-resources.sh```

**HINT:** if traffic is not passing after scaling TMM, force a refresh on the configuration by restarting the controller: ```kubectl rollout restart deployment f5-cne-controller -n f5-bnk```

### 9.2 Test Firewall Policy

Test the HTTP ingress. From the Jumphost, use the following commands to run tests from the Client instance.

```bash
ssh client curl --interface 10.1.30.101 http://red.demo.net
ssh client curl --interface 10.2.30.101 http://red.demo.net
```

Now apply a Firewall Policy, which drops traffic from specific source addresses:

```bash
kubectl apply -f red-fw-policy.yaml -n red
```

**NOTE:** in v2.1, a **BNKSecPolicy** CR must be configured, in addition to the **F5BigFwPolicy**. This is included in the relevant YAML files.

Repeat the tests:
```bash
ssh client curl --interface 10.1.30.101 http://red.demo.net
ssh client curl --interface 10.2.30.101 http://red.demo.net
```

### 9.3 East-West (Inter-Namespace) Traffic

We used Calico IP Pools to provide separate IP addresses when we created the Blue Namespace. This ensures that it is not possible for pods in different namespaces to
communicate directly without going via BNK.

From the **red** namespace, we will connect to blue2 app. This suceeds because the traffic is routed via the Red Egress path to the Blue Ingress.

```bash
kubectl exec deployments/nginx-deployment -c netshoot -n red -- curl blue2.demo.net
```

Note the destinatation in the HTTP response, which is the NGINX pod IP and port - for example 10.234.71.2:8080. We will try to connect to
it directly. This will fail, because there is no direct path between the networks (inter-namespace traffic)

```bash
kubectl exec deployments/nginx-deployment -c netshoot -n red -- curl 10.234.71.2:8080
```

If we try the same test from the blue app, it can reach the blue2 app directly (without going through BNK - there is no egress created yet for
the blue namespace).

```bash
kubectl exec deployments/nginx-deployment -c netshoot -n blue -- curl 10.234.71.2:8080
```

We can now apply additional firewall policies on BNK. Apply a policy to the blue namespace and 
attempt to connect again to the blue2 app. This will now fail because of the firewall policy.

```bash
kubectl apply -f blue-fw-policy.yaml -n blue
kubectl exec deployments/nginx-deployment -c netshoot -n red -- curl blue2.demo.net
```

However, we can still access the blue namespace from the red namespace. We can connect still to other apps running in the blue namespace:

```bash
kubectl exec deployments/nginx-deployment -c netshoot -n red -- curl https://blue.secure-demo.net
```

### 9.4 East-West (Inter-Namespace) Traffic with Network policies

Using different IP pools is the recommended approach for separation between Namespaces. However, in some cases, this may not be 
possible - for example if Calico is not used as the CNI. In this case, Kubernetes Network Polices can be configured to enforce isolation.

Create a temporary pod in the **default** namespace, and use this to attempt to directly access a pod in the **red** namespace. 
Note, use ```kubectl get pods -n red -o wide``` to find out the IP address of a red pod.

```bash
kubectl run test-pod --rm -it --image=nicolaka/netshoot --restart=Never -- curl -sm 2 http://10.233.71.10:8080
```

This will take a few seconds, but should be successful as pod the default and red namespaces are using the default IP pool.

Now apply a Network Policy for the red namespace, and repeat the test:

```bash
kubectl apply -f red-netpol.yaml -n red
kubectl run test-pod --rm -it --image=nicolaka/netshoot --restart=Never -- curl -sm 2 http://10.233.71.10:8080
```

The red namespace can no longer be accessed directly, ensuring policies in BNK cannot be bypassed.


### 9.5 Removing Firewall


After testing the firewall, return the BNK instance to the original configuration by re-apply the bnk-gatewayclass.yaml configuration:

```bash
kubectl apply -f bnk-gatewayclass.yaml -n f5-bnk
watch kubectl get pods -n f5-bnk
```

The 'watch' command allows you to see how FLO performs a rolling upgrade, by modifying the TMMs sequentially. Use Control-C to return to the prompt.

## Appendix:
### Reference to YAML files used in this section

- [red-fw-policy.yaml](https://gitlab.com/etlawby/udf-cne/-/raw/main/bnk-2.0.0-ga/red-fw-policy.yaml)
- [red-fw-policy.yaml with BNKSecPolicy](https://gitlab.com/etlawby/udf-cne/-/raw/main/bnk-2.0.0-ga/scripts/upgrade/2.1.0/red-fw-policy.yaml)
- [blue-fw-policy.yaml](https://gitlab.com/etlawby/udf-cne/-/raw/main/bnk-2.0.0-ga/blue-fw-policy.yaml)
- [blue-fw-policy.yaml with BNKSecPolicy](https://gitlab.com/etlawby/udf-cne/-/raw/main/bnk-2.0.0-ga/scripts/upgrade/2.1.0/blue-fw-policy.yaml)


#
#### Navigation
Next: 10. [Analytics](10-analytics.md)  
Lab Guide [Table of Contents](00-overview.md)
