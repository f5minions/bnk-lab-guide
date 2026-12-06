## ANNEX: iRules in 2.0.0-GA-EHF-1

In BNK, v2.1.0, it will be possible to attach iRules to BNK Gateways. This section uses a preview release to demonstrate the iRules functions 
and so some additional commands are required to upgrade the BNK deployment. These will not be required in the future.

First, deploy the Engineering Hotfix (EHF) build,

```bash
# deploy 2.0.0-GA-EHF-1
kubectl apply -f far-secret-ehf.yaml -n f5-bnk
kubectl apply -f far-secret-ehf.yaml -n f5-utils
cp bnk-gatewayclass-EHF.yaml bnk-gatewayclass.yaml
kubectl apply -f bnk-gatewayclass.yaml -n f5-bnk
```

Then, restart the existing gateway so that it is deployed with the new configuration:

```bash
kubectl delete -f blue-app-http-gateway.yaml
kubectl apply -f blue-app-http-gateway.yaml
```

The Gateway configuration includes annotations to attach an iRules. The iRule below performs some basic HTTP Header Enrichment.
```bash
# test the service without iRule
ssh client curl blue.demo.net

kubectl apply -f irule.yaml -n f5-bnk # applied to the gateway namespace

# test the service with iRule
ssh client curl blue.demo.net
```


## Appendix:
### Reference to YAML files used in this section

- [blue-app-http-gateway.yaml](https://gitlab.com/etlawby/udf-cne/-/raw/main/bnk-2.0.0-ga/blue-app-http-gateway.yaml)
- [irule.yaml](https://gitlab.com/etlawby/udf-cne/-/raw/main/bnk-2.0.0-ga/irule.yaml)

#
#### Navigation
ANNEX [index](ANNEX-00-index.md)  
Lab Guide [Table of Contents](00-overview.md)