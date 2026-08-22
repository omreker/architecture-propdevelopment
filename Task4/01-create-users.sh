#!/bin/bash

openssl genrsa -out dev-user.key 2048
openssl req -new -key dev-user.key -out dev-user.csr -subj "/CN=dev-user/O=developers"

openssl genrsa -out admin-user.key 2048
openssl req -new -key admin-user.key -out admin-user.csr -subj "/CN=admin-user/O=ops-admins"

DEV_CSR_BASE64=$(cat dev-user.csr | base64 | tr -d '\n')
ADMIN_CSR_BASE64=$(cat admin-user.csr | base64 | tr -d '\n')

cat <<EOF | kubectl apply -f -
apiVersion: certificates.k8s.io/v1
kind: CertificateSigningRequest
metadata:
  name: dev-user-csr
spec:
  groups: [system:authenticated]
  request: ${DEV_CSR_BASE64}
  signerName: kubernetes.io/kube-apiserver-client
  usages: [client auth]
EOF

cat <<EOF | kubectl apply -f -
apiVersion: certificates.k8s.io/v1
kind: CertificateSigningRequest
metadata:
  name: admin-user-csr
spec:
  groups: [system:authenticated]
  request: ${ADMIN_CSR_BASE64}
  signerName: kubernetes.io/kube-apiserver-client
  usages: [client auth]
EOF

kubectl certificate approve dev-user-csr
kubectl certificate approve admin-user-csr
kubectl get csr dev-user-csr -o jsonpath='{.status.certificate}' | base64 --decode > dev-user.crt
kubectl get csr admin-user-csr -o jsonpath='{.status.certificate}' | base64 --decode > admin-user.crt