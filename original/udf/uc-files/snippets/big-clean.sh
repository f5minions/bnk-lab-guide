#!/bin/bash

# This script will dumbly try and clean up any lab object create after UDF start


# Cleanup use-case1 demo:
kubectl delete -f /home/ubuntu/udf/uc-files/uc1-ingress/demo/red-app.yaml
kubectl delete -f /home/ubuntu/udf/uc-files/uc1-ingress/demo/red-app-gateway.yaml
kubectl delete -f /home/ubuntu/udf/uc-files/uc1-ingress/demo/vlan.yaml
kubectl delete ns red

# Cleanup use-case1 lab:
kubectl delete -f /home/ubuntu/udf/uc-files/uc1-ingress/lab/promo-app-gateway.yaml
kubectl delete -f /home/ubuntu/udf/uc-files/uc1-ingress/lab/promo-app.yaml
kubectl delete -f /home/ubuntu/udf/uc-files/uc1-ingress/lab/promo-configmap.yaml
kubectl delete -f /home/ubuntu/udf/uc-files/uc1-ingress/lab/vlan.yaml
kubectl delete ns promo


# Cleanup use-case2 demo:
kubectl delete -f /home/ubuntu/udf/uc-files/uc2-egress/demo/red-app.yaml
kubectl delete -f /home/ubuntu/udf/uc-files/uc2-egress/demo/prep/vlan.yaml
kubectl delete -f /home/ubuntu/udf/uc-files/uc2-egress/demo/egress.yaml
kubectl delete -f /home/ubuntu/udf/uc-files/uc2-egress/demo/snatpool.yaml
kubectl delete ns red

# Cleanup use-case2 lab:
kubectl delete -f /home/ubuntu/udf/uc-files/uc2-egress/lab/egress.yaml
kubectl delete -f /home/ubuntu/udf/uc-files/uc2-egress/lab/snatpool.yaml
kubectl delete -f /home/ubuntu/udf/uc-files/uc2-egress/lab/pink-app.yaml
kubectl delete -f /home/ubuntu/udf/uc-files/uc2-egress/lab/prep/vlan.yaml
kubectl delete ns pink

# Cleanup BNK and NetworkAttachDefinitions
kubectl delete -f /home/ubuntu/udf/uc-files/udf-titan/bnk-gatewayclass.yaml
kubectl wait daemonset f5-tmm --for=delete --timeout=60s
kubectl wait deployments f5-cne-controller --for=delete --timeout=60s

kubectl delete -f /home/ubuntu/udf/uc-files/uc1-ingress/demo/network-attachments.yaml
kubectl delete -f /home/ubuntu/udf/uc-files/uc1-ingress/lab/network-attachments.yaml
kubectl delete -f /home/ubuntu/udf/uc-files/uc2-egress/demo/prep/network-attachments.yaml
kubectl delete -f /home/ubuntu/udf/uc-files/uc2-egress/lab/prep/network-attachments.yaml
