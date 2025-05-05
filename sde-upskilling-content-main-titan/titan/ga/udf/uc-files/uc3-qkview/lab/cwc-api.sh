#!/bin/bash

CWC_CERT_PATH="${CWC_CERTS:-$HOME/udf/cwc_api}"

NODE=$(kubectl -n f5-utils get pod -l app=cwc -o jsonpath='{.items[0].status.hostIP}')
TOKEN=$(kubectl get secret cwc-auth-token -n f5-utils -o jsonpath="{.data.token}" | base64 --decode; echo "")

CURL_CMD=(
   curl --cacert "$CWC_CERT_PATH"/ca_certificate.pem \
      --cert "$CWC_CERT_PATH"/client_certificate.pem \
      --key "$CWC_CERT_PATH"/client_key.pem \
      -H "Authorization: Bearer "$TOKEN"" \
      --resolve f5-spk-cwc.f5-utils:30881:"$NODE"
)

"${CURL_CMD[@]}" https://f5-spk-cwc.f5-utils:30881/"$@"
