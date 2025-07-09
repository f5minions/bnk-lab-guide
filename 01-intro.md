# 1. Lab Introduction

[Home page](00-overview.md)

<details>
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

[![CTF challenge](images/ctf.png)](https://ctf.secure-demo.net)<br>
**Challenges in this section: Challenge 1**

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

Run the following scripts to get the latest configuration files. This pulls updates to files in the udf-cne directory from a public repo in GitLab.

```bash
bash ~/udf-cne/reclone-repo.sh
```

#### Navigate to the lab YAML Files
The YAML configuration files for the lab are located on Jumphost in the path below:
```bash
cd ~/udf-cne/bnk-2.0.0-ga
```

### 1.3.2 Configure the Environment - scripted option

We will use a script to perform all the necessary pre-requistes so that you can go straight to deployment of BNK.
<b>This script performs the configurations detailed in Sections 1, 2 and 3 of this lab guide.</b>. 
This script calls multiple bash scripts which _alternatively_ can be run individually - refer below.


```bash
bash ~/udf-cne/bnk-2.0.0-ga/scripts/environment-deploy.sh
```

**IMPORTANT: If using this script, wait for it to complete, then jump _directly_ to [BNK deployment](04-bnk.md) (section 4)**


### 1.3.3 Configure the Environment - detailed option

If you do **not** use the script above, you must manually perform each step. Run the following scripts to configure the components in the lab.
After running these scripts, go to the initial [Kubernetes configuration](02-kubernetes.md) (section 2).

```bash
bash ~/udf-cne/bnk-2.0.0-ga/scripts/deploy/011-deploy-jumphost-conf.sh
bash ~/udf-cne/bnk-2.0.0-ga/scripts/deploy/012-deploy-client-conf.sh
bash ~/udf-cne/bnk-2.0.0-ga/scripts/deploy/013-deploy-router-conf.sh
bash ~/udf-cne/bnk-2.0.0-ga/scripts/deploy/014-deploy-host-conf.sh
```

Details of each script is below - view the scripts in ~/my-bnk/scripts/deploy if required.

<details markdown=1><summary>011-deploy-jumphost-conf.sh</summary>
- pulls secrets (f5 repo key, JWT token, TLS certs) from a private GitLab repo, using the JumpHost SSH key for Authentication. These secrets must be created if using these configurations outside of UDF.
- adds some aliases to the Jumphost. These are not required for the lab but may be useful when using this UDF deployment for additional testing.

</details>

<details markdown=1><summary>012-deploy-client-conf.sh</summary>
- Configures Networking on Client instance

</details>

<details markdown=1><summary>013-deploy-router-conf.sh</summary>
* Configures static routes on the Access Router<br>
* Traffic for the "red" namespace (i.e. 172.16.201.0/24) will use self-ip 10.2.201.201 as the next-hop. Typically, this is the TMM in "DPU 1" (i.e. Node 4)<br>
* Traffic for the "blue" namespace (i.e. 172.16.202.0/24) will use self-ip 10.2.202.202 as the next-hop. Typically, this is the TMM in "DPU 5" (i.e. Node 5)<br>
* Configures BGP and BFD. This uses ECMP to load-balance traffic across all TMMs.<br>
* BGP will not be used until dynamic routing is configured on the BNK instance<br>
* **Note:** static routes have priority over routes learned from BGP and need to be deleted when testing dynamic routing.

</details>

<details markdown=1><summary>014-deploy-host-conf.sh</summary>
- Configures NFS (Network File System) on Node 1 to be used for storage by BNK.

</details>


#
#### Navigation
Next: 2. [Kubernetes configuration](02-kubernetes.md)  
Lab Guide [Table of Contents](00-overview.md)


