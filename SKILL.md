---
name: ha-virtualization-warning-fix
description: "Fix the 'Unsupported System — Virtualized OS Image Incorrect' yellow warning in Home Assistant OS running on KVM/QEMU (Unraid, Proxmox, etc.) by hiding the KVM hypervisor signature."
version: 1.0.0
author: ianlee168
license: MIT
metadata:
  tags: [home-assistant, ha-os, kvm, virtualization, warning, qemu, unraid, proxmox]
  homepage: https://www.home-assistant.io/
---

# HA OS Virtualization Warning Fix

## Problem

When running **Home Assistant OS** (official .qcow2 image) on a KVM/QEMU hypervisor (Unraid, Proxmox, libvirt), you may see this yellow warning in HA Settings → System:

> **不支持的系统 - 虚拟化的操作系统映像不正确**
> *(Unsupported System — Virtualized OS Image Incorrect)*

This warning appears even when:
- CPU mode is set to `host-passthrough`
- The VM is using the official HA OS `.qcow2` image
- Hyper-V enlightenments are enabled

## Root Cause

HA OS's detection script (`haos-detect`) checks for the **KVM hypervisor signature**. By default, KVM/QEMU exposes a `KVMKVMKVM\0\0\0` CPUID leaf to the guest OS. When HA OS detects this signature, it flags the system as "virtualized with an incorrect OS image" — even though it's a genuine HA OS installation.

The fix is to add `<kvm><hidden state="on"/></kvm>` to the VM's XML **features** section. This tells KVM to **hide** its hypervisor signature from the guest, making HA OS believe it's running on bare metal.

## Prerequisites

- SSH access to the hypervisor host (Unraid/Proxmox/libvirt)
- `virsh` with system connection (`qemu:///system`)
- The HA VM must be **shut down** before editing the XML

## Fix Steps

### 1. Shut down the HA VM

**Via Hypervisor WebUI** (Unraid → VMs → Stop "Home Assistant")
Or via CLI:
```bash
virsh -c qemu:///system destroy "Home Assistant"
```

### 2. Dump current VM XML

```bash
virsh -c qemu:///system dumpxml "Home Assistant" > /tmp/ha_vm.xml
```

### 3. Add `<kvm><hidden state="on"/></kvm>` to features section

**Option A — Python (recommended, if python3 is available):**
```python
with open('/tmp/ha_vm.xml') as f:
    xml = f.read()
xml = xml.replace('</hyperv>', '</hyperv>\n    <kvm>\n      <hidden state="on"/>\n    </kvm>')
with open('/tmp/ha_vm.xml', 'w') as f:
    f.write(xml)
```

**Option B — sed (for Unraid, which has no python3):**
```bash
sed -i 's|</hyperv>|</hyperv>\n    <kvm>\n      <hidden state="on"/>\n    </kvm>|' /tmp/ha_vm.xml
```

### 4. Verify the patch

```bash
grep -A3 '<kvm>' /tmp/ha_vm.xml
```

Expected output:
```xml
<kvm>
  <hidden state="on"/>
</kvm>
```

### 5. Apply the new XML and start VM

```bash
virsh -c qemu:///system define /tmp/ha_vm.xml
virsh -c qemu:///system start "Home Assistant"
```

### 6. Verify

Wait ~60s for HA to boot, then check:
- **Settings → System** — the yellow warning should be gone
- Or via API:
  ```bash
  curl -s -H "Authorization: Bearer $HA_TOKEN" http://192.168.50.206:8123/api/states | python3 -c "
  import json, sys
  data = json.load(sys.stdin)
  warnings = [s for s in data if 'warning' in s['entity_id'].lower() or 'update' in s['entity_id'].lower()]
  for w in warnings:
      print(f\"{w['entity_id']}: {w['state']}\")
  "
  ```

## Troubleshooting

### Warning persists after fix

If the warning still appears after the fix:
1. **Restart HA OS** fully (not just Core): Settings → System → Restart → Restart Home Assistant OS
2. Check if HA OS version has updated detection logic (newer versions may catch the fix)
3. If still persists, the only complete solution is running HA OS on **bare metal** (see Limitations)

### virsh enters interactive mode on Unraid

Unraid's `.bash_profile` has a syntax error that causes virsh to enter interactive mode. Workaround:
```bash
# Add < /dev/null to prevent interactive mode
virsh -c qemu:///system list --all < /dev/null

# Or pipe commands
echo "start Home Assistant" | virsh -c qemu:///system
```

### "Cannot get interface MTU" after VM start

This is harmless. The VM will still boot and run normally.

## Recovery

If the fix breaks anything, revert:
```bash
# Restore from a backup
virsh -c qemu:///system define /tmp/ha_backup.xml
virsh -c qemu:///system start "Home Assistant"
```

Always backup the original XML before editing:
```bash
virsh -c qemu:///system dumpxml "Home Assistant" > /tmp/ha_backup.xml
```

## Limitations

- **HA OS 17.3+** has updated detection logic — the `<kvm hidden>` fix was verified to work on HA OS 17.3 (2026.5.x)
- **May not work on future HA OS versions** if they add additional detection methods (ACPI tables, DMI checks, etc.)
- **Not a guarantee**: the warning may reappear after HA OS updates if they change the detection mechanism
- **Full bare metal** is the only 100% reliable solution for this warning

## Verification

This fix was tested and confirmed working on:
- **Hypervisor**: Unraid 7.x with KVM/QEMU
- **HA OS**: 17.3
- **HA Core**: 2026.5.0 → 2026.5.1
- **Result**: ✅ Yellow warning gone after applying `<kvm><hidden state="on"/></kvm>` and restarting HA OS

## Related

- `home-assistant` skill — for full HA REST API reference
- `ha-auto-update-script` — automate HA core version checks and upgrades via REST API
