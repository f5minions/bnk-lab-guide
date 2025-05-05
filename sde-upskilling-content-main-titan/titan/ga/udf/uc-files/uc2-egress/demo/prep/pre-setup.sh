#!/bin/bash

kubectl create -f /home/ubuntu/udf/uc-files/uc2-egress/demo/prep/network-attachments.yaml
kubectl create -f /home/ubuntu/udf/uc-files/uc2-egress/demo/prep/bnk-gatewayclass.yaml
echo "Waiting for tmm to start..."
sleep 5
kubectl wait pods -l app=f5-tmm --for=condition=Ready --timeout=3m # Wait for f5-tmm to become Ready
kubectl wait pods -l app=f5-cne-controller-bnkgatewayclass-sample-default --for=condition=Ready --timeout=3m # Wait for f5-cne to become Ready
sleep 10
kubectl create -f /home/ubuntu/udf/uc-files/uc2-egress/demo/prep/vlan.yaml
kubectl create ns red
