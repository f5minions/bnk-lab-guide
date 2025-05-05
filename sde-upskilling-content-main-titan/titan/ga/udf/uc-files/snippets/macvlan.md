##### **What is Macvlan in Kubernetes or Networking?**

<details>  
<summary> Expand for more details on Macvlan </summary>
**Macvlan** (short for **MAC VLAN**) is a Linux kernel network device driver that allows you to assign multiple MAC addresses to a physical network interface. It is commonly used to create virtual network interfaces that connect containers or virtual machines directly to the underlying physical network, bypassing the host's network stack.

Using Macvlan, each container or pod gets its own unique **MAC address** and is treated as a separate device on the physical network. This means containers or pods can directly communicate with other devices in the network, just like standalone physical hosts, without routing or NAT.



### **How Does Macvlan Work?**
Macvlan is implemented as a network bridge but functions differently from conventional bridging. It essentially slices the physical network interface (NIC) into multiple virtual interfaces. Each virtual interface created with a Macvlan has:
- Its own unique **MAC address**.
- Direct connectivity to the external Layer 2 (Ethernet) network.

### **Key Features of Macvlan:**
- **Layer 2 Connectivity**: Containers/pods can directly communicate with other devices in the external network at Layer 2 (Ethernet) without going through NAT.
- **Efficient Performance**: Since it bypasses the host's network stack, packets are directly delivered between the physical NIC and the virtual interface, reducing overhead and improving throughput.
- **Isolation**: Creates isolated virtual networks by assigning unique MAC addresses to each container.
- **Multiple Subnet Support**: You can configure different IP ranges (subnets) for different Macvlan interfaces.


### **Macvlan in Kubernetes CNI**
In Kubernetes, Macvlan can be used as a Container Network Interface (CNI) plugin to provide pods with direct access to the physical network. When configured, each pod gets its own unique IP address (and optionally, a MAC address) from the physical network, making it appear as a device directly connected to the external network.  

</details>

