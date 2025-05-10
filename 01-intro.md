# 1. BNK Introduction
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

## Introduction


In this document, we demonstrate how to configure **Big-IP for Kubernetes 2.0** to handle ingress traffic. Here, BNK will be configured to behave as a reverse proxy, load-balancing traffic from external clients to services within the Kubernetes cluster.

#### Start the UDF

<details markdown=1>
<summary>Expand: BNK lab blueprint:</summary>

[EMEA UDF BNK lab](https://udf.f5.com/b/3f0450b2-509d-4844-820b-72222208ea35)

Follow the link above, **deploy** and then **start** this Blueprint. Starting the lab can take approximately 10 minutes

<details markdown=1>
<summary>Expand: Access VMs in UDF via SSH from your local computer:</summary>

In your deployment enter **Components**(tab) > **Access**(dropdown) > **SSH**.
>***Note:*** You have to add your public key to your UDF profile to SSH into UDF
>For instructions on SSH from localhost to host in UDF see:  [UDF Accessing a component via SSH](https://help.udf.f5.com/en/articles/3347769-accessing-a-component-via-ssh)
</details>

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

</details>


## Table of Contents


[Start the UDF](#start-the-udf)  

1. [Introduction](#1-introduction)  

2. [Main Configuration Kubernetes Objects](#2-main-configuration-kubernetes-objects)  

3. [Lab Steps](#3-lab-steps)  
 
4. [Tcpdump TMM Pod Debug Container](#4-tcpdump-tmm-pod-debug-container)  

5. [Use bdt_cli Route](#5-use-bdt_cli-route-to-view-route-changes-related-to-application-pods)  

6. [Watch F5-CNE-Controller Logs During App Scale](#6-watch-f5-cne-controller-logs-during-application-scale)  

7. [Watch Stats Using Large Amounts of Requests](#7-watching-stats-using-large-amount-of-requests)  

[Appendix](#appendix)  
   10.1 [Reference to YAML Files](#a-reference-to-yaml-files-used-in-use-case1)  
   10.2 [Site Navigation](#site-navigation)  


## 1. Introduction

In this interactive lab, you configure **BIG-IP NEXT for Kubernetes, V2.0.0** to handle ingress traffic, just like in the previous demo. The **BIG-IP NEXT for Kubernetes, V2.0.0 (BNK)** will be configured as a reverse proxy, load-balancing traffic from external clients to services within a namespace in the Kubernetes cluster.

![BNK Ingress Lab High-Level](images/ingress-interactive-hi-level.png)  

## 2. Main Configuration Kubernetes Objects

### 2.1 What We Will Do
The following components will be configured:
1. **NetworkAttachmentDefinition**: Attach **outside** and **inside** networks to the **t5-tmm** pods.
1. **BNKGatewayClass**: Deploy BNK 2.0 through the F5 Lifecycle Operator (FLO).
4. **Application**: Deploy an app in the "red" namespace.
5. **Test Traffic**: Test outside client-to-pod connectivity.


## 3. Lab Steps

### 3.1 Log into UDF Host Jumphost

#### Setup Instructions
1. Access the UDF Lab:
   [EMEA UDF BNK lab](https://udf.f5.com/b/3f0450b2-509d-4844-820b-72222208ea35)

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


### **Important:**  If using WebShell, `su` into the "ubuntu" user:
```bash
su -l ubuntu
```

#### Navigate to the lab YAML Files
The YAML files for the interactive lab are located on Jumphost in the path below:
```bash
cd 
```

&nbsp;
&nbsp;


#### To clean up from the use-case1 demo
<details markdown=1>
<summary>Expand: On Jumphost, run commands to clean up the previous configuration.</summary>

```bash
kubectl delete -f bnk-gatewayclass.yaml
kubectl delete -f red-app-gateway.yaml
kubectl delete -f red-app.yaml
kubectl delete -f vlan.yaml
kubectl delete -f network-attachments.yaml
kubectl delete ns red
```

</details>



#### To clean up from this lab or start over
<details markdown=1>
<summary>Expand: On Jumphost, run commands to clean up the previous configuration.</summary>


#
#### Navigation
Next: 2. [Kubernetes configuration](02-kubernetes.md)  
Lab Guide [Table of Contents](00-overview.md)


