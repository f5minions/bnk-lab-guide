# 3. Configure DPU Networking
[Home page](../README.md)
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
9. Troubleshooting<br>
10. Analytics
</details>

## DPU Deployment
In production deployments, the BNK dataplane (TMM pods) run on ARM cores on the Nvidia Bluefield-3 DPU cards. Each DPU card is configured as an separate Kubernetes Node and attached to the cluster. The DPU interfaces to the CPUs within the server over the PCIe bus

In this lab, we will simulate the DPU cards by deploying additional Ubuntu instances. A GRE tunnel is configured to represent the PCIe bus.

Run the following Bash script configures the required networking from the Jumphost. 
```bash
bash ~/my-bnk/create-internal-links.sh
``` 


#
#### Navigation
Next: 4. [BNK deployment](04-bnk/README.md)  
Lab Guide [Table of Contents](../README.md)