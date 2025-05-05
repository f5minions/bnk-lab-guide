#!/bin/bash

# Clean up after interactive lab use-case2
kubectl delete -f /home/ubuntu/udf/uc-files/uc1-ingress/lab/promo-app-gateway.yaml
kubectl delete -f /home/ubuntu/udf/uc-files/uc1-ingress/lab/promo-app.yaml
kubectl delete -f /home/ubuntu/udf/uc-files/uc1-ingress/lab/promo-configmap.yaml
kubectl delete -f /home/ubuntu/udf/uc-files/uc1-ingress/lab/vlan.yaml
kubectl delete -f /home/ubuntu/udf/uc-files/uc1-ingress/lab/bnk-gatewayclass.yaml
kubectl wait pods -l app=f5-tmm --for=delete --timeout=2m # Wait for f5-tmm to become Ready
kubectl delete -f /home/ubuntu/udf/uc-files/uc1-ingress/lab/network-attachments.yaml
kubectl delete ns promo
