# 11.2 QKview

We will cover how to enable QKView functionality, generate a QKview request, collect the output and
delete the QKView tarball from the kubernetes storage when done.

**qkview** is a diagnostic API developed by F5 Networks. It is primarily used in conjunction with
BIG-IP systems but it has been ported over to the Kubernetes based solutions that F5 is creating.
The implementation is different and the feature set is not always lined up with the traditional
implementation but it is still used to collect a snapshot of the target in question.

The QKView API is on the **f5-spk-cwc** pod so we will be making API calls to this service when
we are working with QKView.

![QKView API](images/qkview.png)

* The API is exposed via a **NodePort**
* The endpoint **f5-spk-cwc.f5-utils** is used.
  - An entry is added to `/etc/hosts` so that endpoint resolves to one of the k8s nodes.

## 11.2.1 Request a QKView

We can collect QKView by using the API. We will be using `curl` in the example here.

We will be referencing the [QKView](https://clouddocs.f5.com/products/bigip-next/mgmt-api/latest/ApiReferences/bigip_public_api_ref/r_spk_qkview.html)
API for the steps below.

We are also able to collect logs from BNK container or pods. In order to do this, you must be sure
to enable telemetry located in BNKGatewayClass. A snippet of the config is shown below.

```yaml
apiVersion: k8s.f5.com/v1
kind: BNKGatewayClass
spec:
  telemetry:
    loggingSubsystem:
      enabled: true
    metricSubsystem:
      enabled: true
```

This wil result in two things:
1. A **fluentbit** container running in each BNK pod
1. A **toda-fluentd** pod running in the **f5-utils** namespace.

Now, let's go ahead and bring up this BNK environment from the **Jumphost**. The remaining
portions of this lab is completed on the the **Jumphost**.

Wait until BNK Pods are up and *Running*. And we can start the QKView process.

1. We will be using certificates generated during the CWC steps where you ran the `gen_cert.sh` script.
This was already completed in your UDF environment so we do not need to redo this.
In this lab, we've moved the certificates of interest to `/home/ubuntu/udf-cne/bnk-2.0.0-ga/`. If you need
to get them for your own system, navigate to the directory where you ran that script.
The certificates required are:
    * Client Certificate: api-server-secrets/ssl/client/certs/client_certificate.pem
    * Client Key: api-server-secrets/ssl/client/secrets/client_key.pem
    * CA Certificate: api-server-secrets/ssl/ca/certs/ca_certificate.pem

1. Get your **Admin Token** by running the following command.

    ```bash
    kubectl get secret cwc-auth-token -n f5-utils -o jsonpath="{.data.token}" | base64 --decode; echo ""
    export ADMIN_TOKEN=$(kubectl get secret cwc-auth-token -n f5-utils -o jsonpath="{.data.token}" | base64 --decode)
    ```

1. Now lets do a sanity check by running the following API call to CWC, On **Jumphost**.

    ```bash
    curl \
      --cert /home/ubuntu/udf-cne/bnk-2.0.0-ga/api-server-secrets/ssl/client/certs/client_certificate.pem \
      --key /home/ubuntu/udf-cne/bnk-2.0.0-ga/api-server-secrets/ssl/client/secrets/client_key.pem \
      --cacert /home/ubuntu/udf-cne/bnk-2.0.0-ga/api-server-secrets/ssl/ca/certs/ca_certificate.pem \
      -H "Authorization: Bearer $ADMIN_TOKEN" \
      https://f5-spk-cwc.f5-utils:30881/status | jq
    ```

    **NOTE:** If you encounter an error, wait about a minute and try again. The API might not be
    ready yet.

    <details markdown=1><summary>Example output</summary>

    ```bash
    ubuntu@jumphost:~/udf-cne/bnk-2.0.0-ga$ curl --cert /home/ubuntu/udf-cne/bnk-2.0.0-ga/api-server-secrets/ssl/client/certs/client_certificate.pem \
      --key /home/ubuntu/udf-cne/bnk-2.0.0-ga/api-server-secrets/ssl/client/secrets/client_key.pem  --cacert /home/ubuntu/udf-cne/bnk-2.0.0-ga/api-server-secrets/ssl/ca/certs/ca_certificate.pem \
      -H "Authorization: Bearer $ADMIN_TOKEN"  https://f5-spk-cwc.f5-utils:30881/status | jq
    {
      "Status": {
        "ClusterDetails": {
          "Name": "My Cluster"
        },
        "LicenseDetails": {
          "DigitalAssetID": "9967008a-e8c2-4517-a447-bfad36e6c5b8",
          "EntitlementType": "paid",
          "LicenseExpiryDate": "2025-05-12T00:00:00Z",
          "LicenseExpiryInDays": "21"
        },
        "LicenseStatus": {
          "State": "Verification Complete"
        }
      },
      "TelemetryStatus": {
        "NextReport": {
          "StartDate": "2025-04-17 16:16:29 +0000 UTC",
          "EndDate": "2025-04-30 16:16:29 +0000 UTC",
          "State": "Telemetry In Progress"
        }
      }
    }
    ```

    
</details>

1. Now lets go ahead and create a QKView via the API.
    ```bash
    curl \
      --cert /home/ubuntu/udf-cne/bnk-2.0.0-ga/api-server-secrets/ssl/client/certs/client_certificate.pem \
      --key /home/ubuntu/udf-cne/bnk-2.0.0-ga/api-server-secrets/ssl/client/secrets/client_key.pem \
      --cacert /home/ubuntu/udf-cne/bnk-2.0.0-ga/api-server-secrets/ssl/ca/certs/ca_certificate.pem \
      -H "Authorization: Bearer $ADMIN_TOKEN" \
      -X POST \
      https://f5-spk-cwc.f5-utils:30881/v1/qkview
    ```

    Your output should look like the following:
    ```bash
    ubuntu@jumphost:~/udf-cne/bnk-2.0.0-ga$ curl --cert  /home/ubuntu/udf-cne/bnk-2.0.0-ga/api-server-secrets/ssl/client/certs/client_certificate.pem --key /home/ubuntu/udf-cne/bnk-2.0.0-ga/api-server-secrets/ssl/client/secrets/client_key.pem  --cacert /home/ubuntu/udf-cne/bnk-2.0.0-ga/api-server-secrets/ssl/ca/certs/ca_certificate.pem -H "Authorization: Bearer $ADMIN_TOKEN" -X POST https://f5-spk-cwc.f5-utils:30881/v1/qkview
    {"id":"b011c5e2-c911-4d90-b487-63cb98e69b38", "filename":"b011c5e2-c911-4d90-b487-63cb98e69b38"}
    ```

1. Manually save the *id* to a variable for later use.

    ```bash
    export qkview_id=<ID_VALUE>
    ```

1. You can get status details by using the **id** from the response. If there are any failures when
collecting the **qkview**, you will see those messages in the response. 

    ```bash
    curl \
      --cert /home/ubuntu/udf-cne/bnk-2.0.0-ga/api-server-secrets/ssl/client/certs/client_certificate.pem \
      --key /home/ubuntu/udf-cne/bnk-2.0.0-ga/api-server-secrets/ssl/client/secrets/client_key.pem \
      --cacert /home/ubuntu/udf-cne/bnk-2.0.0-ga/api-server-secrets/ssl/ca/certs/ca_certificate.pem \
      -H "Authorization: Bearer $ADMIN_TOKEN" \
      https://f5-spk-cwc.f5-utils:30881/v1/qkview/${qkview_id}/status | jq
    ```

    <details markdown=1><summary>Example output</summary>

    ```bash
    {
      "status": "Completed",
      "nested": {
        "/var/qkview/b011c5e2-c911-4d90-b487-63cb98e69b38/cluster-info.tar.gz": {
          "status": "Completed"
        },
        "b011c5e2-c911-4d90-b487-63cb98e69b38": {
          "status": "Completed"
        },
        "hostname": {
          "status": "Completed"
        },
        "kube-info": {
          "status": "Completed",
          "nested": {
            "kube: /v1, Resource=events": {
              "status": "Completed"
            },
            "kube: /v1, Resource=nodes": {
              "status": "Completed"
            },
            "kube: /v1, Resource=pods": {
              "status": "Completed"
            },
            "kube: apiextensions.k8s.io/v1, Resource=customresourcedefinitions": {
              "status": "Completed"
            },
            "kube: k8s.f5.com/v1, Resource=bnkgatewayclasses": {
              "status": "Completed"
            },
            "kube: metrics.k8s.io/v1beta1, Resource=pods": {
              "status": "Completed"
            }
          }
        },
        "pods": {
          "status": "Completed",
          "nested": {
            "f5-cne-controller-6cb9d99dd6-5f6kp-f5-cne-controller-bnkgatewayclass-sample-default.default": {
              "status": "Completed"
            },
            "f5-cne-controller-6cb9d99dd6-5f6kp-f5-lic-helper.default": {
              "status": "Completed"
            },
            "f5-cne-controller-6cb9d99dd6-5f6kp-f5-tmm-pod-manager.default": {
              "status": "Completed"
            },
            "f5-observer-0-f5-observer.default": {
              "status": "Completed"
            },
            "f5-observer-operator-58749f8d4f-ndvv8-f5-observer-operator.default": {
              "status": "Completed"
            },
            "f5-observer-receiver-0-f5-observer-receiver.default": {
              "status": "Completed"
            },
            "f5-tmm-2g7s5-debug.default": {
              "status": "Completed"
            },
            "f5-tmm-2g7s5-f5-tmm.default": {
              "status": "Completed"
            },
            "f5-tmm-2g7s5-f5-toda-tmstats.default": {
              "status": "Completed"
            }
          }
        },
        "tarball: /var/qkview/b011c5e2-c911-4d90-b487-63cb98e69b38/b011c5e2-c911-4d90-b487-63cb98e69b38.tar.gz": {
          "status": "Completed"
        },
        "validations": {
          "status": "Completed",
          "nested": {
            "logql/validator: {app=\"qkview\"} | logfmt | vlan=\"vla ...": {
              "status": "Completed"
            },
            "logql/validator: {app=\"qkview\"} |~ \"info\"": {
              "status": "Completed"
            },
            "validation/filename: \"b011c5e2-c911-4d90-b487-63cb98e69b38\"": {
              "status": "Completed"
            },
            "validation/namespace": {
              "status": "Completed"
            },
            "validation/pattern: \"*\"": {
              "status": "Completed"
            },
            "validation/pattern: \"f5-cne-*\"": {
              "status": "Completed"
            },
            "validation/pattern: \"f5-tmm*\"": {
              "status": "Completed"
            },
            "validation/pattern: \"f5-tmm*/*\"": {
              "status": "Completed"
            },
            "validation/uniquefile: \"b011c5e2-c911-4d90-b487-63cb98e69b38\"": {
              "status": "Completed"
            }
          }
        }
      }
    }
    ```
    
</details>

1. We can now download this qkview.

    ```bash
    curl \
      --cert /home/ubuntu/udf-cne/bnk-2.0.0-ga/api-server-secrets/ssl/client/certs/client_certificate.pem \
      --key /home/ubuntu/udf-cne/bnk-2.0.0-ga/api-server-secrets/ssl/client/secrets/client_key.pem \
      --cacert /home/ubuntu/udf-cne/bnk-2.0.0-ga/api-server-secrets/ssl/ca/certs/ca_certificate.pem \
      -H "Authorization: Bearer $ADMIN_TOKEN" \
      https://f5-spk-cwc.f5-utils:30881/v1/qkview/${qkview_id}/download \
      --output qkview.tgz
    ```

1. Once it is downloaded, you can go ahead and untar the file.
    ```bash
    tar -xvf qkview.tgz
    ```

    From here, you will see yaml information of all the pod.

    ```bash
    ls qkview/filesystem/kube/v1/Event/<K8S_NAMESPACE>/ # Contains yaml configuration at all k8s Events
    ls qkview/filesystem/kube/v1/Pod/<K8S_NAMESPACE>    # Contains yaml configuration
    ls qkview/subpackages/                              # Contains yaml configurations component's package as a tarball
    ls qkview/manifest.json                             # The BNK manifest used for deployment
    ```

### 11.1.3 Getting BNK Logs

Logs from BNK Pods will be located in the toda-fluentd subpackage. We will now untar this subpackage
to find those logs.

1. Let's start by navigating to qkview/subpackages

    ```bash
    cd qkview/subpackages
    ```

1. You will notice the **f5-toda-fluentd-xxxxxxxxxx-xxxxx-f5-fluentd.f5-utils.tar.gz** package. We
will untar this file.

    ```bash
    tar -xvf f5-toda-fluentd-799ff854c4-bggrn-f5-fluentd.f5-utils.tar.gz
    ```

1. The location where you will see logs from the BNK pods are located at `qkview/filesystem/var/log/f5`.

    ```bash
    ls -la qkview/filesystem/var/log/f5/
    ```

    <details markdown=1>
    <summary>Example output</summary>  

    ```bash
    ubuntu@jumphost:~/udf/uc-files/uc3-qkview/lab/qkview/subpackages$ ls -la qkview/filesystem/var/log/f5/
    total 76
    drwxrwxr-x 19 ubuntu ubuntu 4096 Apr 22 07:28 .
    drwxrwxr-x  3 ubuntu ubuntu 4096 Apr 22 07:28 ..
    drwxrwxr-x  3 ubuntu ubuntu 4096 Apr 22 07:28 f5-cne-controller
    drwxrwxr-x  4 ubuntu ubuntu 4096 Apr 22 07:28 f5-coremond
    drwxrwxr-x  3 ubuntu ubuntu 4096 Apr 22 07:28 f5-crdconversion
    drwxrwxr-x  2 ubuntu ubuntu 4096 Apr 22 07:28 f5-dssm-db-0
    drwxrwxr-x  2 ubuntu ubuntu 4096 Apr 22 07:28 f5-dssm-db-1
    drwxrwxr-x  2 ubuntu ubuntu 4096 Apr 22 07:28 f5-dssm-db-2
    drwxrwxr-x  2 ubuntu ubuntu 4096 Apr 22 07:28 f5-dssm-sentinel-0
    drwxrwxr-x  2 ubuntu ubuntu 4096 Apr 22 07:28 f5-dssm-sentinel-1
    drwxrwxr-x  2 ubuntu ubuntu 4096 Apr 22 07:28 f5-dssm-sentinel-2
    drwxrwxr-x  2 ubuntu ubuntu 4096 Apr 22 07:28 f5-ipam-ctlr-798f96448-4ccj4
    drwxrwxr-x  2 ubuntu ubuntu 4096 Apr 22 07:28 f5-observer-0
    drwxrwxr-x  3 ubuntu ubuntu 4096 Apr 22 07:28 f5-observer-operator
    drwxrwxr-x  2 ubuntu ubuntu 4096 Apr 22 07:28 f5-observer-receiver-0
    drwxrwxr-x  3 ubuntu ubuntu 4096 Apr 22 07:28 f5-rabbit
    drwxrwxr-x  3 ubuntu ubuntu 4096 Apr 22 07:28 f5-spk-cwc
    drwxrwxr-x  3 ubuntu ubuntu 4096 Apr 22 07:28 f5-tmm
    drwxrwxr-x  3 ubuntu ubuntu 4096 Apr 22 07:28 flo-f5-lifecycle-operator
    ```
    
</details>

1. Within each of the folders are log files. You can use your tool of choice, such as `less`, to
view the logs.

## Resources

[Clouddocs: BNK QKView](https://clouddocs.f5.com/bigip-next-for-kubernetes/2.0.0-GA/spk-qkview-ihealth.html)  
[QKView API](https://clouddocs.f5.com/products/bigip-next/mgmt-api/latest/ApiReferences/bigip_public_api_ref/r_spk_qkview.html)  

#### Navigation
Up: 10. [Troubleshooting](11-troubleshooting.md)  
Lab Guide [Table of Contents](00-overview.md)

