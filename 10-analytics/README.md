Explore BIG-IP Next telemetry through Grafana¶

We will access the deployed Grafana web user interface through the link provided as part of the lab. Open a browser to your lab Grafana URL.

../../_images/GrafanaLogin.png
The default credentials are:

username: admin password: admin

You will be prompted to change the password. Go ahead and do that or Skip it.

Navigate to Dashboard and then load the F5 BNK Dashboard. You will see there are some example Visualization defined for TMM (data path), ACLs, and then per Red and Blue tenants.

You’ve already seen the commands to generate traffic which ingresses and egress Red and Blue tenants.

See if you can use docker exec to generate traffic from the infra-client-1 ingressing the cluster to your red (http://198.19.19.100/txt) or blue (http://198.20.20.100/txt) virtual servers. Observe their traffic visualizations.

See if you can use kubectl exec to generate traffic from the ‘red’ and ‘blue’ pods to your egressing towards your infra-client-1 (http:/http://198.51.100.100/txt) web services. Observe their traffic visualizations.

In our lab we demonstrated a few things:

Kubernetes cluster concepts and details which make BIG-IP Next for Kubernetes valuable

How BIG-IP Next for Kubernetes is installed and works with the infrastructure and services

How Kubernetes workloads deployed in Kubernetes namespace tenants get BIG-IP Next for Kubernetes application delivery and security for both ingress and egress traffic.

