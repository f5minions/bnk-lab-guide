# Titan upskilling using the GSLab Hardware

The GS lab team has procured 6 [Dell PowerEdge R760](https://www.dell.com/en-us/shop/ipovw/poweredge-r760) servers. Some of these servers should be available for checkout using the standard CheckOut Tool [(http://go/cot)](http://go/cot) after these trainings sessions are completed.

These servers have a number of network cards installed in addition to the NVIDIA DPU card.

- [Mellanox ConnectX-6 DX Dual Port](https://www.dell.com/en-us/shop/nvidia-connectx-6-dx-100gigabit-ethernet-card/apd/ab079026/wifi-and-networking)
- [BlueField-3 dual port](https://www.nvidia.com/en-us/networking/products/data-processing-unit/)
- [NVIDIA ConnectX-6](https://www.nvidia.com/en-in/networking/ethernet/connectx-6-lx/)
- [Open Compute Project (OCP) NIC 3.0](https://www.nvidia.com/en-in/networking/ethernet/connectx-6-lx/))

We are going to use port one on the **OCP** NIC for the server management connection.  We will also configure the **DPU** management interface on the BlueField-3 on the same management network. You will also use the **[iDRAC](https://www.dell.com/en-us/lp/dt/open-manage-idrac)** connection for Administration of the entire server, think BIOS updates and mounting OS images.  Here is a picture of the back of the server for reference.

![NVIDIA cards](./images/dell-r760-photo-back.png)

### Lab available for these upskilling sessions.

* [Use Case 1: Pre Requisites](../gslab/use-case1/lab/README.md)
* [Use Case 2: Prepare Kubernetes for Titan](../gslab/use-case2/lab/README.md)
* [Use Case 3: Install and Configure Titan](../gslab/use-case3/lab/README.md)
* [Use Case 4: Ingress with the F5 Gateway](../gslab/use-case4/lab/README.md)
* [Use Case 5: Egress with the F5 Gateway](../gslab/use-case5/lab/README.md)
* [Use Case 6: Logs, Configuration and QKview on Titan](../gslab/use-case6/lab/README.md)


-------------
#### Next:

[Use Case 1: Pre Requisites](../gslab/use-case1/lab/README.md)

[ Titan - Upskilling Home Page](../../README.md)

---
