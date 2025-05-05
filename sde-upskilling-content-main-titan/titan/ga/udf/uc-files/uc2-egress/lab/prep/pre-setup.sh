#!/bin/bash

# Run this on super jumphost to quickly setup Use-case1-egress as a prereq for Use-case2-egress
kubectl create ns pink

kubectl create -f ~/udf/uc-files/uc2-egress/lab/prep/network-attachments.yaml
kubectl create -f ~/udf/uc-files/uc2-egress/lab/prep/bnk-gatewayclass.yaml
echo "Waiting for tmm to start..."
sleep 5
kubectl wait pods -l app=f5-tmm --for=condition=Ready --timeout=3m # Wait for f5-tmm to become Ready
kubectl wait pods -l app=f5-cne-controller-bnkgatewayclass-sample-default --for=condition=Ready --timeout=3m # Wait for f5-cne to become Ready
sleep 10
kubectl create -f ~/udf/uc-files/uc2-egress/lab/prep/vlan.yaml
