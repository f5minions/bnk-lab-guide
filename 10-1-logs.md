# 10.1 Logs and Configuration

In this lab we are going to cover system logs and kubernetes logs.  We will also review some of the kubernetes managed configurations.  Finally we will cover how to enable QKView functionality, generate a QKview request, collect the output and delete the QKView tarball from the kubernetes storage when done.

## 10.1.1 Logs

There are system log and kubernetes logs available.  When looking at system logs you might consider checking the host for possible systemd units of interest. You may review kubernetes logs when you are looking for more detailed object issues or runtime problems.  However, these can also show up in the system logs.

### Systemd logs

In this example we are looking for any systemd units for a wide range of services but we will likely only find, containerd, rdma-nndd and kubelet on our GSlab hardware.  Keep in mind that you may need to pull these logs from a number of systems.  The Blue Field 3 card is an independent server so you should log in there and discover which systemd units are available there too.

```bash
systemctl list-units --type=service |grep -Ei 'kube|container|blue|rdma|docker|cri|runc|flannel|cni|calico|weave|etcd'
```

When searching the logs you list the unit using **-u** to identify the service, **--no-pager** to stream all the content at once and avoid truncating content.  Then pass it to less for navigation and searching.

```bash
sudo journalctl -u kubelet --no-pager | less
```

You can also view the last hour of logs, all logs since yesterday or set a number of lines to view.

```bash
sudo journalctl -u  kubelet  --since "1 hour ago" | less
sudo journalctl -u  kubelet  --since yesterday --no-pager | less
```

Limit to a set number of lines.

```bash
sudo journalctl -u  kubelet --no-pager -n 200 | less
```

#### Kubernetes Logs

You can also find a lot of BNK related kubernetes logs.  Most pods have just one container but some have multiple logs.  In this case you can request logs from a specific container or request all the logs at once. You can request the logs by referencing the deployed POD name or using the daemon set or deployment name.  To simplify the examples we are using the daemonset and deployment names. However at times you may want to check the logs on a particular POD deployed as part of that deployment or daemonset and in that case you will need to use the dynamically generated POD name to find the logs.

The CSRC (Calico Static Route Configuration) pod manages the VXLAN configurations.  If you notice that your IP rules are missing or not cleaned up sometimes this can be resolved by restarting the CSRC pod on the node in question.

```bash
kubectl -n f5-utils logs daemonsets/f5-spk-csrc
```

Now scale your nginx deployment up and monitor the csrc logs to see the updates.  Notice the new IP rules added.

```bash
ip rule show
kubectl scale deployment -n red nginx-deployment --replicas=3
kubectl -n red get pods -owide
kubectl -n f5-utils logs daemonsets/f5-spk-csrc
ip rule show
```

If you are looking for logs related to the Kubernetes API you might review the logs found in the **f5-cne-controller** POD.

```bash
kubectl logs deployments/f5-cne-controller -n f5-bnk | less
```

You can get a list of container names within a deployment or pod by using one of the lines below.

```bash
# For container names within a pod
kubectl get f5-tmm-xxxx -o jsonpath='{.spec.containers[*].name}{"\n"}'

# For container names within a deployment
kubectl get daemonsets.apps/<name> -o jsonpath='{.spec.template.spec.containers[*].name}{"\n"}' 
```

If you felt unsure of which of the pods to query you might all the logs from all containers, you can do this using **--all-containers**.

```bash
kubectl logs deployments/f5-cne-controller --all-containers -n f5-bnk | less
```

When there are license issues one of the impacts is the inability to create VLANS.  You may want to review the f5-lic-helper in the f5-cne-controller POD for indications of any licensing issues.

```bash
kubectl logs deployments/f5-cne-controller -c f5-lic-helper -n f5-bnk | less
```

It is common to have issues with the networking and the **multus-shim**.  This is often manifest in
errors about problems with a sandbox creation and network connections.
If you encounter issues where a multus pod isn't coming up, you'll need to delete the **multus-shim** located
at `/opt/cni/bin/multus-shim` on the host then restart the problematic pod. We've noticed this
specific behavior happening in our environment especially when we restart the host.

```bash
kubectl -n kube-system logs daemonsets/kube-multus-ds | less
```

The fix for these issues is often restarting multus, or deleting the multus shim on the node in question (/opt/bin/cni/multus-shim) and restart multus.

If there are issues creating virtual interfaces, scalable functions, or other SRVIOV related tasks you may want to review the logs in the sriov-device-plugin POD. You can also see the value for the **network-attachment-definition** the POD located in these logs too.  Problems with the syntax in this object can cause problems with the POD and related network interfaces.

```bash
kubectl -n kube-system logs daemonsets/kube-sriov-device-plugin | less
```

### 10.1.2 Kubernetes Events

Events are system-generated records of state changes or significant occurrences in the cluster.  The events come mostly from Kubernetes controllers like the Scheduler, Kubelet, Deployment controller, etc.  The purpose of the events is to give a high-level view of what is happening with the objects.  However, these events are often not sorted by the time and rather by when they were inserted into the etcd database.  We are able to change the output of the events when printed to screen.  In an earlier lab we showed how to create a variable for sort by time.  We can also sort by lastTimeStamp which at times be a better reflection of when an event actually occurred.

```bash
export sbat='--sort-by.lastTimestamp'
```

Kubernetes Logs are the output generated by applications and system components Pods, containers, Kubelet, Controller Manager, etc.  This come from the stdout/stderr streams of containers or components and these are typically more helpful when debug application behavior and looking for detailed runtime information.

Here are some tips on gathering events.

You can use the describe directive to see events related to a object such as a node or pod. The events are listed at the bottom of the output.

```bash
kubectl describe node $HOSTNAME
kubectl -n red describe deployments.apps nginx-deployment
```

You can also review all the events in the cluster and sort is by Creation Time or Last Time stamp.

```bash
kubectl get events -A --sort-by=.metadata.creationTimestamp
kubectl get events -A --sort-by=.lastTimestamp
```

### 10.1.3 Configuration files

You may at times want to review or even edit the running configuration for the SPK instance. In this lab environment we have called the instance **my-bnkgatewayclass**. This can be accomplished using kubectl edit or get.

You can edit the configuration using **kubectl edit**.

```bash
 kubectl edit bnkgatewayclasses.k8s.f5.com my-bnkgatewayclass -n f5-bnk
```

Confirming the interfaces defined in the network attachment definitions can be helpful.

```bash
kubectl get network-attachment-definitions.k8s.cni.cncf.io external -n f5-bnk -o yaml
```

The order of the networks configured for TMM matters, it should be **external** and then **internal**.  You can view this configuration file directly using kubectl edit.

**NOTE:** You can only edit this if your **BNKGatewayClass** has `maintenanceMode` enabled.

```bash
kubectl edit daemonset/f5-tmm -n f5-bnk
```  

#### Navigation
Up: 10. [Troubleshooting](../10-troubleshooting.md)  
Lab Guide [Table of Contents](00-overview.md)

