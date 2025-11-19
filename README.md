# Kasten K10 RestorePoint Creation Script

## Problem Statement

When using Kasten K10 with RBAC (Role-Based Access Control), there's a permissions issue between different user roles that affects the ability to work with imported restore points:

### The Issue

- **k10-basic users** have permissions to view `RestorePoint` resources but NOT `RestorePointContent` resources
- When `RestorePointContent` resources are imported into the cluster, the corresponding `RestorePoint` references in application namespaces are **not automatically recreated**, even if those namespaces exist
- This prevents k10-basic users from working with imported restore points since the namespace-scoped references don't exist
- Currently, **k10-admin users must manually create the RestorePoint resources** in each namespace to establish the link between the namespace and the imported RestorePointContent

This manual process is tedious and error-prone, especially when dealing with multiple imported restore points across many namespaces.

## Solution

This script automates the creation of `RestorePoint` resources in application namespaces for imported `RestorePointContent` resources, eliminating the manual burden on k10-admin users.

## What the Script Does

1. **Discovers** all imported `RestorePointContent` resources (those with the `k10.kasten.io/importProfile` label)
2. **Extracts** the target namespace from the `k10.kasten.io/appNamespace` label
3. **Validates** that the namespace exists in the cluster
4. **Checks** if a corresponding `RestorePoint` already exists (to avoid duplicates)
5. **Creates** the `RestorePoint` resource in the application namespace with a reference to the imported `RestorePointContent`

## Prerequisites

- `kubectl` configured with access to your Kubernetes cluster
- Sufficient permissions to:
  - List `RestorePointContent` resources (cluster-scoped)
  - Create `RestorePoint` resources in application namespaces
- `jq` command-line JSON processor installed

## Usage

```bash
./create-restore-points.sh
```

The script will:
- Display the number of imported RestorePointContents found
- Process each one, showing progress for each operation
- Skip RestorePoints that already exist
- Skip namespaces that don't exist in the cluster
- Provide clear success/warning messages for each operation

### Example Output

```
Finding imported RestorePointContents...
Found 3 imported RestorePointContent(s)

Processing RestorePointContent: rpc-app1-backup-20231115
  Target namespace: app1
  ✓ RestorePoint created successfully

Processing RestorePointContent: rpc-app2-backup-20231115
  Target namespace: app2
  RestorePoint already exists, skipping...

Processing RestorePointContent: rpc-app3-backup-20231115
  Target namespace: app3-old
  WARNING: Namespace does not exist, skipping...

Done!
```

## How It Helps

After running this script:
- ✅ k10-basic users can see and work with restore points in their namespaces
- ✅ The link between namespaces and imported RestorePointContents is established
- ✅ No manual intervention required from k10-admin users
- ✅ Safe to run multiple times (idempotent - won't create duplicates)

## Technical Details

### RestorePoint Resource Structure

The script creates RestorePoint resources with the following structure:

```yaml
apiVersion: apps.kio.kasten.io/v1alpha1
kind: RestorePoint
metadata:
  name: <restorepoint-content-name>
  namespace: <application-namespace>
spec:
  restorePointContentRef:
    name: <restorepoint-content-name>
```

### Labels Used

- `k10.kasten.io/importProfile`: Identifies imported RestorePointContents
- `k10.kasten.io/appNamespace`: Specifies the target application namespace

## When to Run This Script

- After importing backup data into a new K10 instance
- After migrating RestorePointContents between clusters
- Periodically as part of your import workflow
- When k10-basic users report missing restore points

## Troubleshooting

**No RestorePointContents found:**
- Ensure RestorePointContents have been imported
- Verify they have the `k10.kasten.io/importProfile` label

**Namespace warnings:**
- Create the target namespace before running the script, or
- Update the appNamespace label if it's incorrect

**Permission errors:**
- Ensure your kubectl context has k10-admin or equivalent permissions
- Verify RBAC policies allow RestorePoint creation in target namespaces

## License

[Add your license information here]
