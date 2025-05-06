#### Site Navigation

Next: [Index](../README.md)

#### Configure HTTP Ingress

kubectl create ns blue
kubectl apply -f blue-app.yaml 
kubectl apply -f blue-app2.yaml 
kubectl apply -f blue-vlan.yaml
kubectl apply -f blue-app-http-gateway.yaml

ssh client curl http://blue.demo.net
ssh client curl http://blue2.demo.net

ssh client curl http://blue.demo.net/flag
ssh client curl http://blue2.demo.net/flag

#### Configure HTTPS Ingress

openssl x509 -in secure-demo.crt -noout -subject -enddate
kubectl create secret tls tls-secret --cert=secure-demo.crt --key=secure-demo.key -n blue
kubectl apply -f blue-app-https-gateway.yaml

ssh client curl https://blue.secure-demo.net
ssh client curl https://red.secure-demo.net

ssh client curl https://blue.secure-demo.net/flag
ssh client curl https://red.secure-demo.net/flag

