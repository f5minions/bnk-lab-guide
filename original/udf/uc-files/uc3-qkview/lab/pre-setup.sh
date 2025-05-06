#!/bin/bash

# Run this on super jumphost to quickly setup Use-case3-qkview
kubectl create ns promo

kubectl create -f ~/udf/uc-files/uc3-qkview/lab/network-attachments.yaml
kubectl create -f ~/udf/uc-files/uc3-qkview/lab/bnk-gatewayclass.yaml
kubectl create -f ~/udf/uc-files/uc3-qkview/lab/csrc.yaml
echo "Waiting for tmm to start..."
sleep 5
kubectl wait pods -l app=f5-tmm --for=condition=Ready --timeout=3m # Wait for f5-tmm to become Ready
kubectl wait pods -l app=f5-cne-controller-bnkgatewayclass-sample-default --for=condition=Ready --timeout=3m # Wait for f5-cne to become Ready
kubectl -n f5-utils wait pods -l name=f5-spk-csrc --for=condition=Ready --timeout=3m # Wait for csrc to become Ready
echo "POD f5-spk-csrc is Ready"
sleep 5
echo "Resuming in 30 seconds..."
sleep 30
kubectl create -f ~/udf/uc-files/uc3-qkview/lab/vlan.yaml
kubectl create -f ~/udf/uc-files/uc3-qkview/lab/snatpool.yaml
kubectl create -f ~/udf/uc-files/uc3-qkview/lab/egress.yaml
kubectl create -f ~/udf/uc-files/uc3-qkview/lab/promo-app.yaml
kubectl create -f ~/udf/uc-files/uc3-qkview/lab/promo-app-gateway.yaml