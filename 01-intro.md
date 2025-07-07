# 1. Lab Introduction
[Home page](00-overview.md)

## 📘 EMEA UDF Lab Guide (BIG-IP Next for Kubernetes)

> 👇 Expand this section to view the full lab guide.

---

### **BIG-IP Next for Kubernetes (BNK)**  
#### **EMEA UDF Lab Guide**

1. [Lab Introduction](01-intro.md)  
2. [Kubernetes configuration](02-kubernetes.md)  
3. [DPU configuration](03-dpu.md)  
4. [BNK deployment](04-bnk.md)  
5. [L4 Ingress](05-ingress.md)  
6. [HTTP Ingress](06-http-ingress.md)  
7. [Egress](07-egress.md)  
8. [BGP Routing](08-routing.md)  
9. [Firewall](09-firewall.md)  
10. [Analytics](10-analytics.md)  
11. [Troubleshooting](11-troubleshooting.md)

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

<details>
<summary>SECTION SUMMARY</summary>
1. Introduction<br>
    - start lab<br><br>  
    - lab-script.sh - client, router config<br>
    - bash 010-deploy-jumphost-conf.sh
    - bash 020-deploy-client-conf.sh
    - NFS
2. Kubernetes configuration<br>
    - label nodes
    - deploy Cert Manager<br><br> 
3. DPU configuration<br>
    030 --> bash ~/udf-cne/bnk-2.0.0-ga/create-internal-links.sh
    - set up DPU networking<br><br>
4. BNK deployment<br>
    - Deploy FLO<br>
    - Deploy BNKgateway class<br><br>
5. L4 Ingress<br>
    - Deploy Red Gateway, App<br><br>
6. HTTP Ingress<br>
    - Deploy Blue gateway, App<br><br>
7. Egress<br>
    - Deploy egress, SNAT<br><br>
8. BGP Routing<br>
    - Deploy Zebos<br><br>
9. Analytics<br>
    - Deploy Prometheus, Grafana<br><br>
10. Troubleshooting<br>
    - QKView<br>
    - Logs<br><br>

</details>

## 1.1 Overview

In these labs, we will demonstrate how to configure **Big-IP for Kubernetes 2.0.0 GA** to handle ingress and egress traffic. BNK will be configured to behave as a full proxy, load-balancing traffic from external clients to services within the Kubernetes cluster.

## 1.2 Prerequisites for labs

### 1.2.1 Start the UDF
BNK K8s lab blueprint :
[EMEA UDF BNK lab](https://udf.f5.com/b/3f0450b2-509d-4844-820b-72222208ea35)

Follow the link above, deploy, and then start this Blueprint. Starting the lab can take approximately 10 minutes.

### 1.2.2 UDF Environment
![lab diagram](images/lab-diagram.png)



<details markdown=1>
<summary>Expand: Error:You don't have deployment resources available...</summary>

##### Note on UDF Group Limits:
If you encounter an error saying, **"You don't have deployment resources available to you in this group. Contact a group manager or UDF administrator if you need to create a deployment in this group,"** follow these steps:

###### Finding if Your Group Has a Manager:
*Note: that not all groups have managers.*
1. Click on the "People" tab in the left sidebar.
1. Type your own name in the search bar.
1. Click "Details" on your record to see which groups you belong to.
1. Click "Details" on a group to view its information page.
1. On the group's information page, check the "Managers" tab to see the managers.
1. If there is a manager, ask them to make adjustments to your limits.
1. If your group does not have a manager, proceed to the next section.

##### Requesting Resources for Groups Without Managers:
*Note: The chat service is monitored from 8:00 AM to 5:00 PM Pacific Time.*
- Contact us via this chat for the fastest way to get resources.
- Provide a list of user emails.
- It helps if these users have signed in at least once at [https://udf.f5.com](https://udf.f5.com) using the "F5 Employees / Contractors" button.
- If users haven't signed in ahead of time and need more resources, they can click on this chat bubble to request them.
</details>


#### 1.2.2.1 Preinstalled components

The lab includes a pre-build Kubernetes cluster.

Check this cluster is working correctly before proceeding.

```bash
kubectl get nodes
```

**If any nodes are 'Not Ready' refer to section 2.1.1 before preceeding**

<details markdown="1">
<summary>Expand: Expand to see the components of the lab that have bee pre-configured.</summary>

The lab blueprint includes a Kubernetes cluster that has been deployed with the default settings, with the addition of Multus.

- Container Network Interface [CNI](https://www.cni.dev/) plugins
    - [Calico](https://docs.tigera.io/calico/latest/about) to handle the default k8s networking
- Container Network Interface (CNI)) - [Multus](https://github.com/k8snetworkplumbingwg/multus-cni/blob/master.md) installed to allow multiple interfaces to pods



1. Patch `felixconfiguration` to configure Calico CNI to allow VXLAN from **f5-tmm** exposed self-ips:  

    ```bash
    kubectl patch felixconfiguration default --type='merge' -p='{"spec": {"externalNodesList": ["10.1.20.201"]}}'
    ```

    - [Calico](https://docs.tigera.io/calico/latest/about) and [Multus](https://github.com/k8snetworkplumbingwg/multus-cni) are installed
</details>


### 1.2.3 Capture the Flag

In another browser window, connect to the **Capture the Flag** challenge for various questions as you progress through the labs.  

```bash
https://ctf.secure-demo.net
```

**Please request a user-name and password if you have not been provide with one**

## 1.3 Lab Environment Configuration

### 1.3.1 Log into UDF Host Jumphost

#### Setup Instructions
1. Access the UDF Lab:
   [EMEA UDF BNK lab](https://udf.f5.com/b/3f0450b2-509d-4844-820b-72222208ea35)

<details markdown=1>
<summary>Expand: Access VMs in UDF via SSH from your local computer:</summary>

In your deployment enter **Components**(tab) > **Access**(dropdown) > **SSH**.
>***Note:*** You have to add your public key to your UDF profile to SSH into UDF
>For instructions on SSH from localhost to host in UDF see:  [UDF Accessing a component via SSH](https://help.udf.f5.com/en/articles/3347769-accessing-a-component-via-ssh)
</details>

<details markdown=1>
<summary>Expand: Configure SSH-key auth to hosts in UDF</summary>

 Add your workstation's SSH public key to UDF if not already done:

   ```bash
   cat ~/.ssh/id_rsa.pub
   ```

   1. On UDF interface:
      - Click the user account icon (top-right corner).
      - Navigate to `Preferences > "+ CREATE SSH KEY"`.
</details>

2. SSH into the **Jumphost** using the UDF interface.


**Important:**  If using WebShell, make sure you are logged in as "ubuntu" and not "root". If necessary `su` into the "ubuntu" user:
```bash
su -l ubuntu
```



### 1.3.2 Configure the Environment

Run the following scripts to get the latest configuration files. This pulls updates to files in the udf-cne directory from a public repo in GitLab.

```bash
bash ~/udf-cne/reclone-repo.sh
```

These labs includes details on configuring the Kubernetes environment to enable BNK to be deployed. If you just want to jump straight to deploying BNK, run the following script to configure the environment. <b>This performs the configurations detailed in Sections 1, 2 and 3 of this lab guide.</b>


```bash
bash ~/udf-cne/bnk-2.0.0-ga/scripts/environment-deploy.sh
```

**If using this script, wait for it to complete, then jump directly to [BNK deployment](04-bnk.md) (section 4)**

The above script calls multiple bash scripts, shown below. See the links below if more details are required for each script. View the scripts in ~/my-bnk/scripts/deploy if required.

<details markdown=1><summary>011-deploy-jumphost-conf.sh</summary>
- pulls secrets (f5 repo key, JWT token, TLS certs) from a private GitLab repo, using the JumpHost SSH key for Authentication. These secrets must be created if using these configurations outside of UDF.
- adds some aliases to the Jumphost. These are not required for the lab but may be useful when using this UDF deployment for additional testing.

</details>

<details markdown=1><summary>012-deploy-client-conf.sh</summary>
- Configures Networking on Client instance

</details>

<details markdown=1><summary>013-deploy-router-conf.sh</summary>
* Configures static routes on the Access Router<br>
* Traffic foe the "red" namespace (i.e. 172.16.201.0/24) will use self-ip 10.2.201.201 as the next-hop. Typically, this is the TMM in "DPU 1" (i.e. Node 4)<br>
* Traffic foe the "blue" namespace (i.e. 172.16.202.0/24) will use self-ip 10.2.202.202 as the next-hop. Typically, this is the TMM in "DPU 5" (i.e. Node 5)<br>
* Configures BGP and BFD. This uses ECMP to load-balance traffic across all TMMs.<br>
* BGP will not be used until dynamic routing is configured on the BNK instance<br>
* **Note:** static routes have priority over routes learned from BGP and need to be deleted when testing dynamic routing.

</details>

<details markdown=1><summary>014-deploy-host-conf.sh</summary>
- Configures NFS (Network File System) on Node 1 to be used for storage by BNK.

</details>


#### Navigate to the lab YAML Files
The YAML configuration files for the lab are located on Jumphost in the path below:
```bash
cd ~/udf-cne/bnk-2.0.0-ga
```

#
#### Navigation
Next: 2. [Kubernetes configuration](02-kubernetes.md)  
Lab Guide [Table of Contents](00-overview.md)


