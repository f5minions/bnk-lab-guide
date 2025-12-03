## ANNEX: Deploying Workloads on TMM nodes

TMM pods are typically deployed on different nodes to the application workloads - either as dedicated 
'infrastructure' worker nodes, or else deployed on DPUs.

It is possible to deploy workloads on the same node as TMM. In this case, connectivity must be
provisioned to allow the TMM internal interface to reach the host networking. This can be done
using an external switch. 

![BNK Egress with external networking](https://gitlab.com/etlawby/bnk-lab-guide/-/blob/main/images/egress-samenode.png)

Alternatively, an additional **macvlan-host** interface can be created
on the host.

![BNK Egress with macvlan-host](https://gitlab.com/etlawby/bnk-lab-guide/-/blob/main/images/egress-samenode-macvlan.png)

The networking configuration can be found at
[030-deploy-dpu-conf.sh](https://gitlab.com/etlawby/udf-cne/-/raw/main/bnk-2.0.0-ga/scripts/deploy/030-deploy-dpu-conf.sh)

**Pre-requistes:** Deploy BNK v2.1.0 [[link](see https://gitlab.com/etlawby/bnk-lab-guide/-/blob/main/04-bnk.md)] 
with L4 [[link](see https://gitlab.com/etlawby/bnk-lab-guide/-/blob/main/05-ingress.md)] Ingress 
and Egress [[link](see https://gitlab.com/etlawby/bnk-lab-guide/-/blob/main/07-egress.md)].

```bash
# enable CRSC on all nodes
kubectl set env daemonset -n f5-utils f5-spk-csrc DISABLE_CHECKSUM_OFFLOAD=false # important
kubectl patch daemonset f5-spk-csrc -n f5-utils --type merge -p '{"spec":{"template":{"spec":{"tolerations":[{"key":"dpu","operator":"Equal","value":"true","effect":"NoSchedule"}],"affinity":null,"nodeSelector":null}}}}'

#move red app to TMM nodes
kubectl apply -f ~/udf-cne/bnk-2.1.0-ga/test-app-dpu.yaml -n red
```

**Test Ingress**

Use ```kubectl get pods -n red -o wide``` to confirm red application is now running on the TMM nodes.

Use ```ssh client curl red.demo.net``` several times to verify the application is accessible via TMM on both local
and remote nodes.

**Test Egress**

Verify the external server can be reached from red app pods on workload nodes:

```bash
ubuntu@jumphost:~/udf-cne/bnk-2.1.0-ga$ kubectl exec nginx-deployment-7784db4457-9sxtt -n red -c netshoot -it -- curl 10.2.30.101 # node 3
External App 
172.16.201.223:48675-->10.2.30.101:80
```

Also verify the external server can be reached from red app pods on TMM nodes:

```bash
ubuntu@jumphost:~/udf-cne/bnk-2.1.0-ga$ kubectl exec nginx-deployment-7784db4457-v28qs -n red -c netshoot -it -- curl 10.2.30.101 # node 5
External App 
172.16.201.223:55807-->10.2.30.101:80
```

Use ```kubectl exec f5-tmm-fp7ng -n f5-bnk -c debug -it -- tcpdump -nnni 0.0:nnn host 10.2.30.101 # node5``` to verify the traffic is
arriving correctly via the VXLAN tunnel.

## Appendix:
### Reference to files used in this section

- [030-deploy-dpu-conf.sh](https://gitlab.com/etlawby/udf-cne/-/raw/main/bnk-2.0.0-ga/scripts/deploy/030-deploy-dpu-conf.sh)
- [test-app-dpu.yaml](https://gitlab.com/etlawby/udf-cne/-/raw/main/bnk-2.0.0-ga/test-app-dpu.yaml)


#
#### Navigation
ANNEX [index](ANNEX-00-index.md)  
Lab Guide [Table of Contents](00-overview.md)
