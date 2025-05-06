# Logs, Configuration and QKview on Titan - Interactive lab

In this use case we are going to cover system logs and kubernetes logs.  We will also review some of the kubernetes managed configurations.  Finally we will cover how to enable QKView functionality, generate a QKview request, collect the output and delete the QKView tar ball from the kubernetes storage when done.

## Logs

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

### Kubernetes Logs

You can also find a lot of Titan related kubernetes logs.  Most pods have just one container but some have multiple logs.  In this case you can request logs from a specific container or request all the logs at once. You can request the logs by referencing the deployed POD name or using the daemon set or deployment name.  To simplify the examples we are using the daemonset and deployment names. However at times you may want to check the logs on a particular POD deployed as part of that deployment or daemonset and in that case you will need to use the dynamically generated POD name to find the logs.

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
kubectl logs deployments/f5-cne-controller | less
```

If you felt unsure of which of the 6 PODs to query you might all the logs from all containers, you can do this using **--all-containers**.

```bash
kubectl logs deployments/f5-cne-controller --all-containers | less
```

When there are license issues one of the impacts is the inability to create VLANS.  You may want to review the f5-lic-helper in the bnk-dpu-ingress POD for indications of any licensing issues.

```bash
kubectl logs deployments/f5-cne-controller -c f5-lic-helper | less
```

It is common to have issues with the networking and the **multus-shim**.  This is often manifest in
errors about problems with a sandbox creation and network connections.
If you issues where a multus pod isn't coming up, you'll need to delete the **multus-shim** located
at `/opt/cni/bin/multus-shim` on the host then restart the problematic pod. We've noticed this
behavior specific behavior happening on a setup like our environment specially when we restart the
host.

```bash
kubectl -n kube-system logs daemonsets/kube-multus-ds | less
```

The fix for these issues is often restarting multus, or deleting the multus shim on the node in question (/opt/bin/cni/multus-shim) and restart multus.

If there are issues creating virtual interfaces, scalable functions, or other SRVIOV related tasks you may want to review the logs in the sriov-device-plugin POD. You can also see the value for the **network-attachment-definition** the POD located in these logs too.  Problems with the syntax in this object can cause problems with the POD and related network interfaces.

```bash
kubectl -n kube-system logs daemonsets/kube-sriov-device-plugin | less
```

### Kubernetes Events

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

### Configuration files

You may at times want to review or even edit the running configuration for the SPK instance. In this lab environment we have called the instance **bnkgatewayclass-sample**. This can be accomplished using kubectl edit or get.

You can edit the configuration using **kubectl edit**.

```bash
 kubectl edit bnkgatewayclasses.k8s.f5.com bnkgatewayclass-sample
```

Confirming the nvidia interfaces defined in the network attachment definitions can be helpful.

```bash
kubectl get network-attachment-definitions.k8s.cni.cncf.io sf-external -o yaml
```

The order of the networks configured for TMM matters, it should be **external** and then **internal**.  You can view this configuration file directly using kubectl edit.

**NOTE:** You can only edit this if your **BNKGatewayClass** has `maintenanceMode` enabled.

```bash
kubectl edit daemonset/f5-tmm
```

## QKView

**qkview** is a diagnostic tool developed by F5 Networks. It is primarily used in conjunction with BIG-IP systems but it has been ported over to the Kubernetes based solutions that F5 is creating.  The implementation is different and the feature set is not always lined up with the traditional implementation but it is still used to collect a snapshot of the target in question.  When used with Titan that targe is a namespace and all the objects within that collection.

### Request a QKView

We can collect QKView by using the **cwcctl** utility. Take the following steps in order to do this.

Edit your **BNKGatewayClass** and put FLO in maintenance mode. 

```bash
kubectl edit bnkgatewayclasses.k8s.f5.com bnkgatewayclass-sample
```
 
Here is a snippet of what your config should look like is below.  You may need to remove the **{}** from **maintenanceMode** add a new line: **enabled: true**.

```shell
spec:
  advanced:
    cneController: {}
    cwc: {}
    demoMode: {}
    firewallACL: {}
    maintenanceMode: 
      enabled: true
    pseudoCNI:
```

![auth token](images/auth-token-value.png)

We will be using the **cwcctl** tool which is downloaded to the Super Jumphost. But if you need it,
you can expand the section below to get the URL for downloading this tool.

<details><summary>Downloading cwcctl</summary>

Now download **cwcctl** from artifactory.

```bash
sudo curl https://artifactory.f5net.com:443/artifactory/f5-mbip-generic/cwcctl/cwcctl-amd64-0.1.20 -o /bin/cwcctl
sudo chmod 755 /bin/cwcctl
/bin/cwcctl --help
```

</details>

Delete the following secrets.

```bash
kubectl -n f5-utils delete secrets cwc-license-certs
kubectl -n f5-utils delete secrets tls-cwc-cli
```

 Now Run `cwcctl` to create the **cwc-license-certs** and **tls-cwc-cli**

```bash
cwcctl pki mkcert -n f5-utils
kubectl get secrets -n f5-utils cwc-license-certs
kubectl get secrets -n f5-utils tls-cwc-cli
```

Remove the **token** key from the **cwc-auth-token** secret.

```bash
kubectl edit secret cwc-auth-token -n f5-utils
```

Find the token and remove it.  You can delete just the token or starting with **token:** line it seems to have the same effect.

```yaml
apiVersion: v1
kind: Secret
  data:
  token: TUl6d3RDV2ZQekdnZUdCTGxuNk5FUlBZL3M3T2FXQ3N1VzdhNG40dlJxcz0= <-- delete this
```

Next we will modify the **F5-spk-cwc** deployment and clear the value that represents **AUTH_TOKEN**. 

```bash
kubectl edit deployment.apps/f5-spk-cwc -n f5-utils
```

Remove the following values under AUTH_TOKEN.

```bash
- name: AUTH_TOKEN
  valueFrom:
  secretKeyRef:
  key: token
  name: cwc-auth-token
```

And replace them with **value: ""**


```bash
- name: AUTH_TOKEN
  value: ""
```

This will cause the **f5-spk-cwc** pod to restart. Wait until the second pod is back up and the
containers are fully running, it will be about a minute.

Now we want to label the pod created by the cwc deployment.  First we are going to create a variable for the POD based on the default app label.

```bash
kubectl get pods -l app=cwc -n f5-utils -o jsonpath={.items[0].metadata.name}
CWC_POD=$(kubectl get pods -l app=cwc -n f5-utils -o jsonpath={.items[0].metadata.name})
echo $CWC_POD
```

Now we can use that variable to label our POD.

```bash
kubectl -n f5-utils label pod $CWC_POD app.kubernetes.io/name=cwc
kubectl -n f5-utils get pods $CWC_POD --show-labels
```

<!-- However, if we delete the POD the next one will be missing the CWC label. To avoid this we can patch the deployment.  We can confirm the update by checking on the pod template labels.

```bash
kubectl -n f5-utils get deployment f5-spk-cwc -o jsonpath='{.spec.template.metadata.labels}'
kubectl patch deployment f5-spk-cwc --type='merge' -p '{"spec": {"template": {"metadata": {"labels": {"app.kubernetes.io/name": "cwc"}}}}}'
kubectl -n f5-utils get deployment f5-spk-cwc -o jsonpath='{.spec.template.metadata.labels}'
``` -->

Now we can create a QKView in the **f5-utils** namespace. It actually can be any namespace.

```bash
cwcctl qkview -n f5-utils create --for-namespace f5-utils
```

Output:

```bash
$ cwcctl qkview -n f5-utils create
ID: 809a54e1-acec-4f2f-aed2-3273dae6060f
Filename: hardcore_margulis
```

Use the **ID** from the previous step to look at the **qkview** status

```bash
cwcctl qkview -n f5-utils status 809a54e1-acec-4f2f-aed2-3273dae6060f
```

Once you have that, you can now download the QKView be the following command.

```bash
cwcctl qkview -n f5-utils pull -f qkview.tgf 809a54e1-acec-4f2f-aed2-3273dae6060f
```

You should now see a your downloaded **qkview.tgf** file, which can be untar'd

```bash
tar -xvf qkview.tgf
```

From here, you will see yaml information of all the pod.

```bash
ls qkview/filesystem/kube/v1/Event/f5-utils/ # Contains yaml configuration at all k8s Events
ls qkview/filesystem/kube/v1/Pod/f5-utils    # Contains yaml configuration of Pods in the f5-utils namespace
ls qkview/subpackages/                       # Contains each component's package as a tarball
ls qkview/manifest.json                      # The BNK manifest used for deployment
```

You can get QKViews from other namespaces as well. Now, run `cwcctl` to create **qkview** on
namespace: **reds**

```bash
/bin/cwcctl qkview -n f5-utils create --for-namespace red
```

Can repeat the steps from above to `pull` aka download the qkview.

## Resources

[Clouddocs: SPK LA QKView](https://clouddocs.f5.com/bigip-next-for-kubernetes/2.0.0-LA/spk-qkview-ihealth.html)


( Next: [TBD - time to explore what's new in the kubesphere ](https://landscape.cncf.io/))  
( Previous: [Use case5 lab ](../../use-case5/lab/README.md))  

___
End of Lab
___
