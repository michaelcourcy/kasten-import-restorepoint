#!/bin/bash

# Script to create RestorePoints for imported RestorePointContents
# Only processes RestorePointContents that have k10.kasten.io/importProfile label

set -e

echo "Finding imported RestorePointContents..."

# Get all RestorePointContents with importProfile label
rpcs=$(kubectl get restorepointcontent -o json | \
  jq -r '.items[] | select(.metadata.labels."k10.kasten.io/importProfile" != null) | .metadata.name')

if [ -z "$rpcs" ]; then
  echo "No imported RestorePointContents found."
  exit 0
fi

echo "Found $(echo "$rpcs" | wc -l | tr -d ' ') imported RestorePointContent(s)"
echo ""

for rpc_name in $rpcs; do
  echo "Processing RestorePointContent: $rpc_name"
  
  # Get the namespace from the label
  namespace=$(kubectl get restorepointcontent "$rpc_name" -o jsonpath='{.metadata.labels.k10\.kasten\.io/appNamespace}')
  
  if [ -z "$namespace" ]; then
    echo "  WARNING: No appNamespace label found, skipping..."
    continue
  fi
  
  echo "  Target namespace: $namespace"
  
  # Check if namespace exists
  if ! kubectl get namespace "$namespace" &>/dev/null; then
    echo "  WARNING: Namespace does not exist, skipping..."
    echo ""
    continue
  fi
  
  # Check if RestorePoint already exists
  if kubectl get restorepoint "$rpc_name" -n "$namespace" &>/dev/null; then
    echo "  RestorePoint already exists, skipping..."
    echo ""
    continue
  fi
  
  # Create the RestorePoint
  cat <<EOF | kubectl apply -f -
apiVersion: apps.kio.kasten.io/v1alpha1
kind: RestorePoint
metadata:
  name: $rpc_name
  namespace: $namespace
spec:
  restorePointContentRef:
    name: $rpc_name
EOF
  
  echo "  ✓ RestorePoint created successfully"
  echo ""
done

echo "Done!"
