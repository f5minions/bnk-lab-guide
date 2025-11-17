# 12. Additional Tools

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
12. [Additional Tools](12-tools.md)<br>
</details>

* CNE-tools
* BNKboard

## 12.1 Install CNE-Tools

CNE-tools is a collection of scripts which can simplify basic operations when using BNK. 
Install the latest version of CNE-tools: 
```bash
source <(curl -fsSL https://gitlab.com/etlawby/udf-cne/-/raw/main/cne-tools/install.sh)
```

### 12.1.1 Explore CNE-Tools


Experiment with the commands installed. You can view the available commands with
```bash
cne-tools show
```

![cne-tools show](images/cne-tools-show.png)

Command examples:
* cne-version --details
* watch cne-gw
* cne-cr --help
* cne-cr k8s.f5net.com --verbose

![cne-gw](images/cne-tools-cne-gw.png)


## 12.2 Install BNK Board

BNK-board is a comprehensive web-based GUI dashboard created by Paolo Di Liberto. It is designed to monitor F5 BNK Gateway/Listeners, 
Egress and associated FW Policies. It provides an intuitive interface to show BNK configurations, 
Gateway resources, and security policies without needing to interact directly with kubectl commands.

See [https://github.com/pdiliberto/bnkboard](https://github.com/pdiliberto/bnkboard) for more details.

Clone the repo to install BNK Board:

```bash
cd ~
git clone https://github.com/pdiliberto/bnkboard.git
```

Then install BNK Board with docker:

```bash
cd ~/bnkboard
docker compose version # check docker is installed
docker compose up --build -d
```


### 12.2.1 Add UDF Access Method

From the UDF UI, add an _Access Method_ to the _Jumphost_ to allow access via a web browser.

![BNKboard Access Method](images/bnkboard-access.png)

Use the following configuration:
* Name: _BNKboard_
* Protocol: _HTTPS_
* Instance: _10.1.1.6_
* Port: _8080_

Save the configuration, then access BNKboard using the button in UDF.

### 12.2.2 Explore BNK Board

Login to BNKboard with the credentials _admin/ilovebnk_ and the explore the interface.

![BNKboard](images/bnkboard-overview.png)


## Appendix:
### Reference to files used in this section

- [CNE-tools repo](https://gitlab.com/etlawby/udf-cne/-/tree/main/cne-tools)
- [BNKboard repo](https://github.com/pdiliberto/bnkboard.git)


#### Navigation
Next: 9. [Analytics](09-analytics.md)  
Lab Guide [Table of Contents](00-overview.md)
