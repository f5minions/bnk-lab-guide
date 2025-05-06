# SPK / BNK / Titan

This blueprint is meant to be a starting point for setting up Titan in a UDF environment. The Kubernetes cluster is already configured, and a large portion of the cluster environment setup completed. The goal is to get the UDF to the point that we are ready to deploy configurations for practice labs. It is not there yet, but we will iterate to get as close as possible to the goal.

10.1.1.4	super jumphost - run kubectl as user "ubuntu" pass: "HelloUDF"
10.1.1.5	k8s-control
10.1.10.5
10..1.20.5
10.1.1.6 	k8s-worker1	- This is the DPU node
10.1.10.6
10.1.20.6
10.1.1.7	k8s-worker2 (Application workloads)
10.1.10.7
10.1.20.7
10.1.1.8	client1

Client and app:
client1 10.1.10.8 -->   10.1.10.100:80      

Install the yaml files in /home/ubuntu/udf/udf-titan on the **superjump** host


### Log into UDF host superjump

1. Add workstation SSH to UDF account if not already added:
    1. to get key:
    ```
    cat ~/.ssh/id_rsa.pub 
    ```
    1. In UDF interface:
        - left click on the user account icon in the upper right of the page
        Preferences > "+ CREATE SSH KEY"

1. Using the UDF interface, open an SSH connection to the Super Jumphost


