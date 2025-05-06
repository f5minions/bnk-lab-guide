#!/bin/bash


# uc2 demo lab
kubectl delete -f ~/udf/uc-files/uc2-egress/demo/red-app.yaml
kubectl delete -f ~/udf/uc-files/uc2-egress/demo/egress.yaml
kubectl delete -f ~/udf/uc-files/uc2-egress/demo/snatpool.yaml

# Base
kubectl delete -f ~/udf/uc-files/uc2-egress/demo/prep/vlan.yaml
kubectl delete -f ~/udf/uc-files/uc2-egress/demo/prep/bnk-gatewayclass.yaml
kubectl wait pods -l app=f5-tmm --for=delete --timeout=2m # Wait for f5-tmm to become Ready
kubectl delete -f ~/udf/uc-files/uc2-egress/demo/prep/network-attachments.yaml
kubectl delete ns red
