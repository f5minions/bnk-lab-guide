#!/bin/bash

# Clean up after demo lab use-case1

kubectl delete -f /home/ubuntu/udf/uc-files/uc1-ingress/demo/red-app-gateway.yaml
kubectl delete -f /home/ubuntu/udf/uc-files/uc1-ingress/demo/red-app.yaml
kubectl delete -f /home/ubuntu/udf/uc-files/uc1-ingress/demo/vlan.yaml
kubectl delete -f /home/ubuntu/udf/uc-files/uc1-ingress/demo/bnk-gatewayclass.yaml
kubectl wait pods -l app=f5-tmm --for=delete --timeout=2m # Wait for f5-tmm to become Ready
kubectl delete -f /home/ubuntu/udf/uc-files/uc1-ingress/demo/network-attachments.yaml
kubectl delete ns red
