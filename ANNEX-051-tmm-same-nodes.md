## ANNEX: Deploying Workloads on TMM nodes

TMM pods are typically deployed on different nodes to the application workloads - either as dedicated 
'infrastructure' worker nodes, or else deployed on DPUs.

It is possible to deploy workloads on the same node as TMM. In this case, connectivity must be
provisioned to allow the TMM internal interface to reach the host networking. This can be done
using an external switch. Alternatively, an additional **macvlan-host** interface can be created
on the host.

The networking configuration can be found at
[030-deploy-dpu-conf.sh](https://gitlab.com/etlawby/udf-cne/-/raw/main/bnk-2.0.0-ga/scripts/deploy/030-deploy-dpu-conf.sh)

```bash
# pre-requisite: 2.0.0-GA-EHF-1 is assumed to be deployed

#move red app to TMM nodes
kubectl apply -f ~/udf-cne/bnk-2.1.0-ga/test-app-dpu.yaml -n red
```
Use ```kubectl get pods -n red -o wide``` to confirm red application is no running only on the TMM nodes.

Use ```ssh client curl red.demo.net``` to verify the application is accessible via TMM on both local
and remote nodes.

## Appendix:
### Reference to files used in this section

- [030-deploy-dpu-conf.sh](https://gitlab.com/etlawby/udf-cne/-/raw/main/bnk-2.0.0-ga/scripts/deploy/030-deploy-dpu-conf.sh)
- [test-app-dpu.yaml](https://gitlab.com/etlawby/udf-cne/-/raw/main/bnk-2.0.0-ga/test-app-dpu.yaml)


#
#### Navigation
ANNEX [index](ANNEX-00-index.md)  
Lab Guide [Table of Contents](00-overview.md)
