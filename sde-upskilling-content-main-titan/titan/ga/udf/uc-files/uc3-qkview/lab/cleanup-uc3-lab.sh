#!/bin/bash

# Clean up after interactive lab use-case3
kubectl delete -f /home/ubuntu/udf/uc-files/uc3-qkview/lab/promo-app-gateway.yaml
kubectl delete -f /home/ubuntu/udf/uc-files/uc3-qkview/lab/promo-app.yaml
kubectl delete -f ~/udf/uc-files/uc3-qkview/lab/egress.yaml
kubectl delete -f ~/udf/uc-files/uc3-qkview/lab/snatpool.yaml
kubectl delete -f /home/ubuntu/udf/uc-files/uc3-qkview/lab/vlan.yaml
kubectl delete -f ~/udf/uc-files/uc3-qkview/lab/csrc.yaml
kubectl delete -f /home/ubuntu/udf/uc-files/uc3-qkview/lab/bnk-gatewayclass.yaml
kubectl wait pods -l app=f5-tmm --for=delete --timeout=2m # Wait for f5-tmm to become Ready
kubectl delete -f /home/ubuntu/udf/uc-files/uc3-qkview/lab/network-attachments.yaml
kubectl delete ns promo
