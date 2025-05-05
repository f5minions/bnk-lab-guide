#!/bin/bash


# uc2 interactive lab
kubectl delete -f ~/udf/uc-files/uc2-egress/lab/pink-app.yaml
kubectl delete -f ~/udf/uc-files/uc2-egress/lab/egress.yaml
kubectl delete -f ~/udf/uc-files/uc2-egress/lab/snatpool.yaml

# Base
kubectl delete -f ~/udf/uc-files/uc2-egress/lab/prep/vlan.yaml
kubectl delete -f ~/udf/uc-files/uc2-egress/lab/prep/bnk-gatewayclass.yaml
kubectl wait pods -l app=f5-tmm --for=delete --timeout=2m # Wait for f5-tmm to become Ready
kubectl delete -f ~/udf/uc-files/uc2-egress/lab/prep/network-attachments.yaml
kubectl delete ns pink
