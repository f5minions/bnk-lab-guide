#!/bin/bash


kubectl delete -f  /home/ubuntu/udf/uc-files/uc1-ingress/demo/egress.yaml
kubectl delete -f  /home/ubuntu/udf/uc-files/uc1-ingress/demo/snatpool.yaml
kubectl delete -f  /home/ubuntu/udf/uc-files/uc1-ingress/demo/red-app.yaml
kubectl delete -f  /home/ubuntu/udf/uc-files/uc1-ingress/demo/red-app-gateway.yaml
kubectl delete -f  /home/ubuntu/udf/uc-files/uc1-ingress/demo/vxlans.yaml
kubectl delete -f  /home/ubuntu/udf/uc-files/uc1-ingress/demo/vlan.yaml
kubectl delete -f  /home/ubuntu/udf/uc-files/uc1-ingress/demo/spk-instance.yaml
kubectl delete -f  /home/ubuntu/udf/uc-files/uc1-ingress/demo/spk-infrastructure.yaml
kubectl delete -f  /home/ubuntu/udf/uc-files/uc1-ingress/demo/network-attachments.yaml



