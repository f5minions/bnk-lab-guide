# Ingress

### Table of Contents
[Ingress Use-case(You are here)](#ingress)  
[Ingress Demo](demo/README.md)  
[Ingress Interactive lab](lab/README.md)  


In this section we are going to  demonstrate hot to configure Kubernetes and BIG-IP Next for Kubernetes to reverse proxy traffic from outside the Kubernetes cluster to application services running inside the cluster. 


### Start the UDF now if not already started.
UDF link: [SDE UDF Titan lab-base](https://udf.f5.com/b/a3b09330-04c3-4799-9fb4-5dd7d6ee65a5#documentation)

**Note:** It will take about 10 minutes to start.

#### UDF starting config
- K8s is already running with 1 control node and 2 workers.
  - k8s-control
  - k8s-worker1 (DPU node)
  - k8s-worker2 (application workloads)
  - Super Jumphost (administration host for cluster)
    - `kubectl` is installed on the Linux Super Jumphost.
     - See: `/home/ubuntu/udf/` for lab yaml files

![Ingress](../images/uc1/ingress-top-page-diagam-simple.png)  


Next: [Ingress Demo](demo/README.md)

Previous: [BIG-IP NEXT for Kubernetes, V2.0.0 UDF Lab Introduction-Overview (Top Page)](../README.md)
