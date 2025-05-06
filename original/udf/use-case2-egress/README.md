# Egress Overview

The BIG-IP Next for Kubernetes F5SPKEgress Custom Resource (CR) facilitates egress connectivity for internal pods requiring access to external networks.

We will be learning about how to setup egress. Then you will setup egress and test it yourself. 

[Egress Demo](demo/README.md)  
[Egress Interactive lab](lab/README.md)  

![Egress Rocks!](../images/uc2/egress-overview-art.png)

#### Start the UDF

<details markdown=1>
<summary>UDF SDE Titan base-lab BP:</summary>
  
<!-- [SDE UDF Titan lab-base](https://udf.f5.com/b/a3b09330-04c3-4799-9fb4-5dd7d6ee65a5) -->

<a href="https://udf.f5.com/b/a3b09330-04c3-4799-9fb4-5dd7d6ee65a5" target="_blank" rel="noopener noreferrer">SDE UDF Titan lab-base</a>

Follow the link above, **deploy** and then **start** this Blueprint. Starting the lab can take approximately 10 minutes

<details markdown=1>
<summary>Access VMs in UDF via SSH from your local computer:</summary>
  
In your deployment enter **Components**(tab) > **Access**(dropdown) > **SSH**. 
>***Note:*** You have to add your public key to your UDF profile to SSH into UDF  
>For instructions on SSH from localhost to host in UDF see: <a href="https://help.udf.f5.com/en/articles/3347769-accessing-a-component-via-ssh" target="_blank" rel="noopener noreferrer">UDF Accessing a component via SSH</a>  
 
</details>

<details markdown=1>
<summary>Error:You don't have deployment resources available...</summary>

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


#### UDF starting config
- K8s is already running with one control node and two workers.
  - k8s-control
  - k8s-worker1 (DPU node)
  - k8s-worker2 (application workloads)
  - Super Jumphost (administration host for cluster) 
    - `kubectl` is installed on the Linux Super jumphost.  
     - See: /home/ubuntu/udf/ for lab yaml files  
     - Located in /home/ubuntu/udf/uc-files/, on Super Jumphost, you will find yaml and other related files


#### Site Navigation  
Next: [Use-case2-demo](demo/README.md)  
Top Page: [BIG-IP NEXT for Kubernetes, V2.0.0 UDF Lab Introduction-Overview](../README.md)

